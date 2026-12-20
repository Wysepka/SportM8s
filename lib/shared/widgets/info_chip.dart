import 'package:flutter/material.dart';
import 'package:sportm8s/shared/theme/sportm8s_tokens.dart';

/// Small rounded pill: icon (or any [leading] widget) + [label], tinted with
/// [color]. Used for date / time / distance / capacity facts.
class InfoChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Widget? leading;
  final Color? color;
  final bool dense;

  const InfoChip({
    super.key,
    required this.label,
    this.icon,
    this.leading,
    this.color,
    this.dense = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tint = color ?? theme.colorScheme.tertiary;
    final iconSize = dense ? 13.0 : 16.0;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: dense ? 8 : 10, vertical: dense ? 3 : 6),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.14),
        borderRadius: SportM8sRadius.pillAll,
        border: Border.all(color: tint.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading != null)
            SizedBox(width: iconSize, height: iconSize, child: leading)
          else if (icon != null)
            Icon(icon, size: iconSize, color: tint),
          if (leading != null || icon != null) SizedBox(width: dense ? 4 : 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: (dense ? theme.textTheme.labelSmall : theme.textTheme.labelMedium)?.copyWith(
                color: theme.colorScheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
