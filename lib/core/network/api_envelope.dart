import 'package:sportm8s/core/network/api_error.dart';
import 'package:sportm8s/core/network/api_result.dart';

/// The useful part of a successful response, with the backend envelope removed.
class ApiPayload {
  final dynamic data;
  final String? continuationToken;

  const ApiPayload(this.data, {this.continuationToken});
}

/// Turns backend response bodies into [ApiResult]s.
///
/// The backend is not consistent about its envelope, so this accepts every
/// shape the app has seen so far:
/// * `{ "okResult": { "statusCode", "data", "continuationToken" } }` (most endpoints)
/// * `{ "statusCode", "data" }` at the top level (e.g. `User/getUsersDisplayName`)
/// * an error object `{ "errorCode", "errorMessage" }` or ASP.NET ProblemDetails
///   `{ "status", "title", "detail" }`, which can also arrive with HTTP 2xx
/// * an empty body (success with `null` data)
abstract final class ApiEnvelope {
  static ApiResult<ApiPayload> parse(int httpStatus, dynamic body) {
    if (!_isSuccess(httpStatus)) {
      return ErrorResult(error: parseError(httpStatus, body), statusCode: httpStatus);
    }
    if (body is! Map) {
      return OkResult(data: ApiPayload(body), statusCode: httpStatus);
    }

    final okResult = body['okResult'];
    if (okResult is Map) {
      final token = okResult['continuationToken'];
      return OkResult(
        data: ApiPayload(
          okResult['data'],
          continuationToken: token is String && token.isNotEmpty ? token : null,
        ),
        statusCode: _intOr(okResult['statusCode'], httpStatus),
      );
    }

    final embeddedStatus = _intOr(body['statusCode'] ?? body['status'], httpStatus);
    if (body['errorCode'] != null || !_isSuccess(embeddedStatus)) {
      return ErrorResult(error: parseError(embeddedStatus, body), statusCode: embeddedStatus);
    }

    return OkResult(
      data: ApiPayload(body.containsKey('data') ? body['data'] : body),
      statusCode: embeddedStatus,
    );
  }

  /// Builds an [ApiError] from an error body. [body] may be a decoded JSON map,
  /// raw text (e.g. an HTML error page from a proxy) or `null`.
  static ApiError parseError(int statusCode, dynamic body) {
    final fallbackMessage = 'Request failed (HTTP $statusCode)';
    if (body is Map) {
      final message = body['errorMessage'] ?? body['detail'] ?? body['title'] ?? body['message'];
      final fieldErrors = body['fieldErrors'];
      return ApiError(
        errorCode: _intOr(body['errorCode'], statusCode),
        errorMessage: message?.toString() ?? fallbackMessage,
        fieldErrors: fieldErrors is Map
            ? fieldErrors.map((k, v) => MapEntry(k.toString(), v.toString()))
            : null,
      );
    }
    final text = body?.toString() ?? '';
    return ApiError(errorCode: statusCode, errorMessage: text.isNotEmpty ? text : fallbackMessage);
  }

  static bool _isSuccess(int status) => status >= 200 && status <= 299;

  static int _intOr(dynamic value, int fallback) => value is int ? value : fallback;
}
