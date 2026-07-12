import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';
import 'package:sportm8s/core/containers/localised_key_value.dart';
import 'package:sportm8s/core/enums/enums_container.dart';
import 'package:sportm8s/core/extensions/formatters_extensions.dart';
import 'package:sportm8s/core/logger/logger_service.dart';
import 'package:sportm8s/core/styles/map_event_widget_text_style.dart';
import 'package:sportm8s/core/utility/sport_utility.dart';
import 'package:sportm8s/events/controllers/map_modify_event_controller.dart';
import 'package:sportm8s/events/helpers/map_modify_event_validator.dart';
import 'package:sportm8s/events/widgets/map_create_event_date_picker.dart';
import 'package:sportm8s/events/map_event_top_panel.dart';
import 'package:sportm8s/events/map_event_widget_container.dart';
import 'package:sportm8s/events/widgets/map_event_text_field_widget.dart';
import '../map/containers/map_event_panel_container.dart';
import '../map/models/map_event_data.dart';
import '../services/server_sport_service.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

class MapCreateEventPanel extends StatefulWidget{
  void Function(MapEventData , BuildContext) onApplyClicked;
  ServerSportService serverSportService;
  final MapModifyEventController mapModifyEventController = MapModifyEventController();
  final MapModifyEventValidator mapModifyEventValidator = MapModifyEventValidator(LoggerService());

  @override
  State<StatefulWidget> createState() => _MapCreateEventPanel();

  MapCreateEventPanel(this.onApplyClicked , this.serverSportService);
}

class _MapCreateEventPanel extends State<MapCreateEventPanel>{

  @override
  void initState() {
    // TODO: implement initState
    super.initState();

    widget.mapModifyEventController.init();
    widget.mapModifyEventController.addListener(onControllerChanged);
  }

  @override
  void dispose() {
    // TODO: implement dispose
    super.dispose();

    widget.mapModifyEventController.dispose();
    widget.mapModifyEventController.removeListener(onControllerChanged);
  }

  void onControllerChanged(){
    setState(() {

    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return MapEventPanelContainer(
      child: Column(
          children: [
            //MapEventTopPanel(_onDismissCreateEvent, l10n?.event_Title_CreateEvent ?? "Create Event"),
            Expanded(
              child: ListView(
                children: [
                  MapEventWidgetContainer(
                    child: Column(
                      children: [
                        Text(
                          l10n?.event_Title_EventName ?? "Event Name",
                          style: Theme.of(context).textTheme.titleMedium?.mapEventWidgetTitle(context),
                        ),
                        SizedBox(
                          height: 5,
                        ),
                        MapEventTextFieldWidget(
                            50,
                            null,
                            null,
                            focusNode: widget.mapModifyEventController.nameFieldFocusNode,
                            controller: widget.mapModifyEventController.eventNameController,
                            localisedKeyValue: LocalisedKeyValue(l10n?.event_Title_EventName, "Event Name"),
                            textInputType: TextInputType.text,
                        ),
                      ],
                    ),
                  ),
                  MapEventWidgetContainer(
                    child: Column(
                      children: [
                        Text(
                          l10n?.event_Title_EventDescription ?? "Event Description",
                          style: Theme.of(context).textTheme.titleMedium?.mapEventWidgetTitle(context),
                        ),
                        SizedBox(
                          height: 5,
                        ),
                        MapEventTextFieldWidget(
                            150,
                            null,
                            null,
                            focusNode: widget.mapModifyEventController.descriptionFieldFocusNode,
                            controller: widget.mapModifyEventController.eventDescriptionController,
                            localisedKeyValue: LocalisedKeyValue(l10n?.event_Title_EventDescription, "Event Description"),
                            textInputType: TextInputType.text,
                        ),
                      ],
                    ),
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
                            [GreaterThanFormatter(0)],
                            null,
                            focusNode: widget.mapModifyEventController.maxParticipantsFocusNode,
                            controller: widget.mapModifyEventController.eventMaxParticipantsController,
                            localisedKeyValue: LocalisedKeyValue(l10n?.event_Title_MaxParticipants, "Max Participants"),
                            textInputType: TextInputType.number,
                        ),
                      ],
                    ),
                  ),
                  MapEventWidgetContainer(
                    child:
                      Column(
                          children: [
                            Text(
                              l10n?.event_Title_SportType ?? "Sport Type",
                              style: Theme.of(context).textTheme.titleMedium?.mapEventWidgetTitle(context),
                            ),
                            SportEventUtils.getSportTypeDropdownButton_CreateEvent(widget.mapModifyEventController.onDropdownSportEventTypeChanged , widget.mapModifyEventController.getSelectedSportEventType ,20 , widget.mapModifyEventController.sportTypeFocusNode , context)
                          ]
                      ),
                  ),
                  MapCreateEventDatePicker(widget.mapModifyEventController.onEventDateTimeSelected, widget.mapModifyEventController.eventDate, widget.mapModifyEventController.onEventTimeOfDatSelected , widget.mapModifyEventController.eventTime),
                  ElevatedButton(
                      onPressed: _onAppliedCreateEvent,
                      child: Text(
                          l10n?.event_Button_Submit ?? "Submit"
                      ))
                ],
              ),
            )
          ]
      ),
    );
  }

  void _onAppliedCreateEvent(){
    if(widget.mapModifyEventValidator.checkIfMissingSomeData(context , widget.mapModifyEventController)){
      return;
    }

    MapEventData mapEventData = MapEventData(
        eventName: widget.mapModifyEventController.eventNameValue,
        eventDescription: widget.mapModifyEventController.eventDescriptionValue,
        sportEventType: widget.mapModifyEventController.sportEventTypeValue,
        //This is zero, but in MapSideView is providing a value
        position: LatLng(0, 0),
        capacity: Capacity(maxParticipants: widget.mapModifyEventController.maxParticipantsValue, currentParticipants: 1),
        eventID: "",
        creatorID: "",
        participantsIDs: <String,Participant>{},
        eventStartDate: widget.mapModifyEventController.eventDate!,
        eventDuration: widget.mapModifyEventController.eventTime!
    );
    widget.onApplyClicked(mapEventData , context);
    //widget.onApplyClicked();
  }

}