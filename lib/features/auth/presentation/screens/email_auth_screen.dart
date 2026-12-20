import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sportm8s/features/auth/data/auth_connection_type.dart';
import 'package:sportm8s/features/auth/presentation/auth_error_message.dart';
import 'package:sportm8s/features/auth/presentation/screens/reset_password_screen.dart';
import 'package:sportm8s/features/auth/presentation/widgets/auth_scaffold.dart';
import 'package:sportm8s/features/auth/presentation/widgets/auth_text_fields.dart';
import 'package:sportm8s/features/auth/data/auth_service.dart';
import 'package:sportm8s/features/auth/data/auth_connection_api.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

/// Email + password form, used for both signing in and creating an account.
class EmailAuthScreen extends StatefulWidget {
  final APIAuthConnectionType authConnectionType;

  const EmailAuthScreen({super.key, required this.authConnectionType});

  @override
  State<EmailAuthScreen> createState() => _EmailAuthScreenState();
}

class _EmailAuthScreenState extends State<EmailAuthScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _busy = false;

  bool get _isLogin => widget.authConnectionType == APIAuthConnectionType.Login;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    setState(() => _busy = true);
    AuthResult? result;
    try {
      result = await _authenticate();
    } finally {
      if (mounted) setState(() => _busy = false);
    }

    final user = result?.user;
    if (user == null || !mounted) return;

    // Lets the password manager offer to save the credentials.
    TextInput.finishAutofillContext();

    if (user.emailVerified) {
      Navigator.of(context).pushNamedAndRemoveUntil('/aggreements', (_) => false);
      return;
    }
    if (!_isLogin && !result!.verificationEmailSent) {
      final l10n = AppLocalizations.of(context);
      showAuthMessage(
        context,
        l10n?.auth_Verify_SendFailed ?? 'Could not send the verification email. Send it again.',
      );
    }
    Navigator.pushNamed(context, '/email-verify');
  }

  /// Signs in / up and connects to the backend. Shows the error and returns
  /// `null` when either fails.
  Future<AuthResult?> _authenticate() async {
    final container = ProviderScope.containerOf(context, listen: false);
    final l10n = AppLocalizations.of(context);
    final authService = container.read(authServiceProvider);
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    final result = _isLogin
        ? await authService.signInWithEmailPassword(email, password)
        : await authService.signUpWithEmailPassword(email, password);
    if (!mounted) return null;
    if (result.user == null) {
      showAuthMessage(context, authErrorMessage(l10n, result.errorCode));
      return null;
    }

    final connected = await container.read(authConnectionApiProvider).connectToServer(widget.authConnectionType);
    if (!mounted) return null;
    if (!connected) {
      showAuthMessage(
        context,
        l10n?.auth_ResumeConnectFailed ?? 'Could not connect to the server. Check your connection and try again.',
      );
      return null;
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return AuthScaffold(
      busy: _busy,
      busyMessage: _isLogin
          ? (l10n?.auth_SigningIn ?? 'Signing in…')
          : (l10n?.auth_CreatingAccount ?? 'Creating account…'),
      header: const AuthBrandMark(),
      title: _isLogin
          ? (l10n?.auth_SignIn_Title ?? 'Welcome back')
          : (l10n?.auth_SignUp_Title ?? 'Create your account'),
      children: [
        AutofillGroup(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AuthEmailField(controller: _emailController),
                const SizedBox(height: 16),
                AuthPasswordField(
                  controller: _passwordController,
                  isNewPassword: !_isLogin,
                  onSubmitted: _submit,
                ),
              ],
            ),
          ),
        ),
        if (_isLogin)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ResetPasswordScreen(initialEmail: _emailController.text.trim()),
                ),
              ),
              child: Text(l10n?.auth_ForgotPassword ?? 'Forgot password?'),
            ),
          ),
        const SizedBox(height: 16),
        AuthPrimaryButton(
          icon: _isLogin ? Icons.login_rounded : Icons.person_add_alt_1_rounded,
          label: _isLogin ? (l10n?.signIn ?? 'Sign In') : (l10n?.signUp ?? 'Sign Up'),
          onPressed: _submit,
        ),
        const SizedBox(height: 12),
        AuthSwitchLine(
          question: _isLogin
              ? (l10n?.auth_NoAccount ?? 'New to SportM8s?')
              : (l10n?.auth_HaveAccount ?? 'Already have an account?'),
          action: _isLogin ? (l10n?.signUp ?? 'Sign Up') : (l10n?.signIn ?? 'Sign In'),
          onPressed: () =>
              Navigator.pushReplacementNamed(context, _isLogin ? '/email-signup' : '/email-signin'),
        ),
      ],
    );
  }
}
