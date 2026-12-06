import 'package:sportm8s/core/network/api_error.dart';

sealed class ApiResult<T>{
  const ApiResult(this.success , this.statusCode);
  final bool success;
  final int statusCode;
}

class ErrorResult<T> extends ApiResult<T>{
  final ApiError error;
  final String? correlationID;
  const ErrorResult({required this.error , required int statusCode ,this.correlationID }) : super(false , statusCode);
}

class OkResult<T> extends ApiResult<T>{
  final T data;
  final String? correlationID;
  const OkResult({required this.data, required int statusCode , this.correlationID}) : super(true , statusCode);
}

class OkResultPaginated<T> extends ApiResult<T>{
  final T data;
  final String continuationToken;
  final String? correlationID;
  const OkResultPaginated({required this.data, required this.continuationToken, required int statusCode , this.correlationID}) : super(true , statusCode);
}

extension ApiResultMapping<T> on ApiResult<T> {
  /// Converts the data of a successful result. Errors pass through unchanged.
  /// If [convert] throws (unexpected payload shape), the result becomes an
  /// [ErrorResult] with [ApiErrorCodes.invalidResponse] instead of crashing.
  /// That error is client-side, so its statusCode is 0 (like other client
  /// failures) and the HTTP status goes into the message.
  ApiResult<R> mapData<R>(R Function(T data) convert) {
    final self = this;
    try {
      return switch (self) {
        OkResult<T>() => OkResult(data: convert(self.data), statusCode: self.statusCode, correlationID: self.correlationID),
        OkResultPaginated<T>() => OkResultPaginated(data: convert(self.data), continuationToken: self.continuationToken, statusCode: self.statusCode, correlationID: self.correlationID),
        ErrorResult<T>() => ErrorResult(error: self.error, statusCode: self.statusCode, correlationID: self.correlationID),
      };
    } catch (e) {
      return ErrorResult(
        error: ApiError(
            errorCode: ApiErrorCodes.invalidResponse,
            errorMessage: 'Unexpected response format (HTTP ${self.statusCode}): $e'),
        statusCode: 0,
      );
    }
  }
}