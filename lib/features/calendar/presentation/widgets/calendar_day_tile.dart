import 'package:flutter/material.dart';
import 'package:sportm8s/core/time/time_utility.dart';
import 'package:sportm8s/shared/theme/sportm8s_tokens.dart';

/// One day of the week bar: short weekday name, day number and a dot when
/// there are events. Today has an orange outline, the selected day is filled.
class CalendarDayTile extends StatelessWidget{
  final DateTime day;
  final bool hasEvents;
  final bool isSelected;
  final VoidCallback onTap;

  const CalendarDayTile({
    super.key,
    required this.day,
    required this.hasEvents,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isToday = TimeUtility.isSameDate(day, DateTime.now());
    final foreground = isSelected ? colorScheme.onPrimary : colorScheme.onSurface;

    return Semantics(
      button: true,
      selected: isSelected,
      child: AnimatedContainer(
        duration: SportM8sMotion.fast,
        curve: SportM8sMotion.standard,
        margin: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          color: isSelected ? colorScheme.primary : colorScheme.surface,
          borderRadius: SportM8sRadius.mdAll,
          border: Border.all(
            color: isSelected || isToday ? colorScheme.primary : colorScheme.outlineVariant,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: SportM8sRadius.mdAll,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    TimeUtility.weekDayShortcut(TimeUtility.dateTimeToWeekDay(day), context),
                    maxLines: 1,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: isSelected ? foreground : colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${day.day}',
                    style: theme.textTheme.titleMedium?.copyWith(color: foreground, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      // Transparent keeps every tile the same height.
                      color: !hasEvents
                          ? Colors.transparent
                          : (isSelected ? colorScheme.onPrimary : colorScheme.primary),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
