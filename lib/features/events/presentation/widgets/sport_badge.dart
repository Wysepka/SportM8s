import 'package:flutter/material.dart';
import 'package:sportm8s/features/events/domain/event_enums.dart';
import 'package:sportm8s/features/events/presentation/sport_utility.dart';

/// Sport icon on a light, sport-tinted disc inside a sport-coloured ring.
///
/// The sport artwork is dark on transparent, so it needs the light disc to
/// read on the navy UI. Used by map markers, the event preview and lists.
class SportBadge extends StatelessWidget {
  final SportEventType sportType;
  final double size;
  final double? ringWidth;
  final bool elevated;

  const SportBadge({
    super.key,
    required this.sportType,
    this.size = 44,
    this.ringWidth,
    this.elevated = true,
  });

  @override
  Widget build(BuildContext context) {
    final sportColor = SportEventUtils.getSportEventColor(sportType);
    final ring = ringWidth ?? (size * 0.07).clamp(2.0, 4.0);
    final iconSize = size * 0.66;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: SportEventUtils.getSportEventBackgroundColor(type: sportType),
        border: Border.all(color: sportColor, width: ring),
        boxShadow: elevated
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.35),
                  blurRadius: size * 0.18,
                  offset: Offset(0, size * 0.06),
                ),
              ]
            : null,
      ),
      alignment: Alignment.center,
      child: SportEventUtils.getTransparentIconBasedOnSportEventType(sportType, iconSize, iconSize),
    );
  }
}
