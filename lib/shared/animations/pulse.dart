import 'package:flutter/material.dart';

/// Gently "breathes" [child] (scale up and down, forever) to show that
/// something is in progress, e.g. a loading illustration.
/// Static when the platform asks to reduce motion.
class Pulse extends StatefulWidget {
  final Widget child;
  final double minScale;
  final double maxScale;
  final Duration period;

  const Pulse({
    super.key,
    required this.child,
    this.minScale = 0.96,
    this.maxScale = 1.04,
    this.period = const Duration(milliseconds: 1400),
  });

  @override
  State<Pulse> createState() => _PulseState();
}

class _PulseState extends State<Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: widget.period)..repeat(reverse: true);
  late final Animation<double> _scale = Tween<double>(begin: widget.minScale, end: widget.maxScale)
      .animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      return widget.child;
    }
    return ScaleTransition(scale: _scale, child: widget.child);
  }
}
