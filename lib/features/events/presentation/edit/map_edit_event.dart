import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sportm8s/features/events/presentation/widgets/event_participants_section.dart';
import 'package:sportm8s/features/events/presentation/widgets/max_participants_field.dart';
import 'package:sportm8s/features/events/presentation/widgets/sport_type_picker.dart';
import 'package:sportm8s/shared/animations/fade_slide_in.dart';
import 'package:sportm8s/shared/l10n/localised_key_value.dart';
import 'package:sportm8s/core/extensions/input_formatters.dart';
import 'package:sportm8s/core/logging/logger_service.dart';
import 'package:sportm8s/shared/feedback/api_error_snackbar.dart';
import 'package:sportm8s/features/events/presentation/sport_utility.dart';
import 'package:sportm8s/core/network/api_result.dart';
import 'package:sportm8s/core/network/list_response.dart';
import 'package:sportm8s/features/user/data/user_display_name_id_dto.dart';
import 'package:sportm8s/features/events/presentation/controllers/map_modify_event_controller.dart';
import 'package:sportm8s/features/events/presentation/validators/map_modify_event_validator.dart';
import 'package:sportm8s/shared/widgets/blocking_overlay.dart';
import 'package:sportm8s/shared/widgets/card_container.dart';
import 'package:sportm8s/features/events/presentation/create/widgets/map_create_event_date_picker.dart';
import 'package:sportm8s/features/events/presentation/edit/widgets/map_event_delete_button.dart';
import 'package:sportm8s/features/events/presentation/widgets/map_event_participant_widget.dart';
import 'package:sportm8s/features/events/presentation/edit/widgets/map_event_update_button.dart';
import 'package:sportm8s/features/events/presentation/widgets/map_event_panel_container.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:sportm8s/features/events/domain/event_enums.dart';
import 'package:sportm8s/features/events/domain/map_event_data.dart';
import 'package:sportm8s/features/events/data/events_api.dart';

import 'package:sportm8s/features/events/presentation/widgets/map_event_text_field_widget.dart';

class MapEditEvent extends ConsumerStatefulWidget{
  final MapEventData mapEventData;
  final Future<void> Function(MapEventData mapEventData) onEditEvent;
  final void Function(BuildContext) onDeletedEvent;

  const MapEditEvent({super.key, required this.mapEventData , required this.onEditEvent , required this.onDeletedEvent});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _MapEditEvent();
}

class _MapEditEvent extends ConsumerState<MapEditEvent>{

  // Owned by the State (B9), see MapCreateEventPanel.
  final MapModifyEventController _controller = MapModifyEventController();
  final MapModifyEventValidator _validator = MapModifyEventValidator(LoggerService());

  bool isUpdatingData = false;
  late Future<List<UserDisplayNameIDDTO>> _participantsFuture;

  @override
  void initState() {
    super.initState();
    _controller.initWithMapEventData(widget.mapEventData);
    _controller.addListener(onControllerChanged);
    _participantsFuture = _getEventParticipantsDisplayNames();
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
    final currentParticipants = widget.mapEventData.capacity.currentParticipants;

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
      CardContainer(
        title: l10n?.event_Title_EventType ?? "Event Type",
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
          // Can't go below the people who already joined.
          minValue: currentParticipants < 1 ? 1 : currentParticipants,
          textInputFormatters: [GreaterThanFormatter(currentParticipants - 1)],
          onSubmitted: (value) => _validator.validateMaxParticipantsValue(value, _controller, widget.mapEventData),
        ),
      ),
      MapCreateEventDatePicker(_controller.onEventDateTimeSelected, _controller.eventDate, _controller.onEventTimeOfDatSelected , _controller.eventTime),
      EventParticipantsSection(
        event: widget.mapEventData,
        participantsFuture: _participantsFuture,
        creatorView: true,
        onRemoveParticipant: deleteParticipant,
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MapEventUpdateButton(onMapEventUpdateButtonClicked),
            const SizedBox(height: 12),
            MapEventDeleteButton(deleteEvent),
          ],
        ),
      ),
    ];

    return MapEventPanelContainer(
        child: Stack(
          children: [
            Positioned.fill(
              child: ListView(
                padding: const EdgeInsets.only(top: 6, bottom: 32),
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                children: [
                  for (int i = 0; i < sections.length; i++)
                    FadeSlideIn.staggered(index: i, child: sections[i]),
                ],
              ),
            ),
            Positioned.fill(
              child: BlockingOverlay(
                visible: isUpdatingData,
                message: l10n?.event_Updating ?? "Updating event…",
              ),
            ),
          ],
        )
    );
  }

  /// Shows the blocking overlay while [request] runs, and always hides it
  /// again (also when [request] throws).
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
    final sportServerService = ref.read(eventsApiProvider);
    final result = await _whileUpdating(() => sportServerService.deleteSportEvent(widget.mapEventData));
    if(!mounted) return;
    if (showApiError(context, result, failedAction: AppLocalizations.of(context)?.apiAction_DeleteEvent)) return;
    widget.onDeletedEvent(context);
  }

  void deleteParticipant(MapEventParticipantWidget mapEventParticipantWidget) async {
    final sportServerService = ref.read(eventsApiProvider);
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
          eventName: _controller.eventNameValue,
          eventDescription: _controller.eventDescriptionValue,
          sportEventType: _controller.sportEventTypeValue,
          position: widget.mapEventData.position,
          eventPlaceName: widget.mapEventData.eventPlaceName,
          capacity: Capacity(maxParticipants: _controller.maxParticipantsValue, currentParticipants: widget.mapEventData.capacity.currentParticipants),
          eventID: widget.mapEventData.eventID,
          creatorID: widget.mapEventData.creatorID,
          participantsIDs: widget.mapEventData.participantsIDs,
          eventStartDate: _controller.eventDate!,
          eventDuration: _controller.eventTime!
      );
      return widget.onEditEvent(mapEventData);
    });
  }

  Future<List<UserDisplayNameIDDTO>> _getEventParticipantsDisplayNames() async {
    final sportServerService = ref.read(eventsApiProvider);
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
