import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sportm8s/features/auth/data/auth_service.dart';
import 'package:sportm8s/features/auth/presentation/sign_out_flow.dart';
import 'package:sportm8s/shared/animations/pressable_scale.dart';

/// Round avatar of the signed-in user for the AppBar. Tapping it opens the
/// account sheet (who is signed in, edit profile, credits, sign out).
class AccountAvatarButton extends StatelessWidget {
  final VoidCallback onEditProfile;

  const AccountAvatarButton({super.key, required this.onEditProfile});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Consumer(
      builder: (context, ref, _) {
        final user = ref.watch(authStateProvider).valueOrNull;
        return Tooltip(
          message: l10n?.account_Title ?? 'Account',
          child: PressableScale(
            onTap: () => _showAccountSheet(context, user, onEditProfile),
            child: _UserAvatar(user: user, radius: 17),
          ),
        );
      },
    );
  }
}

void _showAccountSheet(BuildContext context, User? user, VoidCallback onEditProfile) {
  final l10n = AppLocalizations.of(context);
  final theme = Theme.of(context);

  showModalBottomSheet<void>(
    context: context,
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                _UserAvatar(user: user, radius: 28),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n?.auth_SignedInAs ?? 'Signed in as',
                        style: theme.textTheme.labelMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        user?.email ?? '-',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: Text(l10n?.account_EditProfile ?? 'Edit profile'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.of(sheetContext).pop();
                onEditProfile();
              },
            ),
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: Text(l10n?.credits_Title ?? 'Credits & licenses'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(sheetContext).popAndPushNamed('/credits'),
            ),
            ListTile(
              leading: Icon(Icons.logout, color: theme.colorScheme.error),
              title: Text(
                l10n?.auth_SignOut ?? 'Sign out',
                style: TextStyle(color: theme.colorScheme.error, fontWeight: FontWeight.w600),
              ),
              onTap: () {
                Navigator.of(sheetContext).pop();
                // The outer context: the sheet's own context is gone once popped,
                // and the sign-out flow still shows a confirmation dialog.
                signOutAndReturnToLogin(context);
              },
            ),
          ],
        ),
      ),
    ),
  );
}

/// Google photo when there is one, otherwise the first letter of the name /
/// email on a tinted circle, with a thin orange ring.
class _UserAvatar extends StatelessWidget {
  final User? user;
  final double radius;

  const _UserAvatar({required this.user, required this.radius});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final source = user?.displayName ?? user?.email ?? '';
    final initial = source.isEmpty ? '?' : source.characters.first.toUpperCase();
    final photoUrl = user?.photoURL;

    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: colorScheme.primary.withValues(alpha: 0.6), width: 1.5),
      ),
      child: CircleAvatar(
        radius: radius,
        backgroundColor: colorScheme.primary.withValues(alpha: 0.18),
        foregroundImage: photoUrl != null ? NetworkImage(photoUrl) : null,
        child: Text(
          initial,
          style: TextStyle(
            color: colorScheme.primary,
            fontWeight: FontWeight.w800,
            fontSize: radius * 0.85,
          ),
        ),
      ),
    );
  }
}
