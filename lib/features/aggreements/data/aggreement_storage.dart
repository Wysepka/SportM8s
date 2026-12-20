import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sportm8s/features/aggreements/domain/aggreement_type.dart';

final aggreementStorageProvider = FutureProvider<AggreementStorage>((ref) async {
  return await AggreementStorage.getInstance();
});

/// Remembers per account what the server already confirmed as accepted. It is
/// only used when the server can't be asked; otherwise the server decides.
class AggreementStorage
{
  static AggreementStorage? _instance;
  static SharedPreferences? _sharedPreferences;

  static Future<AggreementStorage> getInstance() async {
    _instance ??= AggreementStorage._();
    _sharedPreferences ??= await SharedPreferences.getInstance();
    return _instance!;
  }

  AggreementStorage._();

  static String _key(String firebaseUid, AggreementType type) => "${type.storageKey}_$firebaseUid";

  bool isAccepted(String firebaseUid, AggreementType type) =>
      _sharedPreferences?.getBool(_key(firebaseUid, type)) ?? false;

  Future<void> setAccepted(String firebaseUid, AggreementType type, bool value) async {
    await _sharedPreferences?.setBool(_key(firebaseUid, type), value);
  }
}
