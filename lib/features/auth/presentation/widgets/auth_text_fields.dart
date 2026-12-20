import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:sportm8s/features/auth/presentation/widgets/auth_field_validation_helper.dart';

class AuthEmailField extends StatelessWidget {
  final TextEditingController controller;
  final TextInputAction textInputAction;
  final VoidCallback? onSubmitted;

  const AuthEmailField({
    super.key,
    required this.controller,
    this.textInputAction = TextInputAction.next,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: l10n?.email ?? 'Email',
        hintText: 'you@gmail.com',
        prefixIcon: const Icon(Icons.email_outlined),
      ),
      keyboardType: TextInputType.emailAddress,
      autocorrect: false,
      autofillHints: const [AutofillHints.email],
      textInputAction: textInputAction,
      onFieldSubmitted: onSubmitted == null ? null : (_) => onSubmitted!(),
      validator: (value) => AuthFieldValidationHelper.validateEmail(value, l10n),
    );
  }
}

/// Password field with a show / hide button. [isNewPassword] turns on the
/// strength rules and shows them as a hint.
class AuthPasswordField extends StatefulWidget {
  final TextEditingController controller;
  final bool isNewPassword;
  final VoidCallback onSubmitted;

  const AuthPasswordField({
    super.key,
    required this.controller,
    required this.isNewPassword,
    required this.onSubmitted,
  });

  @override
  State<AuthPasswordField> createState() => _AuthPasswordFieldState();
}

class _AuthPasswordFieldState extends State<AuthPasswordField> {
  bool _obscured = true;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return TextFormField(
      controller: widget.controller,
      decoration: InputDecoration(
        labelText: l10n?.password ?? 'Password',
        helperText: widget.isNewPassword ? (l10n?.loginPasswordCharsReq ?? 'Min 8 chars, A-Z, 0-9') : null,
        prefixIcon: const Icon(Icons.lock_outline),
        suffixIcon: IconButton(
          tooltip: _obscured
              ? (l10n?.auth_ShowPassword ?? 'Show password')
              : (l10n?.auth_HidePassword ?? 'Hide password'),
          onPressed: () => setState(() => _obscured = !_obscured),
          icon: Icon(_obscured ? Icons.visibility_outlined : Icons.visibility_off_outlined),
        ),
      ),
      obscureText: _obscured,
      autofillHints: [widget.isNewPassword ? AutofillHints.newPassword : AutofillHints.password],
      textInputAction: TextInputAction.done,
      onFieldSubmitted: (_) => widget.onSubmitted(),
      validator: (value) => widget.isNewPassword
          ? AuthFieldValidationHelper.validateNewPassword(value, l10n)
          : AuthFieldValidationHelper.validateExistingPassword(value, l10n),
    );
  }
}
