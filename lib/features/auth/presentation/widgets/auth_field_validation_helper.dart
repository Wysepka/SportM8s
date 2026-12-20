import 'package:flutter_gen/gen_l10n/app_localizations.dart';

/// Validators for the email / password fields. Each returns the localized
/// reason, or `null` when the value is fine.
abstract final class AuthFieldValidationHelper{
  static const int minPasswordLength = 8;

  // Loose on purpose: the address is proven by the verification email. A strict
  // pattern rejects valid addresses ("me+sport@mail.com", long domains).
  static final RegExp _emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  static String? validateEmail(String? value, AppLocalizations? l10n){
    final email = value?.trim() ?? '';
    if (email.isEmpty) return l10n?.authError_emailIsRequired ?? "Email is required";
    if (!_emailRegex.hasMatch(email)) return l10n?.authError_wrongEmailFormat ?? "Invalid email format";
    return null;
  }

  /// For signing in. The strength rules don't apply here: a password set on
  /// the reset web page may not follow them and still has to work.
  static String? validateExistingPassword(String? password, AppLocalizations? l10n){
    if (password == null || password.isEmpty) return l10n?.auth_passwordIsRequired ?? "Password is required";
    return null;
  }

  /// For creating an account.
  static String? validateNewPassword(String? password, AppLocalizations? l10n){
    if (password == null || password.isEmpty) return l10n?.auth_passwordIsRequired ?? "Password is required";
    if (password.length < minPasswordLength) {
      return l10n?.auth_passwordMinChars ?? "Password must be minimum of 8 chars";
    }
    if (!password.contains(RegExp(r'[A-Z]'))) {
      return l10n?.auth_passwordMinOneUppercaseChar ?? "Password must have one uppercase letter";
    }
    if (!password.contains(RegExp(r'[0-9]'))) {
      return l10n?.auth_passwordMinOneNumber ?? "Password must have at least one number";
    }
    return null;
  }
}
