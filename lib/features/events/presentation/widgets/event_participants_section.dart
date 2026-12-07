import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:sportm8s/features/events/domain/map_event_data.dart';
import 'package:sportm8s/features/events/presentation/sport_utility.dart';
import 'package:sportm8s/features/events/presentation/widgets/map_event_participant_widget.dart';
import 'package:sportm8s/features/user/data/user_display_name_id_dto.dart';
import 'package:sportm8s/shared/animations/fade_slide_in.dart';
import 'package:sportm8s/shared/theme/sportm8s_theme.dart';
import 'package:sportm8s/shared/widgets/capacity_bar.dart';
import 'package:sportm8s/shared/widgets/card_container.dart';

/// "Participants" card: count + spots left, capacity bar, then the list.
/// With [creatorView] each non-creator row gets a remove button that calls
/// [onRemoveParticipant].
class EventParticipantsSection extends StatelessWidget {
  final MapEventData event;
  final Future<List<UserDisplayNameIDDTO>> participantsFuture;
  final bool creatorView;
  final void Function(MapEventParticipantWidget participantWidget)? onRemoveParticipant;

  const EventParticipantsSection({
    super.key,
    required this.event,
    required this.participantsFuture,
    this.creatorView = false,
    this.onRemoveParticipant,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final sportColor = SportEventUtils.getSportEventColor(event.sportEventType);
    final capacity = event.capacity;
    final spotsLeft = (capacity.maxParticipants - capacity.currentParticipants).clamp(0, capacity.maxParticipants);
    final isFull = capacity.maxParticipants > 0 && spotsLeft == 0;

    return CardContainer(
      title: l10n?.event_Title_EventParticipants ?? 'Event Participants',
      icon: Icons.group_rounded,
      accentColor: sportColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                '${capacity.currentParticipants}/${capacity.maxParticipants}',
                style: theme.textTheme.titleMedium,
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
          CapacityBar(current: capacity.currentParticipants, max: capacity.maxParticipants, color: sportColor),
          const SizedBox(height: 12),
          FutureBuilder<List<UserDisplayNameIDDTO>>(
            future: participantsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.5)),
                  ),
                );
              }

              final participants = snapshot.data ?? const <UserDisplayNameIDDTO>[];
              if (snapshot.hasError || participants.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    snapshot.hasError
                        ? (l10n?.apiAction_LoadParticipants ?? 'Could not load participants')
                        : (l10n?.event_Participants_Empty ?? 'No participants yet'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                );
              }

              return Column(
                children: [
                  for (int i = 0; i < participants.length; i++)
                    FadeSlideIn.staggered(
                      key: ValueKey(participants[i].id),
                      index: i,
                      child: MapEventParticipantWidget(
                        participants[i].displayName,
                        20,
                        participants[i].id,
                        i,
                        creatorView,
                        participants[i].id == event.creatorID,
                        onRemoveParticipant,
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
