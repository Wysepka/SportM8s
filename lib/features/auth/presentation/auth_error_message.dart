import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

/// Localized text for an `AuthResult.errorCode` (Firebase / Google code).
///
/// "Wrong password" and "no such account" share one message on purpose, so
/// the screen doesn't reveal which emails are registered.
String authErrorMessage(AppLocalizations? l10n, String? code) {
  return switch (code) {
    'invalid-email' => l10n?.authError_wrongEmailFormat ?? 'Invalid email format',
    'user-disabled' => l10n?.authError_UserDisabled ?? 'This account has been disabled.',
    'user-not-found' ||
    'wrong-password' ||
    'invalid-credential' ||
    'INVALID_LOGIN_CREDENTIALS' =>
      l10n?.authError_WrongCredentials ?? 'Wrong email or password.',
    'email-already-in-use' => l10n?.authError_EmailInUse ?? 'An account with this email already exists.',
    'weak-password' => l10n?.authError_WeakPassword ?? 'The password is too weak.',
    'operation-not-allowed' => l10n?.authError_NotEnabled ?? 'This sign-in method is not available.',
    'too-many-requests' => l10n?.apiError_TooManyRequests ?? 'Too many requests. Wait a moment and try again.',
    'network-request-failed' || 'network_error' =>
      l10n?.apiError_Network ?? 'Cannot reach the server. Check your internet connection.',
    'user-token-expired' => l10n?.apiError_SignedOut ?? 'You are signed out. Sign in again.',
    _ => l10n?.apiError_Unknown ?? 'Something went wrong. Try again.',
  };
}

void showAuthMessage(BuildContext context, String message, {bool isError = true}) {
  final colorScheme = Theme.of(context).colorScheme;

  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Row(
        children: [
          Icon(
            isError ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded,
            color: isError ? colorScheme.error : colorScheme.secondary,
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(message)),
        ],
      ),
    ));
}
