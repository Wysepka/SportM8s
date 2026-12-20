import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:sportm8s/features/auth/presentation/widgets/auth_scaffold.dart';

/// Opened by the link at the end of the password reset web page.
class PasswordResetSuccessScreen extends StatelessWidget{

  const PasswordResetSuccessScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return AuthScaffold(
      header: AuthStatusIcon(
        icon: Icons.lock_open_rounded,
        color: Theme.of(context).colorScheme.secondary,
      ),
      title: l10n?.auth_ResetPasswordSuccess ?? "Password reset success",
      message: l10n?.auth_ResetSuccess_Body ?? 'You can now sign in with your new password.',
      children: [
        AuthPrimaryButton(
          icon: Icons.login_rounded,
          label: l10n?.signIn ?? 'Sign In',
          onPressed: () => Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false),
        ),
      ],
    );
  }
}
