import 'package:flutter/material.dart';
import 'package:sportm8s/core/enums/enums_container.dart';
import 'package:sportm8s/core/extensions/string_extensions.dart';
import 'package:sportm8s/core/styles/map_event_widget_text_style.dart';
import 'package:sportm8s/core/utility/sport_utility.dart';
import 'package:sportm8s/dto/api_result.dart';
import 'package:sportm8s/dto/list_response.dart';
import 'package:sportm8s/dto/user_display_name_id_dto.dart';
import 'package:sportm8s/events/widgets/map_event_join_button.dart';
import 'package:sportm8s/events/widgets/map_event_participant_widget.dart';
import 'package:sportm8s/events/map_event_widget_container.dart';
import 'package:sportm8s/map/engine/sport_event_repository.dart';
import 'package:sportm8s/map/models/map_event_data.dart';
import 'package:sportm8s/services/server_sport_service.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';


class MapEventJoinScrollView extends StatefulWidget{
  MapEventData mapEventData;
  final ServerSportService sportService;
  final SportEventRepository sportRepository;
  final Future<void> Function(UserEventRequestType requestType) onUserButtonRequestSend;

  MapEventJoinScrollView(this.mapEventData , this.sportService , this.onUserButtonRequestSend , this.sportRepository);

  @override
  State<StatefulWidget> createState() => _MapEventJoinScrollView();
}

class _MapEventJoinScrollView extends State<MapEventJoinScrollView>{
  late Future<List<UserDisplayNameIDDTO>> _participantsFuture;

  @override
  void initState() {
    super.initState();
    _participantsFuture = _getEventParticipantsDisplayNames();
  }

  @override
  Widget build(BuildContext context) {
    // TODO: implement build
    final l10n = AppLocalizations.of(context);
    return ListView(
      children: [
        MapEventWidgetContainer(
            child: Column(children: [
              Text(
                l10n?.event_Title_EventName ?? "Event Name",
                style: Theme.of(context).textTheme.titleMedium?.mapEventWidgetTitle(context),
              ),
              Text(widget.mapEventData.eventName),
            ])
        ),
        MapEventWidgetContainer(
            child: Column(children: [
              Text(
                l10n?.event_Title_EventDescription ?? "Event Description",
                style: Theme.of(context).textTheme.titleMedium?.mapEventWidgetTitle(context),
              ),
              Text(widget.mapEventData.eventDescription),
            ])
        ),
        MapEventWidgetContainer(
            child: Column(children: [
              Text(
                l10n?.event_Title_EventType ?? "Event Type",
                style: Theme.of(context).textTheme.titleMedium?.mapEventWidgetTitle(context),
              ),
              Text(SportEventUtils.getSportEventTypeToLocValue(widget.mapEventData.sportEventType , AppLocalizations.of(context))),
            ])
        ),
        MapEventWidgetContainer(
            child: Column(children: [
              Text(
                l10n?.event_Title_EventStartDate ?? "Event Start Date",
                style: Theme.of(context).textTheme.titleMedium?.mapEventWidgetTitle(context),
              ),
              Text(widget.mapEventData.eventStartDate.toDate()),
            ])
        ),
        MapEventWidgetContainer(
            child: Column(children: [
              Text(
                l10n?.event_Title_EventStartTime ?? "Event Time",
                style: Theme.of(context).textTheme.titleMedium?.mapEventWidgetTitle(context),
              ),
              Text(widget.mapEventData.eventDuration.to24h()),
            ])
        ),

        MapEventWidgetContainer(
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
        MapEventJoinButton(widget.sportService,widget.mapEventData , _onUserEventButtonRequestReceived),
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
      var tryGetMapEventUpdated = widget.sportRepository.getMapSportEventDataBasedOnID(widget.mapEventData.eventID);
      if(tryGetMapEventUpdated.success){
        widget.mapEventData = tryGetMapEventUpdated.data!.eventData;
      }
      _participantsFuture = _getEventParticipantsDisplayNames();
    });
  }

  Future<List<UserDisplayNameIDDTO>> _getEventParticipantsDisplayNames() async {
    final result = await widget.sportService.getMapEventParticipantsDisplayNames(widget.mapEventData);
    if(result.success ) {
      return (result as OkResult<ListResponse<UserDisplayNameIDDTO>>).data.items;
    }
    else{
      return [];
    }
  }

}