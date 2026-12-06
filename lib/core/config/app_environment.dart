import 'dart:io';

/// Build-time configuration, read from `--dart-define` values.
///
/// - `APP_ENV` = `dev` | `prod`: `dev` talks to the LAN server and accepts
///   self-signed TLS certificates, `prod` talks to `https://api.sportm8s.app`.
/// - `WORKSTATION` = `pc` | other: picks which LAN IP is used in `dev`.
abstract final class AppEnvironment {
  static const String appEnv =
  String.fromEnvironment('APP_ENV', defaultValue: 'dev');

  static const String workstationName =
  String.fromEnvironment('WORKSTATION' , defaultValue: 'pc');

  static const bool isRunningLocally = appEnv == 'dev';
  static const bool isRunningOnPc = workstationName == 'pc';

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
}
