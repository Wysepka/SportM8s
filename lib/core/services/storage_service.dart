import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sportm8s/core/enums/enums_container.dart';
import '../../services/server_user_service.dart';
import '../logger/logger_service.dart';

// Create a provider for agreement updates
final agreementUpdateProvider = Provider((ref) => AgreementUpdateNotifier(ref));

class AgreementUpdateNotifier {
  final Ref ref;

  AgreementUpdateNotifier(this.ref);

  Future<void> notifyAgreementAccepted(String agreementName) async {
    final serverUserService = ref.read(serverUserServiceProvider);
    try {
      await serverUserService.updateAgreement(
        agreementName: agreementName,
        acceptedAt: DateTime.now().toUtc(),
      );
    } catch (e) {
      // Handle or rethrow error as needed
      rethrow;
    }
  }

  Future<void> notifyAllAgreementsReset() async{
    final serverUserService = ref.read(serverUserServiceProvider);
    try {
      await serverUserService.resetAllAgreements();
    } catch (e) {
      // Handle or rethrow error as needed
      rethrow;
    }
  }
}

final storageServiceInitializerProvider = FutureProvider<StorageService>((ref) async {
  return await StorageService.getInstance();
});

class StorageService
{
  final LoggerService _logger = LoggerService();

  static const String privacyPolicyKey = "PrivacyPolicyAccepted";
  static const String termsOfServiceKey = "TermsOfServiceAccepted";
  static const String endUserLicenseKey = "EndUserLicenseAccepted";
  static const String dataCollectionConsentKey = "DataCollectionConsentAccepted";
  static const String profileDisplayChangedKey = "ProfileDisplayChanged";

  static StorageService? _storageService;
  static SharedPreferences? _sharedPreferences;

  static Future<StorageService> getInstance() async {
    _storageService ??= StorageService._();
    _sharedPreferences ??= await SharedPreferences.getInstance();
    return _storageService!;
  }

  StorageService._();

  Future<bool> _getAgreementStatus(WidgetRef ref, String agreementKey) async {
    final localStatus = _sharedPreferences?.getBool(agreementKey) ?? false;
    if (!localStatus) return false;

    try {
      final serverUserService = ref.read(serverUserServiceProvider);
      final serverStatus = await serverUserService.checkAgreementStatus(agreementKey);
      return serverStatus;
    } catch (e) {
      _logger.error('Error checking server agreement status for $agreementKey', e);
      return localStatus;
    }
  }

  Future<bool> hasPrivacyPolicyAccepted(WidgetRef ref) async =>
      await _getAgreementStatus(ref, privacyPolicyKey);

  Future<bool> hasTermsOfServiceAccepted(WidgetRef ref) async =>
      await _getAgreementStatus(ref, termsOfServiceKey);

  Future<bool> hasEndUserLicenseAccepted(WidgetRef ref) async =>
      await _getAgreementStatus(ref, endUserLicenseKey);

  Future<bool> hasDataCollectionConsentAccepted(WidgetRef ref) async =>
      await _getAgreementStatus(ref, dataCollectionConsentKey);

  Future<bool> setPrivacyPolicyAccepted(WidgetRef ref, bool value) async {
    final result = await _sharedPreferences?.setBool(privacyPolicyKey, value);
    if (value && result == true) {
      try {
        await ref.read(agreementUpdateProvider).notifyAgreementAccepted(privacyPolicyKey);
      } catch (e) {
        _logger.error('Error updating privacy policy agreement on server', e);
      }
    }
    return result ?? false;
  }

  Future<bool> setTermsOfServiceAccepted(WidgetRef ref, bool value) async {
    final result = await _sharedPreferences?.setBool(termsOfServiceKey, value);
    if (value && result == true) {
      try {
        await ref.read(agreementUpdateProvider).notifyAgreementAccepted(termsOfServiceKey);
      } catch (e) {
        _logger.error('Error updating terms of service agreement on server', e);
      }
    }
    return result ?? false;
  }

  Future<bool> setEndUserLicenseAccepted(WidgetRef ref, bool value) async {
    final result = await _sharedPreferences?.setBool(endUserLicenseKey, value);
    if (value && result == true) {
      try {
        await ref.read(agreementUpdateProvider).notifyAgreementAccepted(endUserLicenseKey);
      } catch (e) {
        _logger.error('Error updating end user license agreement on server', e);
      }
    }
    return result ?? false;
  }

  Future<bool> setDataCollectionConsentAccepted(WidgetRef ref, bool value) async {
    final result = await _sharedPreferences?.setBool(dataCollectionConsentKey, value);
    if (value && result == true) {
      try {
        await ref.read(agreementUpdateProvider).notifyAgreementAccepted(dataCollectionConsentKey);
      } catch (e) {
        _logger.error('Error updating data collection consent on server', e);
      }
    }
    return result ?? false;
  }

  // Debug method to reset all agreements
  Future<void> debugResetAllAgreements(WidgetRef ref) async {
    try {
      await _sharedPreferences?.setBool(privacyPolicyKey, false);
      await _sharedPreferences?.setBool(termsOfServiceKey, false);
      await _sharedPreferences?.setBool(endUserLicenseKey, false);
      await _sharedPreferences?.setBool(dataCollectionConsentKey, false);
      await ref.read(agreementUpdateProvider).notifyAllAgreementsReset();
      _logger.debug('All agreements have been reset');
    } catch (e) {
      _logger.error('Error resetting agreements', e);
    }
  }

  // Update the debug print method
  Future<void> debugPrintAgreementStates(WidgetRef ref) async {
    _logger.debug('''Agreement States:
      Privacy Policy Accepted (Local): ${_sharedPreferences?.getBool(privacyPolicyKey)}
      Terms of Service Accepted (Local): ${_sharedPreferences?.getBool(termsOfServiceKey)}
      End User License Accepted (Local): ${_sharedPreferences?.getBool(endUserLicenseKey)}
      Data Collection Consent Accepted (Local): ${_sharedPreferences?.getBool(dataCollectionConsentKey)}
      
      Privacy Policy Accepted (Server): ${await hasPrivacyPolicyAccepted(ref)}
      Terms of Service Accepted (Server): ${await hasTermsOfServiceAccepted(ref)}
      End User License Accepted (Server): ${await hasEndUserLicenseAccepted(ref)}
      Data Collection Consent Accepted (Server): ${await hasDataCollectionConsentAccepted(ref)}
    ''');
  }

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
      final serverUserService = ref.read(serverUserServiceProvider);
      final serverStatus = await serverUserService.getUserProfileURL();
      return serverStatus;
    } catch (e , stacktrace) {
      _logger.error("Error loading UserPictureURL ! E:$e | ST:$stacktrace");
      return "https://i.sstatic.net/l60Hf.png";
    }
  }

  Future<String> getOtherUserPictureURL(WidgetRef ref , String userID) async{
    try {
      final serverUserService = ref.read(serverUserServiceProvider);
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
      final serverUserService = ref.read(serverUserServiceProvider);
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
      final serverUserService = ref.read(serverUserServiceProvider);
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
      final serverUserService = ref.read(serverUserServiceProvider);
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
      final serverUserService = ref.read(serverUserServiceProvider);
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
      final serverUserService = ref.read(serverUserServiceProvider);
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