import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sportm8s/features/auth/data/auth_service.dart';
import 'package:sportm8s/features/auth/presentation/auth_error_message.dart';
import 'package:sportm8s/features/auth/presentation/sign_out_flow.dart';
import 'package:sportm8s/features/auth/presentation/widgets/auth_scaffold.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:sportm8s/shared/animations/pulse.dart';

/// Waits until the user opens the link from the verification email. Checks by
/// itself every few seconds; the button checks right away.
class EmailVerifyScreen extends StatefulWidget{

  const EmailVerifyScreen({super.key});

  @override
  State<EmailVerifyScreen> createState() => _EmailVerifyScreen();

}

class _EmailVerifyScreen extends State<EmailVerifyScreen>{
  static const Duration _checkInterval = Duration(seconds: 3);
  static const int _resendCooldownSeconds = 30;

  late final AuthService _authService =
      ProviderScope.containerOf(context, listen: false).read(authServiceProvider);

  Timer? _checkTimer;
  Timer? _cooldownTimer;

  bool _checking = false;
  bool _navigated = false;
  bool _sending = false;
  int _resendIn = 0;

  @override
  void initState() {
    super.initState();
    _checkTimer = Timer.periodic(_checkInterval, (_) => _check());
  }

  @override
  void dispose() {
    _checkTimer?.cancel();
    _cooldownTimer?.cancel();
    super.dispose();
  }

  Future<void> _check({bool byUser = false}) async {
    if (_checking || _navigated) return;
    _checking = true;

    final l10n = AppLocalizations.of(context);
    try {
      final verified = await _authService.hasUserVerifiedEmail();
      if (!mounted) return;

      if (verified) {
        _navigated = true;
        _checkTimer?.cancel();
        Navigator.of(context).pushNamedAndRemoveUntil('/aggreements', (_) => false);
      } else if (byUser) {
        showAuthMessage(
          context,
          l10n?.auth_Verify_NotYet ?? 'Not confirmed yet. Open the link from the email first.',
        );
      }
    } catch (_) {
      // Already logged. A failed automatic check is simply repeated.
      if (byUser && mounted) {
        showAuthMessage(context, authErrorMessage(l10n, 'network-request-failed'));
      }
    } finally {
      _checking = false;
    }
  }

  Future<void> _resend() async {
    if (_sending || _resendIn > 0) return;
    setState(() => _sending = true);

    final errorCode = await _authService.sendVerificationEmail();
    if (!mounted) return;
    setState(() => _sending = false);

    final l10n = AppLocalizations.of(context);
    if (errorCode != null) {
      showAuthMessage(context, authErrorMessage(l10n, errorCode));
      return;
    }

    showAuthMessage(
      context,
      l10n?.auth_Verify_Resent ?? 'Email sent. Check the spam folder too.',
      isError: false,
    );
    _startCooldown();
  }

  void _startCooldown() {
    setState(() => _resendIn = _resendCooldownSeconds);
    _cooldownTimer?.cancel();
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _resendIn--);
      if (_resendIn <= 0) timer.cancel();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final email = _authService.currentUser?.email ?? '';

    return AuthScaffold(
      header: const Pulse(child: AuthStatusIcon(icon: Icons.mark_email_unread_outlined)),
      title: l10n?.auth_Verify_Title ?? 'Check your inbox',
      message: l10n?.auth_Verify_Body(email) ??
          'We sent a link to $email. Open it to confirm your address, then come back here.',
      children: [
        AuthPrimaryButton(
          icon: Icons.check_rounded,
          label: l10n?.auth_Verify_Check ?? "I've confirmed it",
          onPressed: () => _check(byUser: true),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          onPressed: _sending || _resendIn > 0 ? null : _resend,
          icon: const Icon(Icons.refresh_rounded),
          label: Text(_resendIn > 0
              ? (l10n?.auth_Verify_ResendIn(_resendIn) ?? 'Send again in $_resendIn s')
              : (l10n?.auth_Verify_Resend ?? 'Send the email again')),
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: () => signOutAndReturnToLogin(context, confirm: false),
          child: Text(l10n?.auth_Verify_OtherAccount ?? 'Use a different account'),
        ),
      ],
    );
  }
}
