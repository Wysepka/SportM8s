import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:sportm8s/shared/l10n/localised_key_value.dart';
import 'package:sportm8s/core/extensions/input_formatters.dart';
import 'package:sportm8s/core/logging/logger_service.dart';
import 'package:sportm8s/shared/theme/text_styles.dart';
import 'package:sportm8s/features/events/presentation/sport_utility.dart';
import 'package:sportm8s/features/events/presentation/controllers/map_modify_event_controller.dart';
import 'package:sportm8s/features/events/presentation/validators/map_modify_event_validator.dart';
import 'package:sportm8s/features/events/presentation/create/widgets/map_create_event_date_picker.dart';
import 'package:sportm8s/shared/widgets/card_container.dart';
import 'package:sportm8s/features/events/presentation/widgets/map_event_text_field_widget.dart';
import 'package:sportm8s/features/events/presentation/widgets/map_event_panel_container.dart';
import 'package:sportm8s/features/events/domain/map_event_data.dart';
import 'package:sportm8s/features/events/data/events_api.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

class MapCreateEventPanel extends StatefulWidget{
  final void Function(MapEventData , BuildContext) onApplyClicked;
  final EventsApi serverSportService;
  final MapModifyEventController mapModifyEventController = MapModifyEventController();
  final MapModifyEventValidator mapModifyEventValidator = MapModifyEventValidator(LoggerService());

  @override
  State<StatefulWidget> createState() => _MapCreateEventPanel();

  MapCreateEventPanel(this.onApplyClicked , this.serverSportService, {super.key});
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
      child: Column(
          children: [
            Expanded(
              child: ListView(
                children: [
                  CardContainer(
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
                  CardContainer(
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
                  CardContainer(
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
                  CardContainer(
                    child:
                      Column(
                          children: [
                            Text(
                              l10n?.event_Title_SportType ?? "Sport Type",
                              style: Theme.of(context).textTheme.titleMedium?.mapEventWidgetTitle(context),
                            ),
                            SportEventUtils.getSportTypeDropdownButtonCreateEvent(widget.mapModifyEventController.onDropdownSportEventTypeChanged , widget.mapModifyEventController.getSelectedSportEventType ,20 , widget.mapModifyEventController.sportTypeFocusNode , context)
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