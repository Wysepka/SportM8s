import 'package:flutter/material.dart';
import 'package:sportm8s/features/events/domain/event_enums.dart';
import 'package:sportm8s/core/extensions/date_time_formatting.dart';
import 'package:sportm8s/shared/theme/text_styles.dart';
import 'package:sportm8s/shared/feedback/api_error_snackbar.dart';
import 'package:sportm8s/features/events/presentation/sport_utility.dart';
import 'package:sportm8s/core/network/api_result.dart';
import 'package:sportm8s/core/network/list_response.dart';
import 'package:sportm8s/features/user/data/user_display_name_id_dto.dart';
import 'package:sportm8s/features/events/presentation/join/widgets/map_event_join_button.dart';
import 'package:sportm8s/features/events/presentation/widgets/map_event_participant_widget.dart';
import 'package:sportm8s/shared/widgets/card_container.dart';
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
  // Local copy: refreshed from the repository after join/leave.
  late MapEventData _mapEventData;

  @override
  void initState() {
    super.initState();
    _mapEventData = widget.mapEventData;
    _participantsFuture = _getEventParticipantsDisplayNames();
  }

  @override
  Widget build(BuildContext context) {
    // TODO: implement build
    final l10n = AppLocalizations.of(context);
    return ListView(
      children: [
        CardContainer(
            child: Column(children: [
              Text(
                l10n?.event_Title_EventName ?? "Event Name",
                style: Theme.of(context).textTheme.titleMedium?.mapEventWidgetTitle(context),
              ),
              Text(_mapEventData.eventName),
            ])
        ),
        CardContainer(
            child: Column(children: [
              Text(
                l10n?.event_Title_EventDescription ?? "Event Description",
                style: Theme.of(context).textTheme.titleMedium?.mapEventWidgetTitle(context),
              ),
              Text(_mapEventData.eventDescription),
            ])
        ),
        CardContainer(
            child: Column(children: [
              Text(
                l10n?.event_Title_EventType ?? "Event Type",
                style: Theme.of(context).textTheme.titleMedium?.mapEventWidgetTitle(context),
              ),
              Text(SportEventUtils.getSportEventTypeToLocValue(_mapEventData.sportEventType , AppLocalizations.of(context))),
            ])
        ),
        CardContainer(
            child: Column(children: [
              Text(
                l10n?.event_Title_EventStartDate ?? "Event Start Date",
                style: Theme.of(context).textTheme.titleMedium?.mapEventWidgetTitle(context),
              ),
              Text(_mapEventData.eventStartDate.toDate()),
            ])
        ),
        CardContainer(
            child: Column(children: [
              Text(
                l10n?.event_Title_EventStartTime ?? "Event Time",
                style: Theme.of(context).textTheme.titleMedium?.mapEventWidgetTitle(context),
              ),
              Text(_mapEventData.eventDuration.to24h()),
            ])
        ),

        CardContainer(
            child: Column(children: [
              Text(
                  l10n?.event_Title_EventParticipants ?? "Event Participants",
                  style: Theme.of(context).textTheme.titleMedium?.mapEventWidgetTitle(context),
              ),
              FutureBuilder<List<UserDisplayNameIDDTO>>(
                future: _participantsFuture,
                builder: (BuildContext context, AsyncSnapshot<List<UserDisplayNameIDDTO>> snapshot) {
                  if(snapshot.connectionState == ConnectionState.waiting){
                    return Center(
                      child: CircularProgressIndicator(),
                    );
                  }
                  if(snapshot.hasError){
                    return Center(
                      child: Text("Could not Load Participants | E:${snapshot.error}"),
                    );
                  }
                  if(!snapshot.hasData){
                    return Center(
                      child: Text("No Participants, this is error since there should be at least one participant"),
                    );
                  }

                  return ListView.builder(
                    shrinkWrap: true,
                    physics: NeverScrollableScrollPhysics(),
                    itemCount: snapshot.data!.length,
                    itemBuilder: (context, index) {
                      String participantDisplayName = snapshot.data![index].displayName;
                      String participantID = snapshot.data![index].id;
                      return MapEventParticipantWidget(participantDisplayName, 20, participantID , index , false, false , null);
                    }
                  );
                },
              ),

            ])
        ),
        MapEventJoinButton(widget.sportService,_mapEventData , _onUserEventButtonRequestReceived),
        SizedBox(
          height: 48,
        )
      ],
    );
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