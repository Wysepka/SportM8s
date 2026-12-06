/// [ApiError.errorCode] values for failures that happen outside an HTTP
/// response. For these, [ApiResult.statusCode] is 0.
abstract final class ApiErrorCodes {
  static const int noAuthenticatedUser = -1;
  static const int timeout = -2;
  static const int network = -3;
  static const int invalidResponse = -4;
  static const int unknown = -5;
}

class ApiError{
 final int errorCode;
 final String errorMessage;
 final int? correlationID;
 final Map<String, String>? fieldErrors;

 ApiError({required this.errorCode, required this.errorMessage , this.correlationID , this.fieldErrors});

 factory ApiError.fromJson(Map<String,dynamic> json){
   return ApiError(
       errorCode: json['errorCode'],
       errorMessage: json['errorMessage'],
       correlationID: json['correlationID'],
       fieldErrors: (json['fieldErrors'] as Map?)?.map(
           (k,v) => MapEntry(k.toString(), v.toString()),
       ));
 }
}