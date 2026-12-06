import 'package:flutter/material.dart';
import 'package:sportm8s/features/events/domain/event_enums.dart';
import 'package:sportm8s/features/events/domain/map_event_data.dart';

class MapModifyEventController extends ChangeNotifier{
  TextEditingController eventNameController = TextEditingController();
  TextEditingController eventDescriptionController = TextEditingController();
  TextEditingController eventMaxParticipantsController = TextEditingController();

  bool eventNameSelected = false;
  String eventNameValue = "EventName";
  bool eventDescriptionSelected = false;
  String eventDescriptionValue = "EventDescription";
  String maxParticipantsStringValue = "MaxParticipants";
  bool maxParticipantsSelected = false;
  int maxParticipantsValue = 0;
  bool sportEventTypeSelected = false;
  SportEventType sportEventTypeValue = SportEventType.Invalid;
  bool eventDataSelected = false;
  DateTime? eventDate;
  bool eventTimeSelected = false;
  TimeOfDay? eventTime;

  FocusNode nameFieldFocusNode = FocusNode(
      debugLabel:  "NameFieldFocusNode"
  );

  FocusNode descriptionFieldFocusNode = FocusNode(
      debugLabel: "DescriptionFieldFocusNode"
  );

  FocusNode maxParticipantsFocusNode = FocusNode(
      debugLabel: "MaxParticipantsFocusNode"
  );

  FocusNode sportTypeFocusNode = FocusNode(
      debugLabel: "SportTypeFocusNode"
  );

  int focusStack = 0;

  void initWithMapEventData(MapEventData mapEventData){
    eventNameController.text = mapEventData.eventName;
    eventDescriptionController.text = mapEventData.eventDescription;
    eventMaxParticipantsController.text = mapEventData.capacity.maxParticipants.toString();

    eventNameSelected = mapEventData.eventName.isNotEmpty;
    eventNameValue = mapEventData.eventName;

    eventDescriptionSelected = mapEventData.eventDescription.isNotEmpty;
    eventDescriptionValue = mapEventData.eventDescription;

    maxParticipantsSelected = mapEventData.capacity.currentParticipants > 0;
    maxParticipantsValue = mapEventData.capacity.maxParticipants;

    sportEventTypeSelected = mapEventData.sportEventType != SportEventType.Invalid;
    sportEventTypeValue = mapEventData.sportEventType;

    eventDataSelected = true;
    eventDate = mapEventData.eventStartDate;

    eventTimeSelected = true;
    eventTime = mapEventData.eventDuration;

    init();
  }


  void init() {
    eventNameController.addListener(_onEventNameChanged);
    eventDescriptionController.addListener(_onEventDescriptionChanged);
    eventMaxParticipantsController.addListener(_onEventMaxParticipantsChanged);

    nameFieldFocusNode.addListener(() => _onFocusComponentChanged(nameFieldFocusNode));
    descriptionFieldFocusNode.addListener(() => _onFocusComponentChanged(descriptionFieldFocusNode));
    maxParticipantsFocusNode.addListener(() => _onFocusComponentChanged(maxParticipantsFocusNode));
    sportTypeFocusNode.addListener(() => _onFocusComponentChanged(sportTypeFocusNode));
  }

  @override
  void dispose() {
    eventNameController.removeListener(_onEventNameChanged);
    eventDescriptionController.removeListener(_onEventDescriptionChanged);
    eventMaxParticipantsController.removeListener(_onEventMaxParticipantsChanged);

    eventNameController.dispose();
    eventDescriptionController.dispose();
    eventMaxParticipantsController.dispose();

    nameFieldFocusNode.dispose();
    descriptionFieldFocusNode.dispose();
    maxParticipantsFocusNode.dispose();
    sportTypeFocusNode.dispose();

    super.dispose();
  }

  String getSelectedSportEventType(){
    return sportEventTypeValue.name.split('.').last;
  }

  void _onFocusComponentChanged(FocusNode focusNode){
    if(focusNode.hasFocus){
      focusStack++;
    }
    else{
      focusStack--;
    }
  }

  void onDropdownSportEventTypeChanged(String? value){
    if(value != null) {
      sportEventTypeValue = SportEventType.values.firstWhere(
              (e) => e.name.toLowerCase() == value.toLowerCase(),
          orElse: () => SportEventType.Invalid);
      if(sportEventTypeValue != SportEventType.Invalid){
        sportEventTypeSelected = true;
      }
      notifyListeners();
    }
  }

  void _onEventNameChanged(){
    eventNameValue = eventNameController.text;
    if(eventNameValue.isNotEmpty){
      eventNameSelected = true;
    }
    notifyListeners();
  }

  void _onEventDescriptionChanged(){
    eventDescriptionValue = eventDescriptionController.text;
    if(eventDescriptionValue.isNotEmpty){
      eventDescriptionSelected = true;
    }
    notifyListeners();
  }
  void _onEventMaxParticipantsChanged(){
    maxParticipantsStringValue = eventMaxParticipantsController.text;
    int? possibleValue = int.tryParse(maxParticipantsStringValue);
    if(possibleValue != null){
        maxParticipantsValue = possibleValue;
        if(maxParticipantsValue > 0){
          maxParticipantsSelected = true;
        }
    }
    notifyListeners();
  }

  void onEventDateTimeSelected(DateTime dateTime){
    eventDataSelected = true;
    eventDate = dateTime;
    notifyListeners();
  }

  void onEventTimeOfDatSelected(TimeOfDay timeOfDay){
    eventTimeSelected = true;
    eventTime = timeOfDay;
    notifyListeners();
  }
}