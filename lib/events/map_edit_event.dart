import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sportm8s/core/containers/localised_key_value.dart';
import 'package:sportm8s/core/extensions/formatters_extensions.dart';
import 'package:sportm8s/core/logger/logger_service.dart';
import 'package:sportm8s/core/styles/map_event_widget_text_style.dart';
import 'package:sportm8s/core/utility/api_error_utility.dart';
import 'package:sportm8s/core/utility/sport_utility.dart';
import 'package:sportm8s/dto/api_result.dart';
import 'package:sportm8s/dto/list_response.dart';
import 'package:sportm8s/dto/user_display_name_id_dto.dart';
import 'package:sportm8s/events/controllers/map_modify_event_controller.dart';
import 'package:sportm8s/events/helpers/map_modify_event_validator.dart';
import 'package:sportm8s/events/map_event_widget_container.dart';
import 'package:sportm8s/events/widgets/map_create_event_date_picker.dart';
import 'package:sportm8s/events/widgets/map_event_delete_button.dart';
import 'package:sportm8s/events/widgets/map_event_participant_widget.dart';
import 'package:sportm8s/events/widgets/map_event_update_button.dart';
import 'package:sportm8s/map/containers/map_event_panel_container.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:sportm8s/map/models/map_event_data.dart';
import 'package:sportm8s/services/server_sport_service.dart';

import 'widgets/map_event_text_field_widget.dart';

class MapEditEvent extends ConsumerStatefulWidget{
  final MapEventData mapEventData;
  final MapModifyEventValidator mapModifyEventValidator = MapModifyEventValidator(LoggerService());
  final MapModifyEventController mapModifyEventController = MapModifyEventController();
  final Future<void> Function(MapEventData mapEventData) onEditEvent;
  final void Function(BuildContext) onDeletedEvent;

  MapEditEvent({super.key, required this.mapEventData , required this.onEditEvent , required this.onDeletedEvent});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _MapEditEvent();
}

class _MapEditEvent extends ConsumerState<MapEditEvent>{

