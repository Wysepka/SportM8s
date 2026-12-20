import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sportm8s/core/location/location_utility.dart';
import 'package:sportm8s/features/events/domain/event_enums.dart';
import 'package:sportm8s/features/events/domain/event_utility.dart';
import 'package:sportm8s/features/events/presentation/widgets/event_hero_header.dart';
import 'package:sportm8s/features/events/presentation/widgets/event_participants_section.dart';
import 'package:sportm8s/features/user/application/current_user_provider.dart';
import 'package:sportm8s/shared/animations/fade_slide_in.dart';
import 'package:sportm8s/shared/feedback/api_error_snackbar.dart';
import 'package:sportm8s/core/network/api_result.dart';
import 'package:sportm8s/core/network/list_response.dart';
import 'package:sportm8s/features/user/data/user_display_name_id_dto.dart';
import 'package:sportm8s/features/events/presentation/join/widgets/map_event_join_button.dart';
import 'package:sportm8s/shared/theme/sportm8s_theme.dart';
import 'package:sportm8s/shared/widgets/card_container.dart';
import 'package:sportm8s/shared/widgets/info_chip.dart';
import 'package:sportm8s/features/map/engine/sport_event_repository.dart';
import 'package:sportm8s/features/events/domain/map_event_data.dart';
import 'package:sportm8s/features/events/data/events_api.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';


class MapEventJoinScrollView extends StatefulWidget{
  final MapEventData mapEventData;
  final EventsApi sportService;
  final SportEventRepository sportRepository;
  final Future<void> Function(UserEventRequestType requestType) onUserButtonRequestSend;

  const MapEventJoinScrollView(this.mapEventData , this.sportService , this.onUserButtonRequestSend , this.sportRepository, {super.key});

  @override
  State<StatefulWidget> createState() => _MapEventJoinScrollView();
}

class _MapEventJoinScrollView extends State<MapEventJoinScrollView>{
  late Future<List<UserDisplayNameIDDTO>> _participantsFuture;
  late final Future<String> _placeNameFuture;
  // Local copy: refreshed from the repository after join/leave.
  late MapEventData _mapEventData;

  @override
  void initState() {
    super.initState();
    _mapEventData = widget.mapEventData;
    _participantsFuture = _getEventParticipantsDisplayNames();
    _placeNameFuture = LocationUtility.getShortPlaceNameFromLatLng(_mapEventData.position)
        .then((name) => name == 'Unknown place' ? '' : name);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    final sections = <Widget>[
      Consumer(
        builder: (context, ref, _) {
          final statusChip = _statusChip(ref.watch(currentUserProvider).valueOrNull, l10n);
          return EventHeroHeader(
            event: _mapEventData,
            placeNameFuture: _placeNameFuture,
            extraChips: [if (statusChip != null) statusChip],
          );
        },
      ),
      if (_mapEventData.eventDescription.trim().isNotEmpty)
        CardContainer(
          title: l10n?.event_Title_EventDescription ?? "Event Description",
          icon: Icons.notes_rounded,
          child: Text(
            _mapEventData.eventDescription,
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
          ),
        ),
      EventParticipantsSection(
        event: _mapEventData,
        participantsFuture: _participantsFuture,
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
        child: MapEventJoinButton(widget.sportService, _mapEventData, _onUserEventButtonRequestReceived),
      ),
    ];

    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        for (int i = 0; i < sections.length; i++)
          FadeSlideIn.staggered(index: i, child: sections[i]),
      ],
    );
  }

  /// "Ended" / "Your event" / "You're in", or nothing.
  Widget? _statusChip(CurrentUser? currentUser, AppLocalizations? l10n) {
    if (EventUtility.isEventPastDate(_mapEventData)) {
      return InfoChip(
        icon: Icons.history_rounded,
        label: l10n?.map_Preview_Ended ?? 'Ended',
        color: SportM8sColors.disabled,
      );
    }
    if (currentUser == null) return null;
    if (currentUser.isCreatorOf(_mapEventData)) {
      return InfoChip(
        icon: Icons.star_rounded,
        label: l10n?.map_Preview_YourEvent ?? 'Your event',
        color: SportM8sColors.accent,
      );
    }
    if (currentUser.isParticipantOf(_mapEventData)) {
      return InfoChip(
        icon: Icons.check_circle_rounded,
        label: l10n?.map_Preview_YouAreIn ?? "You're in",
        color: SportM8sColors.success,
      );
    }
    return null;
  }

  void _onUserEventButtonRequestReceived(UserEventRequestType requestType) async {
    await widget.onUserButtonRequestSend(requestType);
    if(!mounted) return;
    setState(() {
      var tryGetMapEventUpdated = widget.sportRepository.getMapSportEventDataBasedOnID(_mapEventData.eventID);
      if(tryGetMapEventUpdated.success){
        _mapEventData = tryGetMapEventUpdated.data!.eventData;
      }
      _participantsFuture = _getEventParticipantsDisplayNames();
    });
  }

  Future<List<UserDisplayNameIDDTO>> _getEventParticipantsDisplayNames() async {
    final result = await widget.sportService.getMapEventParticipantsDisplayNames(_mapEventData);
    if (result is OkResult<ListResponse<UserDisplayNameIDDTO>>) {
      return result.data.items;
    }
    if (mounted) {
      showApiError(context, result, failedAction: AppLocalizations.of(context)?.apiAction_LoadParticipants);
    }
    return [];
  }

}
