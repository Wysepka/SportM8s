import 'package:flutter/material.dart';
import 'package:sportm8s/shared/theme/sportm8s_tokens.dart';

/// Dark scrim with a small rounded card (spinner + [message]) that blocks
/// input underneath while [visible]. Fades and scales in/out.
///
/// Keep it in the tree and toggle [visible] (instead of inserting/removing
/// it), so the fade-out can play. Put it in a `Positioned.fill` inside a Stack.
class BlockingOverlay extends StatelessWidget {
  final bool visible;
  final String? message;

  const BlockingOverlay({super.key, required this.visible, this.message});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedOpacity(
        opacity: visible ? 1 : 0,
        duration: SportM8sMotion.medium,
        curve: SportM8sMotion.standard,
        child: AbsorbPointer(
          absorbing: visible,
          child: ColoredBox(
            color: colorScheme.scrim.withValues(alpha: 0.55),
            child: Center(
              child: AnimatedScale(
                scale: visible ? 1 : 0.92,
                duration: SportM8sMotion.medium,
                curve: SportM8sMotion.emphasized,
                child: Container(
                  constraints: const BoxConstraints(minWidth: 140, maxWidth: 280),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHigh,
                    borderRadius: SportM8sRadius.lgAll,
                    border: Border.all(color: colorScheme.outlineVariant),
                    boxShadow: [
                      BoxShadow(
                        color: colorScheme.shadow.withValues(alpha: 0.3),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(
                        width: 32,
                        height: 32,
                        child: CircularProgressIndicator(strokeWidth: 3),
                      ),
                      if (message != null) ...[
                        const SizedBox(height: 14),
                        Text(
                          message!,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
