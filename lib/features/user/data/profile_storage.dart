import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sportm8s/features/user/domain/profile_display_property_type.dart';
import 'package:sportm8s/core/logging/logger_service.dart';
import 'package:sportm8s/features/user/data/user_api.dart';

final profileStorageProvider = FutureProvider<ProfileStorage>((ref) async {
  return await ProfileStorage.getInstance();
});

/// The signed-in user's profile: server reads/writes through [UserApi] plus the
/// local "profile confirmed on this device" flag.
class ProfileStorage
{
  final LoggerService _logger = LoggerService();

  static const String profileDisplayChangedKey = "ProfileDisplayChanged";

  static ProfileStorage? _instance;
  static SharedPreferences? _sharedPreferences;

  static Future<ProfileStorage> getInstance() async {
    _instance ??= ProfileStorage._();
    _sharedPreferences ??= await SharedPreferences.getInstance();
    return _instance!;
  }

  ProfileStorage._();

  //============================================ SESSION METHODS ==============================================//

  /// True once the signed-in account saved (or confirmed) its profile on this
  /// device. A resumed session uses it to skip the profile screen.
  bool get hasConfirmedProfile => _sharedPreferences?.getBool(profileDisplayChangedKey) ?? false;

  /// Clears local flags that belong to the signed-out account, so the next
  /// account on this device does not inherit them.
  ///
  /// Agreement flags are kept: they are only a local "maybe accepted" hint and
  /// are always confirmed with the server for the current account.
  Future<void> clearAccountFlags() async {
    await _sharedPreferences?.remove(profileDisplayChangedKey);
  }

  //============================================ PROFILE METHODS ==============================================//

  Future<String> getUserPictureURL(WidgetRef ref) async {
    try {
      final serverUserService = ref.read(userApiProvider);
      final serverStatus = await serverUserService.getUserProfileURL();
      return serverStatus;
    } catch (e , stacktrace) {
      _logger.error("Error loading UserPictureURL ! E:$e | ST:$stacktrace");
      return "https://i.sstatic.net/l60Hf.png";
    }
  }

  Future<String> getOtherUserPictureURL(WidgetRef ref , String userID) async{
    try {
      final serverUserService = ref.read(userApiProvider);
      final otherUserProfileURL = await serverUserService.getOtherUserProfileURL(userID);
      return otherUserProfileURL;
    }
    catch(e , stacktrace){
      _logger.error("Error loading UserPictureURL ! E:$e | ST:$stacktrace");
      return "https://i.sstatic.net/l60Hf.png";
    }
  }

  Future<bool> getChangeProfilePictureDisplayStatus(WidgetRef ref) async {
    try{
      final serverUserService = ref.read(userApiProvider);
      final serverStatus = await serverUserService.getChangeProfilePictureDisplayStatus();
      return serverStatus;
    }
    catch (e , stacktrace){
      _logger.error("Error loading UserPictureURL ! E:$e | ST:$stacktrace");
      return false;
    }
  }

  Future<String> getUserUserName(WidgetRef ref) async
  {
    try{
      final serverUserService = ref.read(userApiProvider);
      final serverStatus = await serverUserService.getChangeProfileNameStatus();
      return serverStatus;
    }
    catch (e , stacktrace){
      _logger.error("Error loading UserPictureURL ! E:$e | ST:$stacktrace");
      return "Error";
    }
  }

  Future<String> getUserSurname(WidgetRef ref) async
  {
    try{
      final serverUserService = ref.read(userApiProvider);
      final serverStatus = await serverUserService.getChangeProfileSurnameStatus();
      return serverStatus;
    }
    catch (e , stacktrace){
      _logger.error("Error loading UserPictureURL ! E:$e | ST:$stacktrace");
      return "Error";
    }
  }

  Future<String> getUserDisplayName(WidgetRef ref) async
  {
    try{
      final serverUserService = ref.read(userApiProvider);
      final serverStatus = await serverUserService.getChangeProfileDisplayNameStatus();
      return serverStatus;
    }
    catch (e , stacktrace){
      _logger.error("Error loading UserPictureURL ! E:$e | ST:$stacktrace");
      return "Error";
    }
  }

  Future<bool> setUserDisplayProfileParam(WidgetRef ref, String value, ProfileDisplayPropertyType type) async {
    try{
      final serverUserService = ref.read(userApiProvider);
      final profileDisplayChangeResult = await serverUserService.setProfileDisplayParam(value, type);
      if(profileDisplayChangeResult){
        await _sharedPreferences?.setBool(profileDisplayChangedKey, true);
      }
      return profileDisplayChangeResult;
    }
    catch(e , stacktrace){
      _logger.error("Error sending ProfileDisplayData to server ! E: $e | StackTrace: $stacktrace");
      return false;
    }
  }
}
