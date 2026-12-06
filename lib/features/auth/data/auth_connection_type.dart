// ignore_for_file: constant_identifier_names

enum APIAuthConnectionType{
  Invalid,
  Login,
  Signup,
}

class AuthConnectionTypeMapper{
  static String authConnectionTypeToString(APIAuthConnectionType authConnectionType){
    switch(authConnectionType){
      case APIAuthConnectionType.Login:
        return "login";
      case APIAuthConnectionType.Signup:
        return "signin";
      case APIAuthConnectionType.Invalid:
        return "invalid";
    }
  }

  static APIAuthConnectionType authConnectionFromString(String authConnectionType){
    switch(authConnectionType){
      case "login":
        return APIAuthConnectionType.Login;
      case "signin":
        return APIAuthConnectionType.Signup;
      default:
        return APIAuthConnectionType.Invalid;
    }
  }
}
