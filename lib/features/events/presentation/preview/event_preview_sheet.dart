import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:sportm8s/core/extensions/date_time_formatting.dart';
import 'package:sportm8s/features/events/domain/event_utility.dart';
import 'package:sportm8s/features/events/domain/map_event_data.dart';
import 'package:sportm8s/features/events/presentation/sport_utility.dart';
import 'package:sportm8s/features/events/presentation/widgets/sport_badge.dart';
import 'package:sportm8s/shared/animations/fade_slide_in.dart';
import 'package:sportm8s/shared/l10n/relative_day_label.dart';
import 'package:sportm8s/shared/theme/sportm8s_theme.dart';
import 'package:sportm8s/shared/widgets/capacity_bar.dart';
import 'package:sportm8s/shared/widgets/info_chip.dart';

/// Slides up a quick preview of [event] (sport, name, when, description,
/// capacity) with one action button.
///
/// Resolves to `true` when the user taps the action ("Open event" /
/// "Manage event"), `false` / `null` when the sheet is dismissed.
Future<bool?> showEventPreviewSheet(
  BuildContext context, {
  required MapEventData event,
  required bool isCreator,
  required bool isParticipant,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => _EventPreviewSheet(
      event: event,
      isCreator: isCreator,
      isParticipant: isParticipant,
    ),
  );
}

class _EventPreviewSheet extends StatelessWidget {
  final MapEventData event;
  final bool isCreator;
  final bool isParticipant;

  const _EventPreviewSheet({
    required this.event,
    required this.isCreator,
    required this.isParticipant,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final sportColor = SportEventUtils.getSportEventColor(event.sportEventType);
    final isPast = EventUtility.isEventPastDate(event);
    final capacity = event.capacity;
    final spotsLeft = (capacity.maxParticipants - capacity.currentParticipants).clamp(0, capacity.maxParticipants);
    final isFull = capacity.maxParticipants > 0 && spotsLeft == 0;
    final canManage = isCreator && !isPast;

    final sections = <Widget>[
      // HEADER: badge + sport name + event name
      Row(
        children: [
          SportBadge(sportType: event.sportEventType, size: 56),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  SportEventUtils.getSportEventTypeToLocValue(event.sportEventType, l10n).toUpperCase(),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: sportColor,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  event.eventName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleLarge,
                ),
              ],
            ),
          ),
        ],
      ),

      // FACTS
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          InfoChip(
            icon: Icons.event_rounded,
            label: relativeDayLabel(context, event.eventStartDate),
            color: SportM8sColors.info,
          ),
          InfoChip(
            icon: Icons.schedule_rounded,
            label: event.eventDuration.to24h(),
            color: SportM8sColors.info,
          ),
          if (isPast)
            InfoChip(
              icon: Icons.history_rounded,
              label: l10n?.map_Preview_Ended ?? 'Ended',
              color: SportM8sColors.disabled,
            )
          else if (isCreator)
            InfoChip(
              icon: Icons.star_rounded,
              label: l10n?.map_Preview_YourEvent ?? 'Your event',
              color: theme.colorScheme.primary,
            )
          else if (isParticipant)
            InfoChip(
              icon: Icons.check_circle_rounded,
              label: l10n?.map_Preview_YouAreIn ?? "You're in",
              color: SportM8sColors.success,
            ),
        ],
      ),

      // DESCRIPTION
      if (event.eventDescription.trim().isNotEmpty)
        Text(
          event.eventDescription,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            height: 1.4,
          ),
        ),

      // CAPACITY
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.group_rounded, size: 18, color: theme.colorScheme.onSurfaceVariant),
              const SizedBox(width: 6),
              Text(
                '${capacity.currentParticipants}/${capacity.maxParticipants}',
                style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              Text(
                isFull
                    ? (l10n?.map_Event_Button_Full ?? 'Full')
                    : (l10n?.map_Preview_SpotsLeft(spotsLeft) ?? '$spotsLeft spots left'),
                style: theme.textTheme.labelMedium?.copyWith(
                  color: isFull ? SportM8sColors.warning : theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          CapacityBar(
            current: capacity.currentParticipants,
            max: capacity.maxParticipants,
            color: sportColor,
          ),
        ],
      ),

      // ACTION
      SizedBox(
        height: 52,
        child: FilledButton.icon(
          onPressed: () => Navigator.of(context).pop(true),
          icon: Icon(canManage ? Icons.edit_rounded : Icons.arrow_forward_rounded),
          label: Text(
            canManage
                ? (l10n?.map_Preview_ManageEvent ?? 'Manage event')
                : (l10n?.map_Preview_OpenEvent ?? 'Open event'),
          ),
        ),
      ),
    ];

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (int i = 0; i < sections.length; i++) ...[
              if (i > 0) const SizedBox(height: 16),
              FadeSlideIn.staggered(index: i, child: sections[i]),
            ],
          ],
        ),
      ),
    );
  }
}
