import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final profileStorageProvider = FutureProvider<ProfileStorage>((ref) async {
  return await ProfileStorage.getInstance();
});

/// Local "this account already confirmed its profile" flags. They decide
/// whether the profile screen is shown after signing in.
class ProfileStorage
{
  /// Older app versions stored one flag for whichever account was signed in.
  static const String _legacyConfirmedKey = "ProfileDisplayChanged";

  static ProfileStorage? _instance;
  static SharedPreferences? _sharedPreferences;

  static Future<ProfileStorage> getInstance() async {
    _instance ??= ProfileStorage._();
    _sharedPreferences ??= await SharedPreferences.getInstance();
    return _instance!;
  }

  ProfileStorage._();

  static String _confirmedKey(String firebaseUid) => "ProfileConfirmed_$firebaseUid";

  /// True once the account saved (or confirmed) its profile on this device.
  /// Survives signing out, so each account is asked only once.
  bool hasConfirmedProfile(String firebaseUid) =>
      (_sharedPreferences?.getBool(_confirmedKey(firebaseUid)) ?? false) ||
      (_sharedPreferences?.getBool(_legacyConfirmedKey) ?? false);

  Future<void> markProfileConfirmed(String firebaseUid) async {
    await _sharedPreferences?.setBool(_confirmedKey(firebaseUid), true);
  }

  /// Call when signing out. The old shared flag belongs to the account that is
  /// leaving: it is moved to that account, so the next one doesn't inherit it.
  ///
  /// Agreement flags are kept: they are only a local "maybe accepted" hint and
  /// are always confirmed with the server for the current account.
  Future<void> releaseLegacyFlag(String? signedOutUid) async {
    if (!(_sharedPreferences?.getBool(_legacyConfirmedKey) ?? false)) return;
    if (signedOutUid != null) await markProfileConfirmed(signedOutUid);
    await _sharedPreferences?.remove(_legacyConfirmedKey);
  }
}
