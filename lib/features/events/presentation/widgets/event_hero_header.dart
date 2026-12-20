import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:sportm8s/core/extensions/date_time_formatting.dart';
import 'package:sportm8s/features/events/domain/map_event_data.dart';
import 'package:sportm8s/features/events/presentation/sport_utility.dart';
import 'package:sportm8s/features/events/presentation/widgets/sport_badge.dart';
import 'package:sportm8s/shared/l10n/relative_day_label.dart';
import 'package:sportm8s/shared/theme/sportm8s_theme.dart';
import 'package:sportm8s/shared/theme/sportm8s_tokens.dart';
import 'package:sportm8s/shared/widgets/info_chip.dart';

/// Top card of an event screen: sport badge, sport name, event name on a
/// gradient tinted with the sport colour, then fact chips (date, time, place
/// and any [extraChips], e.g. a status).
class EventHeroHeader extends StatelessWidget {
  final MapEventData event;
  final Future<String>? placeNameFuture;
  final List<Widget> extraChips;

  const EventHeroHeader({
    super.key,
    required this.event,
    this.placeNameFuture,
    this.extraChips = const [],
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final sportColor = SportEventUtils.getSportEventColor(event.sportEventType);

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 12, 20, 10),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: SportM8sRadius.lgAll,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(sportColor.withValues(alpha: 0.30), colorScheme.surfaceContainerHigh),
            colorScheme.surfaceContainerHigh,
          ],
        ),
        border: Border.all(color: sportColor.withValues(alpha: 0.45)),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SportBadge(sportType: event.sportEventType, size: 64),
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
                    const SizedBox(height: 4),
                    Text(
                      event.eventName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleLarge?.copyWith(height: 1.2),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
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
              if (placeNameFuture != null)
                FutureBuilder<String>(
                  future: placeNameFuture,
                  builder: (context, snapshot) {
                    // Only shown once known: a geocoding failure just hides it.
                    if (!snapshot.hasData || snapshot.data!.isEmpty) return const SizedBox.shrink();
                    return InfoChip(
                      icon: Icons.place_rounded,
                      label: snapshot.data!,
                      color: SportM8sColors.info,
                    );
                  },
                ),
              ...extraChips,
            ],
          ),
        ],
      ),
    );
  }
}
