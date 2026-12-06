import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sportm8s/core/logging/logger_service.dart';
import 'package:sportm8s/features/auth/data/auth_service.dart';
import 'package:sportm8s/features/user/data/profile_storage.dart';

final LoggerService _logger = LoggerService();

/// Signs the user out (Firebase + Google), clears per-account local flags and
/// returns to the login screen with a fresh navigation stack.
///
/// Removing every route also disposes the map (and with it the event polling).
/// [currentUserProvider] reloads by itself: it watches the Firebase UID.
///
/// With [confirm] the user is asked first. Returns `true` when signed out.
///
/// Everything that needs [context] is captured before the first `await`, so
/// this can be called from a drawer or a dialog whose context goes away.
Future<bool> signOutAndReturnToLogin(BuildContext context, {bool confirm = true}) async {
  final l10n = AppLocalizations.of(context);
  final navigator = Navigator.of(context, rootNavigator: true);
  final messenger = ScaffoldMessenger.maybeOf(context);
  final container = ProviderScope.containerOf(context, listen: false);

  if (confirm) {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n?.auth_SignOutConfirmTitle ?? 'Sign out?'),
        content: Text(l10n?.auth_SignOutConfirmBody ??
            'You will need to sign in again. You can then choose a different account.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n?.common_Cancel ?? 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n?.auth_SignOut ?? 'Sign out'),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return false;
    }
  }

  try {
    await container.read(authServiceProvider).signOut();
  } catch (error, stackTrace) {
    _logger.error('Sign-out failed', error, stackTrace);
    messenger?.showSnackBar(SnackBar(
      content: Text(l10n?.auth_SignOutFailed ?? 'Could not sign out. Try again.'),
      backgroundColor: Colors.red,
      duration: const Duration(seconds: 3),
    ));
    return false;
  }

  try {
    final profileStorage = await ProfileStorage.getInstance();
    await profileStorage.clearAccountFlags();
  } catch (error, stackTrace) {
    // Not fatal: the worst case is that the next account skips the profile
    // screen on a resumed session.
    _logger.error('Could not clear account flags after sign-out', error, stackTrace);
  }

  _logger.info('Signed out, returning to login');
  navigator.pushNamedAndRemoveUntil('/login', (route) => false);
  return true;
}
