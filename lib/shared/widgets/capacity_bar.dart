import 'package:flutter/material.dart';
import 'package:sportm8s/shared/theme/sportm8s_theme.dart';
import 'package:sportm8s/shared/theme/sportm8s_tokens.dart';

/// Rounded progress bar for "participants / capacity". Animates when the
/// count changes and turns amber when the event is full.
class CapacityBar extends StatelessWidget {
  final int current;
  final int max;
  final Color? color;
  final double height;

  const CapacityBar({
    super.key,
    required this.current,
    required this.max,
    this.color,
    this.height = 8,
  });

  bool get isFull => max > 0 && current >= max;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final ratio = max <= 0 ? 0.0 : (current / max).clamp(0.0, 1.0);
    final barColor = isFull ? SportM8sColors.warning : (color ?? colorScheme.primary);

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: ratio),
      duration: SportM8sMotion.slow,
      curve: SportM8sMotion.emphasized,
      builder: (context, value, _) => ClipRRect(
        borderRadius: SportM8sRadius.pillAll,
        child: LinearProgressIndicator(
          value: value,
          minHeight: height,
          color: barColor,
          backgroundColor: colorScheme.outlineVariant,
        ),
      ),
    );
  }
}
