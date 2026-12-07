import 'package:flutter/material.dart';
import 'package:sportm8s/shared/theme/sportm8s_tokens.dart';

/// The app's standard rounded card.
///
/// Pass [title] and/or [icon] to get a header row (icon in a tinted rounded
/// badge + title) above [child]. [accentColor] tints that badge; it defaults
/// to the brand orange. Pass [onTap] to make the whole card tappable with a
/// ripple clipped to the rounded shape.
class CardContainer extends StatelessWidget
{
  final Widget child;
  final double? marginHorizontal;
  final double? marginVertical;
  final double? paddingHorizontal;
  final double? paddingVertical;

  final String? title;
  final IconData? icon;
  final Color? accentColor;
  final VoidCallback? onTap;

  const CardContainer({
    super.key,
    required this.child,
    this.marginHorizontal,
    this.marginVertical,
    this.paddingHorizontal,
    this.paddingVertical,
    this.title,
    this.icon,
    this.accentColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final hasHeader = title != null || icon != null;

    Widget content = DefaultTextStyle.merge(
      style: TextStyle(color: colorScheme.onSurface),
      child: hasHeader
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _CardHeader(
                  title: title,
                  icon: icon,
                  color: accentColor ?? colorScheme.primary,
                ),
                const SizedBox(height: 10),
                child,
              ],
            )
          : child,
    );

    content = Padding(
      padding: EdgeInsets.symmetric(
        horizontal: paddingHorizontal ?? 16,
        vertical: paddingVertical ?? 14,
      ),
      child: content,
    );

    if (onTap != null) {
      content = Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: SportM8sRadius.lgAll,
          child: content,
        ),
      );
    }

    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: marginHorizontal ?? 20,
        vertical: marginVertical ?? 10,
      ),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHigh,
        borderRadius: SportM8sRadius.lgAll,
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.8),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withValues(alpha: 0.18),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: content,
    );
  }
}

class _CardHeader extends StatelessWidget {
  final String? title;
  final IconData? icon;
  final Color color;

  const _CardHeader({required this.title, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        if (icon != null) ...[
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.16),
              borderRadius: SportM8sRadius.smAll,
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 10),
        ],
        if (title != null)
          Expanded(
            child: Text(
              title!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
              ),
            ),
          ),
      ],
    );
  }
}
