import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:sportm8s/core/location/location_providers.dart';
import 'package:sportm8s/features/events/presentation/widgets/event_place_section.dart';
import 'package:sportm8s/features/events/presentation/sport_utility.dart';
import 'package:sportm8s/features/events/presentation/widgets/max_participants_field.dart';
import 'package:sportm8s/features/events/presentation/widgets/sport_type_picker.dart';
import 'package:sportm8s/shared/animations/fade_slide_in.dart';
import 'package:sportm8s/shared/l10n/localised_key_value.dart';
import 'package:sportm8s/core/extensions/input_formatters.dart';
import 'package:sportm8s/core/logging/logger_service.dart';
import 'package:sportm8s/features/events/presentation/controllers/map_modify_event_controller.dart';
import 'package:sportm8s/features/events/presentation/validators/map_modify_event_validator.dart';
import 'package:sportm8s/features/events/presentation/create/widgets/map_create_event_date_picker.dart';
import 'package:sportm8s/shared/widgets/card_container.dart';
import 'package:sportm8s/features/events/presentation/widgets/map_event_text_field_widget.dart';
import 'package:sportm8s/features/events/presentation/widgets/map_event_panel_container.dart';
import 'package:sportm8s/features/events/domain/event_enums.dart';
import 'package:sportm8s/features/events/domain/map_event_data.dart';
import 'package:sportm8s/features/events/data/events_api.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

class MapCreateEventPanel extends StatefulWidget{
  final void Function(MapEventData , BuildContext) onApplyClicked;
  final EventsApi serverSportService;
  /// Chosen on the previous screen; here only used for the place name.
  final LatLng position;
  /// Place picked in the search box, `null` when only the pin was moved.
  final String? selectedPlaceName;

  @override
  State<StatefulWidget> createState() => _MapCreateEventPanel();

  const MapCreateEventPanel(this.onApplyClicked , this.serverSportService, {super.key, required this.position, this.selectedPlaceName});
}

class _MapCreateEventPanel extends State<MapCreateEventPanel>{

  // Owned by the State (B9): a rebuilt widget must not bring a fresh,
  // uninitialised controller or dispose the wrong one.
  final MapModifyEventController _controller = MapModifyEventController();
  final MapModifyEventValidator _validator = MapModifyEventValidator(LoggerService());

  @override
  void initState() {
    super.initState();

    _controller.init();
    _controller.addListener(onControllerChanged);
  }

  @override
  void dispose() {
    _controller.removeListener(onControllerChanged);
    _controller.dispose();
    super.dispose();
  }

  void onControllerChanged(){
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final selectedSport = _controller.sportEventTypeValue;

    final sections = <Widget>[
      CardContainer(
        title: l10n?.event_Section_Details ?? "Details",
        icon: Icons.edit_note_rounded,
        child: Column(
          children: [
            MapEventTextFieldWidget(
              50,
              null,
              null,
              focusNode: _controller.nameFieldFocusNode,
              controller: _controller.eventNameController,
              localisedKeyValue: LocalisedKeyValue(l10n?.event_Title_EventName, "Event Name"),
              textInputType: TextInputType.text,
              prefixIcon: Icons.title_rounded,
            ),
            const SizedBox(height: 8),
            MapEventTextFieldWidget(
              150,
              null,
              null,
              focusNode: _controller.descriptionFieldFocusNode,
              controller: _controller.eventDescriptionController,
              localisedKeyValue: LocalisedKeyValue(l10n?.event_Title_EventDescription, "Event Description"),
              textInputType: TextInputType.text,
              minLines: 3,
            ),
          ],
        ),
      ),
      EventPlaceSection(placeName: widget.selectedPlaceName ?? '', position: widget.position),
      CardContainer(
        title: l10n?.event_Title_SportType ?? "Sport Type",
        icon: Icons.sports_rounded,
        accentColor: selectedSport == SportEventType.Invalid ? null : SportEventUtils.getSportEventColor(selectedSport),
        child: SportTypePicker(
          selected: selectedSport,
          onChanged: (type) => _controller.onDropdownSportEventTypeChanged(type.name),
        ),
      ),
      CardContainer(
        title: l10n?.event_Title_MaxParticipants ?? "Max Participants",
        icon: Icons.groups_rounded,
        child: MaxParticipantsField(
          controller: _controller.eventMaxParticipantsController,
          focusNode: _controller.maxParticipantsFocusNode,
          label: LocalisedKeyValue(l10n?.event_Title_MaxParticipants, "Max Participants"),
          minValue: 1,
          textInputFormatters: [GreaterThanFormatter(0)],
        ),
      ),
      MapCreateEventDatePicker(_controller.onEventDateTimeSelected, _controller.eventDate, _controller.onEventTimeOfDatSelected , _controller.eventTime),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
        child: SizedBox(
          height: 54,
          child: FilledButton.icon(
            onPressed: _onAppliedCreateEvent,
            icon: const Icon(Icons.check_rounded),
            label: Text(l10n?.event_Title_CreateEvent ?? "Create Event"),
          ),
        ),
      ),
    ];

    return MapEventPanelContainer(
      child: ListView(
        padding: const EdgeInsets.only(top: 6, bottom: 32),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          for (int i = 0; i < sections.length; i++)
            FadeSlideIn.staggered(index: i, child: sections[i]),
        ],
      ),
    );
  }

  void _onAppliedCreateEvent(){
    if(_validator.checkIfMissingSomeData(context , _controller)){
      return;
    }

    // The same name the Place card shows. Empty while it isn't known.
    final placeName = widget.selectedPlaceName ??
        ProviderScope.containerOf(context, listen: false).read(placeNameProvider(widget.position)).valueOrNull ??
        '';

    MapEventData mapEventData = MapEventData(
        eventName: _controller.eventNameValue,
        eventPlaceName: placeName,
        eventDescription: _controller.eventDescriptionValue,
        sportEventType: _controller.sportEventTypeValue,
        //This is zero, but in MapSideView is providing a value
        position: LatLng(0, 0),
        capacity: Capacity(maxParticipants: _controller.maxParticipantsValue, currentParticipants: 1),
        eventID: "",
        creatorID: "",
        participantsIDs: <String,Participant>{},
        eventStartDate: _controller.eventDate!,
        eventDuration: _controller.eventTime!
    );
    widget.onApplyClicked(mapEventData , context);
  }

}
