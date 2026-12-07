import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:sportm8s/features/events/domain/event_enums.dart';
import 'package:sportm8s/features/events/presentation/sport_utility.dart';
import 'package:sportm8s/features/events/presentation/widgets/sport_badge.dart';

/// All sports as tappable chips (badge + short name). The selected one is
/// tinted with its sport colour. Replaces the dropdown in the event form.
class SportTypePicker extends StatelessWidget {
  final SportEventType selected;
  final ValueChanged<SportEventType> onChanged;

  /// Display order (Invalid is "nothing selected" and is never offered).
  static const List<SportEventType> sportTypes = [
    SportEventType.Soccer,
    SportEventType.Volleyball,
    SportEventType.Basketball,
    SportEventType.Tennis,
    SportEventType.Running,
    SportEventType.Cycling,
    SportEventType.ClimbingBouldering,
    SportEventType.ClimbingLeading,
    SportEventType.ClimbingTopRope,
    SportEventType.CrossCountrySkiing,
    SportEventType.Other,
  ];

  const SportTypePicker({super.key, required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final type in sportTypes)
          Builder(builder: (context) {
            final isSelected = type == selected;
            final sportColor = SportEventUtils.getSportEventColor(type);
            return ChoiceChip(
              avatar: SportBadge(sportType: type, size: 26, ringWidth: 1.5, elevated: false),
              label: Text(SportEventUtils.getSportEventTypeToShortLocValue(type, l10n)),
              selected: isSelected,
              showCheckmark: false,
              onSelected: (_) => onChanged(type),
              selectedColor: sportColor.withValues(alpha: 0.28),
              backgroundColor: colorScheme.surface,
              side: BorderSide(
                color: isSelected ? sportColor : colorScheme.outlineVariant,
                width: isSelected ? 1.5 : 1,
              ),
              labelStyle: TextStyle(
                color: colorScheme.onSurface,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
              padding: const EdgeInsets.fromLTRB(4, 6, 10, 6),
            );
          }),
      ],
    );
  }
}
