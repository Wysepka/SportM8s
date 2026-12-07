import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';

/// Corner radii used across the app. Everything is rounded; there are no
/// sharp corners in the design.
class SportM8sRadius {
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 20;
  static const double xl = 28;
  static const double pill = 999;

  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgAll = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius xlAll = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius pillAll = BorderRadius.all(Radius.circular(pill));

  /// Top corners only, for bottom sheets and panels docked to the screen bottom.
  static const BorderRadius sheetTop = BorderRadius.vertical(top: Radius.circular(xl));
}

/// Durations and curves for the app's subtle motion.
class SportM8sMotion {
  static const Duration fast = Duration(milliseconds: 180);
  static const Duration medium = Duration(milliseconds: 280);
  static const Duration slow = Duration(milliseconds: 400);

  /// Delay between items of a staggered list entrance.
  static const Duration staggerStep = Duration(milliseconds: 50);

  /// Entrances and things settling into place.
  static const Curve emphasized = Curves.easeOutCubic;

  /// Symmetric state changes (toggle, swap).
  static const Curve standard = Curves.easeInOut;
}
