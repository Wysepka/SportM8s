import 'package:flutter/material.dart';
import 'package:sportm8s/gen/assets.gen.dart';

/// App mark + "SportM8s" wordmark, for AppBars.
class BrandTitle extends StatelessWidget {
  final double markSize;

  const BrandTitle({super.key, this.markSize = 30});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Assets.illustrations.brandMark.svg(width: markSize, height: markSize),
        const SizedBox(width: 10),
        const BrandWordmark(),
      ],
    );
  }
}

/// "SportM8s" with "M8s" in the brand orange. Uses the AppBar title size
/// unless [fontSize] is given.
class BrandWordmark extends StatelessWidget {
  final double? fontSize;

  const BrandWordmark({super.key, this.fontSize});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final base = theme.appBarTheme.titleTextStyle ?? theme.textTheme.titleLarge;

    return Text.rich(
      TextSpan(
        children: [
          const TextSpan(text: 'Sport'),
          TextSpan(text: 'M8s', style: TextStyle(color: theme.colorScheme.primary)),
        ],
      ),
      style: base?.copyWith(fontWeight: FontWeight.w900, letterSpacing: 0.3, fontSize: fontSize),
    );
  }
}
