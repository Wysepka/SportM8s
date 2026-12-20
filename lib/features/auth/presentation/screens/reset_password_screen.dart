import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:sportm8s/features/auth/data/auth_service.dart';
import 'package:sportm8s/features/auth/presentation/auth_error_message.dart';
import 'package:sportm8s/features/auth/presentation/widgets/auth_scaffold.dart';
import 'package:sportm8s/features/auth/presentation/widgets/auth_text_fields.dart';

/// Asks for the email address and sends a password reset link to it.
class ResetPasswordScreen extends StatefulWidget{
  /// What the user already typed on the sign-in screen.
  final String initialEmail;

  const ResetPasswordScreen({super.key, this.initialEmail = ''});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreen();

}

class _ResetPasswordScreen extends State<ResetPasswordScreen>{
  late final TextEditingController _emailController = TextEditingController(text: widget.initialEmail);
  final _formKey = GlobalKey<FormState>();

  bool _busy = false;

  /// Set once the link was sent.
  String? _sentTo;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final authService = ProviderScope.containerOf(context, listen: false).read(authServiceProvider);
    final email = _emailController.text.trim();

    setState(() => _busy = true);
    final errorCode = await authService.sendPasswordResetEmail(email);
    if (!mounted) return;

    setState(() {
      _busy = false;
      // Same answer for an unknown address, so the form can't be used to find
      // out who has an account.
      if (errorCode == null || errorCode == 'user-not-found') _sentTo = email;
    });
    if (_sentTo == null) {
      showAuthMessage(context, authErrorMessage(AppLocalizations.of(context), errorCode));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final sentTo = _sentTo;

    if (sentTo != null) {
      return AuthScaffold(
        header: AuthStatusIcon(
          icon: Icons.mark_email_read_outlined,
          color: Theme.of(context).colorScheme.secondary,
        ),
        title: l10n?.auth_Verify_Title ?? 'Check your inbox',
        message: l10n?.auth_ResetPasswordEmailSuccesfull.replaceFirst('`email`', sentTo) ??
            'We sent a password reset link to $sentTo',
        children: [
          AuthPrimaryButton(
            icon: Icons.arrow_back_rounded,
            label: l10n?.auth_ResetPasswordScreenReturnButton ?? 'Return',
            onPressed: () => Navigator.pop(context),
          ),
        ],
      );
    }

    return AuthScaffold(
      busy: _busy,
      busyMessage: l10n?.auth_Reset_Sending ?? 'Sending…',
      header: const AuthStatusIcon(icon: Icons.lock_reset_rounded),
      title: l10n?.auth_ResetPasswordScreenTitle ?? 'Reset password',
      message: l10n?.auth_Reset_Body ?? "Enter your email and we'll send you a link to set a new password.",
      children: [
        Form(
          key: _formKey,
          child: AuthEmailField(
            controller: _emailController,
            textInputAction: TextInputAction.done,
            onSubmitted: _send,
          ),
        ),
        const SizedBox(height: 20),
        AuthPrimaryButton(
          icon: Icons.send_rounded,
          label: l10n?.auth_ResetPasswordButton ?? 'Send',
          onPressed: _send,
        ),
      ],
    );
  }
}
