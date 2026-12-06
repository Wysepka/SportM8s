import 'dart:async';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http show ClientException, Response;
import 'package:http/io_client.dart';
import 'package:sportm8s/core/enums/enums_container.dart';
import 'dart:convert';
import 'package:sportm8s/core/logging/logger_service.dart';
import 'package:sportm8s/features/auth/data/auth_connection_type.dart';
import 'package:sportm8s/core/network/api_envelope.dart';
import 'package:sportm8s/core/network/api_error.dart';
import 'package:sportm8s/core/network/api_result.dart';
import 'package:sportm8s/features/user/data/user_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum HttpMethod { get, post, patch, delete }

// Add this provider at the top of the file, after imports
final apiClientProvider = Provider((ref) {
  final httpClient = HttpClient()
    ..badCertificateCallback = ((X509Certificate cert, String host, int port) => ApiClient.isRunningLocally);
  final client = IOClient(httpClient);
  return ApiClient(client);
});

class ApiClient {
  final LoggerService _logger = LoggerService();
  late final UserApi userService;
  static const String appEnv =
  String.fromEnvironment('APP_ENV', defaultValue: 'dev');

  static const String workstationName =
  String.fromEnvironment('WORKSTATION' , defaultValue: 'pc');

  static const bool isRunningLocally = appEnv == 'dev';  //final String baseUrl;
  static const bool isRunningOnPc = workstationName == 'pc';
  final IOClient _client;

  static bool get isEmulator {
    if (Platform.isAndroid) {
      return Platform.environment.containsKey('ANDROID_EMULATOR') || 
             Platform.environment.containsKey('ANDROID_SDK_ROOT');
    }
    if (Platform.isIOS) {
      return Platform.environment.containsKey('SIMULATOR_DEVICE_NAME');
    }
    return false;
  }

  static String get baseUrl {
    if (isRunningLocally) {
      // For Android
      /*
      if (Platform.isAndroid) {
        if (isEmulator) {
          return 'http://10.0.2.2:32771'; // Android emulator
        }
        //return 'http://192.168.33.11:44354'; // Physical Android device
        return 'http://192.168.33.15:32783'; // Physical Android device
      }
      */

      // For iOS
      if (Platform.isIOS) {
        if (isEmulator) {
          return 'http://localhost:32771'; // iOS simulator
        }
        return 'http://192.168.100.33:32771'; // Physical iOS device
      }
      // Default to local network IP
      if(isRunningOnPc) {
        return 'http://192.168.33.13:32783';
      }
      else{
        return 'http://192.168.100.32:32783';
        //return 'https://localhost:32777';
      }
    }
    // Production URL
    return 'https://api.sportm8s.app';
  }

  ApiClient(this._client) {
    userService = UserApi(this);
  }

  Future<void> testConnection() async {
    // Create a client that accepts all certificates in development
    final httpClient = HttpClient()
      ..badCertificateCallback = ((X509Certificate cert, String host, int port) => isRunningLocally);
    final client = IOClient(httpClient);

    try {
      _logger.info('Testing server health check...');
      final healthResponse = await client.get(
        Uri.parse('$baseUrl/api/auth/health'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 10));
      _logger.info('Health check status: ${healthResponse.statusCode}');
      _logger.info('Health check body: ${healthResponse.body}');
      
      // Add more detailed error logging
      if (healthResponse.statusCode != 200) {
        _logger.error('Server responded with non-200 status code');
        _logger.debug('Response headers: ${healthResponse.headers}');
      }
    } catch (e) {
      _logger.error('Connection test failed with error: $e');
      if (e is SocketException) {
        _logger.error('Socket error - likely cannot reach server. Check if server is running and port is correct');
      } else if (e is TimeoutException) {
        _logger.error('Request timed out - server might be slow or unreachable');
      }
    } finally {
      client.close();
    }
  }
  
  Future<bool> connectToServer(APIAuthConnectionType authConnectionType) async {
    final httpClient = HttpClient()
      ..badCertificateCallback = ((X509Certificate cert, String host, int port) => isRunningLocally);
    final client = IOClient(httpClient);

    try {
      _logger.info('=== Starting server connection attempt ===');
      _logger.info('Platform: ${defaultTargetPlatform.toString()}');
      _logger.info('Using URL: $baseUrl');
      
      // Test basic connectivity first
      await testConnection();
      
      // Get the current Firebase user
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        _logger.warning('No Firebase user found');
        return false;
      }
      
      // Get the ID token
      final token = await user.getIdToken();
      if (token == null) {
        _logger.warning('Firebase returned a null ID token');
        return false;
      }

      final uri = Uri.parse('$baseUrl/api/auth/connect');
      _logger.info('Making request to: ${uri.toString()}');
      
      // Send initial request
      final response = await client.post(
        uri,
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(
            {'authConnectionType': AuthConnectionTypeMapper.authConnectionTypeToString(authConnectionType)}
        ),
      ).timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          _logger.error('Request timed out after 10 seconds!');
          throw TimeoutException('Connection timed out');
        },
      );

      _logger.info('Response received!');
      _logger.info('Response status code: ${response.statusCode}');
      _logger.debug('Response headers: ${response.headers}');

      if (response.statusCode == 200) {
        try {
          final responseData = jsonDecode(response.body);
          final isNewUser = responseData['isNewUser'] ?? false;

          if (isNewUser) {
            _logger.info('New user detected, updating user data...');
            final user = FirebaseAuth.instance.currentUser;
            if (user != null) {
              await userService.updateUserData(user, client, token);
            }
          }
        } catch (e) {
          _logger.error('Error parsing server response: $e');
          _logger.debug('Response body: ${response.body}');
          return false;
        }
      }

      // Add handling for 500 Internal Server Error
      if (response.statusCode == 500) {
        _logger.error('=== Server Error (500) Details ===');
        _logger.error('Server returned an internal error');
        _logger.error('Response body: ${response.body}');
        _logger.error('Request URL: ${uri.toString()}');
        _logger.debug('Request headers: ${response.request?.headers}');
        return false;
      }

      // Handle redirect manually
      if (response.statusCode == 307) {
        final redirectUrl = response.headers['location'];
        _logger.debug('Response headers for 307: ${response.headers}');
        
        if (redirectUrl == null) {
          _logger.warning('Received 307 status but no location header was present');
          return response.statusCode == 200;
        }

        _logger.info('Following redirect to: $redirectUrl');
        final redirectResponse = await client.post(
          Uri.parse(redirectUrl),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
        ).timeout(const Duration(seconds: 10));
        
        _logger.info('Redirect response status: ${redirectResponse.statusCode}');
        _logger.debug('Redirect response headers: ${redirectResponse.headers}');
        _logger.debug('Redirect response body: ${redirectResponse.body}');
        
        return redirectResponse.statusCode == 200;
      }

      return response.statusCode == 200;
    } catch (e, stackTrace) {
      _logger.error('=== Error Details ===');
      _logger.error('Error connecting to server: $e');
      _logger.error('Stack trace: $stackTrace');
      return false;
    } finally {
      client.close();
    }
  }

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

      var uri = Uri.parse('$baseUrl/api/$endpoint');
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