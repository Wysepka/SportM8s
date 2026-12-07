import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sportm8s/shared/theme/sportm8s_tokens.dart';

/// Fades [child] in while sliding it from [offset] (a fraction of its own
/// size) into place, once, when it is first inserted.
///
/// Use [FadeSlideIn.staggered] for list items so they enter one after another.
/// Shows the child immediately when the platform asks to reduce motion.
class FadeSlideIn extends StatefulWidget {
  final Widget child;
  final Duration delay;
  final Duration duration;
  final Offset offset;

  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = SportM8sMotion.medium,
    this.offset = const Offset(0, 0.08),
  });

  /// Entrance for the item at [index] of a list. The delay is capped at
  /// [maxSteps] steps, so long lists don't keep their last items waiting.
  factory FadeSlideIn.staggered({
    Key? key,
    required int index,
    required Widget child,
    int maxSteps = 8,
    Offset offset = const Offset(0, 0.08),
  }) {
    return FadeSlideIn(
      key: key,
      delay: SportM8sMotion.staggerStep * index.clamp(0, maxSteps),
      offset: offset,
      child: child,
    );
  }

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: widget.duration);
  late final Animation<double> _curve =
      CurvedAnimation(parent: _controller, curve: SportM8sMotion.emphasized);
  late final Animation<Offset> _slide =
      Tween<Offset>(begin: widget.offset, end: Offset.zero).animate(_curve);
  Timer? _delayTimer;

  @override
  void initState() {
    super.initState();
    if (widget.delay == Duration.zero) {
      _controller.forward();
    } else {
      _delayTimer = Timer(widget.delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      return widget.child;
    }

    return FadeTransition(
      opacity: _curve,
      child: SlideTransition(position: _slide, child: widget.child),
    );
  }
}
