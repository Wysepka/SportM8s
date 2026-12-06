import 'dart:async';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http show ClientException, Response;
import 'package:http/io_client.dart';
import 'dart:convert';
import 'package:sportm8s/core/config/app_environment.dart';
import 'package:sportm8s/core/logging/logger_service.dart';
import 'package:sportm8s/core/network/api_envelope.dart';
import 'package:sportm8s/core/network/api_error.dart';
import 'package:sportm8s/core/network/api_result.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum HttpMethod { get, post, patch, delete }

final apiClientProvider = Provider((ref) {
  final httpClient = HttpClient()
    ..badCertificateCallback = ((X509Certificate cert, String host, int port) => AppEnvironment.isRunningLocally);
  final client = IOClient(httpClient);
  return ApiClient(client);
});

class ApiClient {
  final LoggerService _logger = LoggerService();
  final IOClient _client;

  ApiClient(this._client);

  static const Duration _requestTimeout = Duration(seconds: 10);

  /// Sends an authenticated request to `/api/[endpoint]` and removes the backend
  /// envelope (see [ApiEnvelope]). **Never throws**: transport, auth and
  /// format failures come back as [ErrorResult] (see [ApiErrorCodes]).
  Future<ApiResult<ApiPayload>> request(
    HttpMethod method,
    String endpoint, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
  }) async {
    final result = await _send(method, endpoint, body: body, query: query);
    switch (result) {
      case OkResult<dynamic>(:final data, :final statusCode):
        final parsed = ApiEnvelope.parse(statusCode, data);
        if (parsed is ErrorResult<ApiPayload>) {
          _logger.error('${method.name.toUpperCase()} $endpoint returned an error envelope '
              '(${parsed.statusCode}): ${parsed.error.errorMessage}');
        }
        return parsed;
      case ErrorResult<dynamic>(:final error, :final statusCode, :final correlationID):
        return ErrorResult(error: error, statusCode: statusCode, correlationID: correlationID);
      case OkResultPaginated<dynamic>(:final data, :final statusCode):
        // _send never produces this; handled for exhaustiveness.
        return ApiEnvelope.parse(statusCode, data);
    }
  }

  /// The only HTTP code path. Returns the decoded JSON body (or `null` for an
  /// empty body) as [OkResult] on 2xx, otherwise an [ErrorResult]. Never throws.
  Future<ApiResult<dynamic>> _send(
    HttpMethod method,
    String endpoint, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
  }) async {
    final verb = method.name.toUpperCase();
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        return _failure(ApiErrorCodes.noAuthenticatedUser, 'No authenticated user found', verb, endpoint);
      }
      final token = await user.getIdToken();
      if (token == null) {
        return _failure(ApiErrorCodes.noAuthenticatedUser, 'Firebase returned a null ID token', verb, endpoint);
      }

      var uri = Uri.parse('${AppEnvironment.baseUrl}/api/$endpoint');
      if (query != null && query.isNotEmpty) {
        uri = uri.replace(queryParameters: query);
      }
      final headers = {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      };

      _logger.debug('Making $verb request to: $uri');
      final Future<http.Response> pending = switch (method) {
        HttpMethod.get => _client.get(uri, headers: headers),
        HttpMethod.post => _client.post(uri, headers: headers, body: jsonEncode(body)),
        HttpMethod.patch => _client.patch(uri, headers: headers, body: jsonEncode(body)),
        HttpMethod.delete => _client.delete(uri, headers: headers, body: jsonEncode(body)),
      };
      final response = await pending.timeout(_requestTimeout);

      final status = response.statusCode;
      final isSuccess = status >= 200 && status <= 299;
      _logger.debug('$verb $endpoint -> $status');

      dynamic decoded;
      if (response.body.isNotEmpty) {
        try {
          decoded = jsonDecode(response.body);
        } on FormatException {
          if (isSuccess) {
            return _failure(ApiErrorCodes.invalidResponse,
                'Response body is not valid JSON: ${response.body}', verb, endpoint);
          }
          decoded = response.body; // e.g. an HTML error page from a proxy
        }
      }

      if (!isSuccess) {
        _logger.error('$verb $endpoint failed with status: $status');
        _logger.error('Response body: ${response.body}');
        if (status == 401) {
          final wwwAuthenticate = response.headers['www-authenticate'];
          if (wwwAuthenticate != null) {
            _logger.error('Authentication error details: $wwwAuthenticate');
          }
        }
        return ErrorResult(error: ApiEnvelope.parseError(status, decoded), statusCode: status);
      }

      return OkResult(data: decoded, statusCode: status);
    } on TimeoutException {
      return _failure(ApiErrorCodes.timeout,
          'Request timed out after ${_requestTimeout.inSeconds}s', verb, endpoint);
    } on SocketException catch (e) {
      return _failure(ApiErrorCodes.network, 'Network error: ${e.message}', verb, endpoint);
    } on TlsException catch (e) {
      return _failure(ApiErrorCodes.network, 'TLS error: ${e.message}', verb, endpoint);
    } on http.ClientException catch (e) {
      return _failure(ApiErrorCodes.network, 'Network error: ${e.message}', verb, endpoint);
    } catch (e, stackTrace) {
      _logger.debug('Stack trace: $stackTrace');
      return _failure(ApiErrorCodes.unknown, 'Unexpected error: $e', verb, endpoint);
    }
  }

  ErrorResult<T> _failure<T>(int code, String message, String verb, String endpoint) {
    _logger.error('$verb $endpoint failed: $message');
    return ErrorResult(error: ApiError(errorCode: code, errorMessage: message), statusCode: 0);
  }

  // ---------------------------------------------------------------------------
  // Legacy throwing API, kept ONLY for UserApi (migrated in Phase 1
  // step 4). New code must use [request]. These throw [HttpException] on any
  // failure, like the old implementation.
  // ---------------------------------------------------------------------------

  Future<dynamic> post(String endpoint, {Map<String, dynamic>? body}) async =>
      _legacyBodyOrThrow(await _send(HttpMethod.post, endpoint, body: body), synthesizeEmpty: true);

  Future<dynamic> patch(String endpoint, {Map<String, dynamic>? body}) async =>
      _legacyBodyOrThrow(await _send(HttpMethod.patch, endpoint, body: body), synthesizeEmpty: true);

  Future<Map<String, dynamic>> getDynamicMap(String endpoint) async {
    final body = _legacyBodyOrThrow(await _send(HttpMethod.get, endpoint));
    if (body == null) return {};
    if (body is Map<String, dynamic>) return body;
    throw HttpException('Unexpected response format from $endpoint: expected a JSON object');
  }

  dynamic _legacyBodyOrThrow(ApiResult<dynamic> result, {bool synthesizeEmpty = false}) {
    switch (result) {
      case ErrorResult<dynamic>(:final error):
        throw HttpException(error.errorMessage);
      case OkResult<dynamic>(:final data, :final statusCode):
      case OkResultPaginated<dynamic>(:final data, :final statusCode):
        if (data == null && synthesizeEmpty) {
          // 2xx with an empty body: synthesize a success result so callers that
          // index into the response (e.g. response['statusCode']) don't crash.
          return {
            'statusCode': statusCode,
            'okResult': {'statusCode': statusCode, 'data': true},
          };
        }
        return data;
    }
  }
} 