  bool isUpdatingData = false;
  late Future<List<UserDisplayNameIDDTO>> _participantsFuture;

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    widget.mapModifyEventController.initWithMapEventData(widget.mapEventData);
    widget.mapModifyEventController.addListener(onControllerChanged);
    _participantsFuture = _getEventParticipantsDisplayNames();
  }

  @override
  void dispose() {
    widget.mapModifyEventController.removeListener(onControllerChanged);
    widget.mapModifyEventController.dispose();
    super.dispose();
  }

  void onControllerChanged(){
    setState(() {

    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return MapEventPanelContainer(
        child: IgnorePointer(
          ignoring: isUpdatingData,
          child: Stack(
            children:
              [
                if(isUpdatingData)...{
                  Positioned.fill(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text("Event is being updated"),
                          CircularProgressIndicator(),
                        ],
                      )
                  ),
                },
                Column(
                  children: [
                    Flexible(
                        fit: FlexFit.loose,
                        child: ListView(
                          children: [
                            MapEventWidgetContainer(
                                child: Column(children: [
                                  Text(
                                    l10n?.event_Title_EventName ?? "Event Name",
                                    style: Theme.of(context).textTheme.titleMedium?.mapEventWidgetTitle(context),
                                  ),
                                  SizedBox(height: 5,),
                                  MapEventTextFieldWidget(
                                    50,
                                    null,
                                    null,
                                    focusNode: widget.mapModifyEventController.nameFieldFocusNode,
                                    controller: widget.mapModifyEventController.eventNameController,
                                    localisedKeyValue: LocalisedKeyValue(l10n?.event_Title_EventName, "Event Name"),
                                    textInputType: TextInputType.text,
                                  ),                        ])
                            ),
                            MapEventWidgetContainer(
                                child: Column(children: [
                                  Text(
                                    l10n?.event_Title_EventDescription ?? "Event Description",
                                    style: Theme.of(context).textTheme.titleMedium?.mapEventWidgetTitle(context),
                                  ),
                                  SizedBox(height: 5,),
                                  MapEventTextFieldWidget(
                                    150,
                                    null,
                                    null,
                                    focusNode: widget.mapModifyEventController.descriptionFieldFocusNode,
                                    controller: widget.mapModifyEventController.eventDescriptionController,
                                    localisedKeyValue: LocalisedKeyValue(l10n?.event_Title_EventDescription, "Event Description"),
                                    textInputType: TextInputType.text,
                                  ),                            ])
                            ),
                            MapEventWidgetContainer(
                              child: Column(
                                children: [
                                  Text(
                                    l10n?.event_Title_MaxParticipants ?? "Max Participants",
                                    style: Theme.of(context).textTheme.titleMedium?.mapEventWidgetTitle(context),
                                  ),
                                  SizedBox(
                                    height: 5,
                                  ),
                                  MapEventTextFieldWidget(
                                    null,
                                    [GreaterThanFormatter(widget.mapEventData.capacity.currentParticipants)],
                                    (value) {widget.mapModifyEventValidator.validateMaxParticipantsValue(value, widget.mapModifyEventController , widget.mapEventData);},
                                    focusNode: widget.mapModifyEventController.maxParticipantsFocusNode,
                                    controller: widget.mapModifyEventController.eventMaxParticipantsController,
                                    localisedKeyValue: LocalisedKeyValue(l10n?.event_Title_MaxParticipants, "Max Participants"),
                                    textInputType: TextInputType.number,
                                  ),
                                ],
                              ),
                            ),
                            MapEventWidgetContainer(
                                child: Column(children: [
                                  Text(
                                    l10n?.event_Title_EventType ?? "Event Type",
                                    style: Theme.of(context).textTheme.titleMedium?.mapEventWidgetTitle(context),
                                  ),
                                  SportEventUtils.getSportTypeDropdownButtonCreateEvent(widget.mapModifyEventController.onDropdownSportEventTypeChanged , widget.mapModifyEventController.getSelectedSportEventType ,20 , widget.mapModifyEventController.sportTypeFocusNode , context)
                                ])
                            ),
                            MapCreateEventDatePicker(widget.mapModifyEventController.onEventDateTimeSelected, widget.mapModifyEventController.eventDate, widget.mapModifyEventController.onEventTimeOfDatSelected , widget.mapModifyEventController.eventTime),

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
                                            bool isUserCreator = participantID == widget.mapEventData.creatorID;
                                            return MapEventParticipantWidget(participantDisplayName, 20, participantID , index , true ,isUserCreator, deleteParticipant );
                                          }
                                      );
                                    },
                                  ),

                                ])
                            ),
                            MapEventUpdateButton(onMapEventUpdateButtonClicked),
                            SizedBox(
                              height: 10,
                            ),
                            MapEventDeleteButton(deleteEvent),
                            SizedBox(
                              height: 48,
                            )
                          ],
                        )
                    ),
                  ],
                ),
            ]
          ),
        )
    );
  }

  /// Shows the "being updated" overlay while [request] runs, and always hides
  /// it again (also when [request] throws).
  Future<T> _whileUpdating<T>(Future<T> Function() request) async {
    setState(() {
      isUpdatingData = true;
    });
    try {
      return await request();
    } finally {
      if (mounted) {
        setState(() {
          isUpdatingData = false;
        });
      }
    }
  }

  void deleteEvent() async {
    final sportServerService = ref.read(serverSportServiceProvider);
    final result = await _whileUpdating(() => sportServerService.deleteSportEvent(widget.mapEventData));
    if(!mounted) return;
    if (showApiError(context, result, failedAction: AppLocalizations.of(context)?.apiAction_DeleteEvent)) return;
    widget.onDeletedEvent(context);
  }

  void deleteParticipant(MapEventParticipantWidget mapEventParticipantWidget) async {
    final sportServerService = ref.read(serverSportServiceProvider);
    final result = await _whileUpdating(() => sportServerService.removeParticipantFromEvent(
        widget.mapEventData, mapEventParticipantWidget.participantID));
    if(!mounted) return;
    showApiError(context, result, failedAction: AppLocalizations.of(context)?.apiAction_RemoveParticipant);
    setState(() {
      _participantsFuture = _getEventParticipantsDisplayNames();
    });
  }

  void onMapEventUpdateButtonClicked() async {
    // onEditEvent shows its own API error, so only the overlay is handled here.
    await _whileUpdating(() {
      MapEventData mapEventData = MapEventData(
          eventName: widget.mapModifyEventController.eventNameValue,
          eventDescription: widget.mapModifyEventController.eventDescriptionValue,
          sportEventType: widget.mapModifyEventController.sportEventTypeValue,
          //This is zero, but in MapSideView is providing a value
          position: widget.mapEventData.position,
          capacity: Capacity(maxParticipants: widget.mapModifyEventController.maxParticipantsValue, currentParticipants: widget.mapEventData.capacity.currentParticipants),
          eventID: widget.mapEventData.eventID,
          creatorID: widget.mapEventData.creatorID,
          participantsIDs: widget.mapEventData.participantsIDs,
          eventStartDate: widget.mapModifyEventController.eventDate!,
          eventDuration: widget.mapModifyEventController.eventTime!
      );
      return widget.onEditEvent(mapEventData);
    });
  }

  Future<List<UserDisplayNameIDDTO>> _getEventParticipantsDisplayNames() async {
    final sportServerService = ref.read(serverSportServiceProvider);
    final result = await sportServerService.getMapEventParticipantsDisplayNames(widget.mapEventData);
    if (result is OkResult<ListResponse<UserDisplayNameIDDTO>>) {
      return result.data.items;
    }
    if (mounted) {
      showApiError(context, result, failedAction: AppLocalizations.of(context)?.apiAction_LoadParticipants);
    }
    return [];
  }

}