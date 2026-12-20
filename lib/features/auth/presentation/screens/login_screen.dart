import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:sportm8s/features/auth/data/auth_connection_type.dart';
import 'package:sportm8s/features/auth/presentation/auth_error_message.dart';
import 'package:sportm8s/features/auth/presentation/widgets/auth_scaffold.dart';
import 'package:sportm8s/gen/assets.gen.dart';
import 'package:sportm8s/features/auth/data/auth_service.dart';
import 'package:sportm8s/features/auth/data/auth_connection_api.dart';
import 'package:sportm8s/shared/widgets/brand_title.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _busy = false;

  Future<void> _signInWithGoogle() async {
    if (_busy) return;
    final container = ProviderScope.containerOf(context, listen: false);
    final l10n = AppLocalizations.of(context);

    setState(() => _busy = true);
    var signedIn = false;
    try {
      final result = await container.read(authServiceProvider).signInWithGoogle();
      if (!mounted || result.isCancelled) return;
      if (result.user == null) {
        showAuthMessage(context, authErrorMessage(l10n, result.errorCode));
        return;
      }

      final connected =
          await container.read(authConnectionApiProvider).connectToServer(APIAuthConnectionType.Login);
      if (!mounted) return;
      if (!connected) {
        showAuthMessage(
          context,
          l10n?.auth_ResumeConnectFailed ??
              'Could not connect to the server. Check your connection and try again.',
        );
        return;
      }
      signedIn = true;
    } finally {
      if (mounted) setState(() => _busy = false);
    }

    if (signedIn && mounted) {
      Navigator.of(context).pushNamedAndRemoveUntil('/aggreements', (_) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return AuthScaffold(
      busy: _busy,
      busyMessage: l10n?.auth_SigningIn ?? 'Signing in…',
      header: const Column(
        children: [
          AuthBrandMark(size: 104),
          SizedBox(height: 20),
          BrandWordmark(fontSize: 36),
        ],
      ),
      message: l10n?.auth_Login_Tagline ?? 'Find people to play sports with near you',
      children: [
        const SizedBox(height: 12),
        _GoogleButton(
          label: l10n?.continueWithGoogle ?? 'Continue with Google',
          onPressed: _signInWithGoogle,
        ),
        const SizedBox(height: 16),
        _OrDivider(label: l10n?.auth_Or ?? 'or'),
        const SizedBox(height: 16),
        AuthPrimaryButton(
          icon: Icons.email_outlined,
          label: l10n?.authSignInWithEmail ?? 'Sign in with email',
          onPressed: () => Navigator.pushNamed(context, '/email-signin'),
        ),
        const SizedBox(height: 16),
        AuthSwitchLine(
          question: l10n?.auth_NoAccount ?? 'New to SportM8s?',
          action: l10n?.signUp ?? 'Sign Up',
          onPressed: () => Navigator.pushNamed(context, '/email-signup'),
        ),
      ],
    );
  }
}

/// White button with the Google logo, as Google's branding rules ask for.
class _GoogleButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;

  const _GoogleButton({required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1F1F1F),
      ),
      onPressed: onPressed,
      icon: Assets.illustrations.googleLogo.svg(width: 20, height: 20),
      label: Text(label),
    );
  }
}

class _OrDivider extends StatelessWidget {
  final String label;

  const _OrDivider({required this.label});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = Expanded(child: Divider(color: theme.colorScheme.outlineVariant));

    return Row(
      children: [
        line,
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(label, style: theme.textTheme.labelMedium),
        ),
        line,
      ],
    );
  }
}
