import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:sportm8s/features/auth/presentation/widgets/auth_scaffold.dart';

/// Opened by the link from the verification email.
class EmailVerifiedScreen extends StatelessWidget{

  const EmailVerifiedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return AuthScaffold(
      header: AuthStatusIcon(
        icon: Icons.mark_email_read_outlined,
        color: Theme.of(context).colorScheme.secondary,
      ),
      title: l10n?.auth_EmailVerifiedSuccess ?? "Email successfully verified",
      message: l10n?.auth_Verified_Body ?? 'Your account is ready.',
      children: [
        AuthPrimaryButton(
          icon: Icons.arrow_forward_rounded,
          label: l10n?.profile_Button_Continue ?? 'Continue',
          // The start screen resumes the session, or shows the login.
          onPressed: () => Navigator.of(context).pushNamedAndRemoveUntil('/', (_) => false),
        ),
      ],
    );
  }
}
