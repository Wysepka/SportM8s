import 'package:flutter/material.dart';
import 'package:sportm8s/gen/assets.gen.dart';
import 'package:sportm8s/shared/animations/fade_slide_in.dart';
import 'package:sportm8s/shared/animations/pulse.dart';
import 'package:sportm8s/shared/widgets/blocking_overlay.dart';
import 'package:sportm8s/shared/widgets/brand_title.dart';

/// Common layout of the sign-in related screens: a soft orange glow, a
/// [header] with [title] and [message], then [children] in one centered
/// column. It scrolls when the keyboard is open or the screen is small.
///
/// While [busy] the screen is covered, so nothing can be tapped twice and the
/// user can't leave in the middle of a request.
class AuthScaffold extends StatelessWidget {
  final Widget header;
  final String? title;
  final String? message;
  final List<Widget> children;
  final bool busy;
  final String? busyMessage;

  const AuthScaffold({
    super.key,
    required this.header,
    this.title,
    this.message,
    this.children = const [],
    this.busy = false,
    this.busyMessage,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return PopScope(
      canPop: !busy,
      child: Scaffold(
        extendBodyBehindAppBar: true,
        // Only there for the back button.
        appBar: Navigator.of(context).canPop() ? AppBar(backgroundColor: Colors.transparent) : null,
        body: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, -0.9),
                    radius: 1.1,
                    colors: [colorScheme.primary.withValues(alpha: 0.18), colorScheme.primary.withValues(alpha: 0)],
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: FadeSlideIn(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(child: header),
                          if (title != null) ...[
                            const SizedBox(height: 20),
                            Text(
                              title!,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                            ),
                          ],
                          if (message != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              message!,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyLarge?.copyWith(color: colorScheme.onSurfaceVariant),
                            ),
                          ],
                          const SizedBox(height: 28),
                          ...children,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(child: BlockingOverlay(visible: busy, message: busyMessage)),
          ],
        ),
      ),
    );
  }
}

/// Pulsing app mark with a spinner, shown while the app starts: restoring the
/// session and checking the agreements look like one continuous screen.
class AuthLoadingScreen extends StatelessWidget {
  const AuthLoadingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const AuthScaffold(
      header: Column(
        children: [
          Pulse(child: AuthBrandMark(size: 104)),
          SizedBox(height: 20),
          BrandWordmark(fontSize: 36),
        ],
      ),
      children: [Center(child: CircularProgressIndicator())],
    );
  }
}

/// The app mark, used as the header of the sign-in screens.
class AuthBrandMark extends StatelessWidget {
  final double size;

  const AuthBrandMark({super.key, this.size = 72});

  @override
  Widget build(BuildContext context) => Assets.illustrations.brandMark.svg(width: size, height: size);
}

/// Big tinted round icon, used as the header of the status screens.
class AuthStatusIcon extends StatelessWidget {
  final IconData icon;
  final Color? color;

  const AuthStatusIcon({super.key, required this.icon, this.color});

  @override
  Widget build(BuildContext context) {
    final tint = color ?? Theme.of(context).colorScheme.primary;

    return Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: tint.withValues(alpha: 0.14),
        border: Border.all(color: tint.withValues(alpha: 0.4), width: 1.5),
      ),
      child: Icon(icon, size: 46, color: tint),
    );
  }
}

/// Full-width main button of these screens.
class AuthPrimaryButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  const AuthPrimaryButton({super.key, required this.label, required this.icon, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(label),
    );
  }
}

/// "New to SportM8s? Sign up" line.
class AuthSwitchLine extends StatelessWidget {
  final String question;
  final String action;
  final VoidCallback onPressed;

  const AuthSwitchLine({super.key, required this.question, required this.action, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          question,
          style: Theme.of(context)
              .textTheme
              .bodyMedium
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        TextButton(onPressed: onPressed, child: Text(action)),
      ],
    );
  }
}
