import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sportm8s/core/extensions/date_time_formatting.dart';
import 'package:sportm8s/core/location/location_providers.dart';
import 'package:sportm8s/core/location/location_utility.dart';
import 'package:sportm8s/features/calendar/presentation/widgets/calendar_overlapping_avatars.dart';
import 'package:sportm8s/features/events/domain/event_utility.dart';
import 'package:sportm8s/features/events/domain/map_event_data.dart';
import 'package:sportm8s/features/events/presentation/sport_utility.dart';
import 'package:sportm8s/features/events/presentation/widgets/sport_badge.dart';
import 'package:sportm8s/shared/animations/pressable_scale.dart';
import 'package:sportm8s/shared/theme/sportm8s_theme.dart';
import 'package:sportm8s/shared/theme/sportm8s_tokens.dart';
import 'package:sportm8s/shared/widgets/capacity_bar.dart';
import 'package:sportm8s/shared/widgets/info_chip.dart';

/// One event in the calendar list: sport badge + name, time / place /
/// distance chips, participants and capacity. Past events are faded.
///
/// The day is not repeated here, the list shows it as a header.
class CalendarEventsTile extends StatefulWidget{
  final MapEventData event;
  final bool isCreator;
  final ValueChanged<MapEventData> onTap;

  const CalendarEventsTile({super.key, required this.event, required this.isCreator, required this.onTap});

  @override
  State<StatefulWidget> createState() => _CalendarEventsTile();
}

class _CalendarEventsTile extends State<CalendarEventsTile>{

  @override
  void initState() {
    super.initState();
    widget.event.registerToDataChange(_onEventDataChanged);
  }

  @override
  void didUpdateWidget(covariant CalendarEventsTile oldWidget) {
    super.didUpdateWidget(oldWidget);

    if(oldWidget.event != widget.event){
      oldWidget.event.unregisterToDataChange(_onEventDataChanged);
      widget.event.registerToDataChange(_onEventDataChanged);
    }
  }

  @override
  void dispose() {
    widget.event.unregisterToDataChange(_onEventDataChanged);
    super.dispose();
  }

  void _onEventDataChanged(){
    if(!mounted) return;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final event = widget.event;
    final colorScheme = Theme.of(context).colorScheme;
    final sportColor = SportEventUtils.getSportEventColor(event.sportEventType);

    return Opacity(
      opacity: EventUtility.isEventPastDate(event) ? 0.6 : 1,
      child: PressableScale(
        pressedScale: 0.98,
        onTap: () => widget.onTap(event),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: SportM8sRadius.lgAll,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.alphaBlend(sportColor.withValues(alpha: 0.14), colorScheme.surfaceContainerHigh),
                colorScheme.surfaceContainerHigh,
              ],
            ),
            border: Border.all(color: sportColor.withValues(alpha: 0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(sportColor),
              const SizedBox(height: 12),
              _buildFacts(),
              const SizedBox(height: 12),
              _buildCapacity(sportColor),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(Color sportColor) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Row(
      children: [
        SportBadge(sportType: widget.event.sportEventType, size: 44, elevated: false),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                SportEventUtils.getSportEventTypeToShortLocValue(widget.event.sportEventType, l10n).toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                widget.event.eventName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
        const SizedBox(width: 4),
        Icon(Icons.chevron_right_rounded, color: theme.colorScheme.onSurfaceVariant),
      ],
    );
  }

  Widget _buildFacts() {
    final l10n = AppLocalizations.of(context);

    return Consumer(
      builder: (context, ref, _) {
        // Both appear once known; until then the chips are simply left out.
        final placeName = ref.watch(placeNameProvider(widget.event.position)).valueOrNull;
        final userPosition = ref.watch(currentPositionProvider).valueOrNull;

        return Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            InfoChip(
              icon: Icons.schedule_rounded,
              label: widget.event.eventDuration.to24h(),
              color: SportM8sColors.info,
              dense: true,
            ),
            if (placeName != null)
              InfoChip(
                icon: Icons.place_rounded,
                label: placeName,
                color: SportM8sColors.info,
                dense: true,
              ),
            if (userPosition != null)
              InfoChip(
                icon: Icons.near_me_rounded,
                label: LocationUtility.getDistanceKmText(userPosition, widget.event.position),
                color: SportM8sColors.info,
                dense: true,
              ),
            if (widget.isCreator)
              InfoChip(
                icon: Icons.star_rounded,
                label: l10n?.map_Preview_YourEvent ?? 'Your event',
                color: Theme.of(context).colorScheme.primary,
                dense: true,
              ),
          ],
        );
      },
    );
  }

  Widget _buildCapacity(Color sportColor) {
    final theme = Theme.of(context);
    final capacity = widget.event.capacity;

    return Row(
      children: [
        if (widget.event.participantsIDs.isNotEmpty) ...[
          CalendarOverlappingAvatars(participants: widget.event.participantsIDs.values.toList()),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: CapacityBar(
            current: capacity.currentParticipants,
            max: capacity.maxParticipants,
            color: sportColor,
            height: 6,
          ),
        ),
        const SizedBox(width: 12),
        Text(
          '${capacity.currentParticipants}/${capacity.maxParticipants}',
          style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}
