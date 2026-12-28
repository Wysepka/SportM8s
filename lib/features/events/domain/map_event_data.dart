import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:sportm8s/core/logging/logger_config.dart';
import 'package:sportm8s/core/logging/logger_service.dart';

import 'package:sportm8s/features/events/domain/event_enums.dart';

class MapEventData
{
  String eventName;
  String eventDescription;
  SportEventType sportEventType;
  final LatLng position;
  /// POI / street name picked by the creator. Empty when unknown (older events).
  String eventPlaceName;
  Capacity capacity;
  final String eventID;
  final String creatorID;
  final Map<String , Participant> participantsIDs;
  DateTime eventStartDate;
  TimeOfDay eventDuration;

  List<VoidCallback> onDataChangeSubscriber = [];

  MapEventData({
      required this.eventName,
      required this.eventDescription ,
      required this.sportEventType,
      required this.position ,
      required this.eventID,
      required this.creatorID,
      required this.participantsIDs,
      required this.eventStartDate,
      required this.eventDuration,
      required this.capacity,
      this.eventPlaceName = '',
  });

  MapEventData copyProvidePosition(MapEventData mapEventData, LatLng position){
    return MapEventData(
        eventName: mapEventData.eventName,
        eventDescription: mapEventData.eventDescription,
        sportEventType: mapEventData.sportEventType,
        position: position,
        eventID: mapEventData.eventID,
        creatorID: mapEventData.creatorID,
        participantsIDs: mapEventData.participantsIDs,
        eventStartDate: mapEventData.eventStartDate,
        eventDuration: mapEventData.eventDuration,
        capacity: mapEventData.capacity,
        eventPlaceName: mapEventData.eventPlaceName,
    );
  }

  /// Request body for the SportMap / User endpoints that take a whole event
  /// (join, leave, update, participants lookup). Wire format must not change.
  Map<String, dynamic> toJson() =>
      _toWireJson(includeEventID: true, currentParticipants: capacity.currentParticipants);

  /// Request body for `SportMap/addSportEvent`: no `eventID` (the server assigns
  /// it) and the creator counts as the first participant.
  Map<String, dynamic> toCreateJson() =>
      _toWireJson(includeEventID: false, currentParticipants: 1);

  Map<String, dynamic> _toWireJson({required bool includeEventID, required int currentParticipants}) => {
    'eventName': eventName,
    'eventDescription': eventDescription,
    if (eventPlaceName.isNotEmpty) 'eventPlaceName': eventPlaceName,
    'sportEventType': sportEventType.index,
    if (includeEventID) 'eventID': eventID,
    'eventPosition': {
      'latitude': position.latitude,
      'longitude': position.longitude,
    },
    'capacity': {
      'maxParticipants': capacity.maxParticipants,
      'currentParticipants': currentParticipants,
    },
    'eventDateTime': eventStartDate.toIso8601String(),
    'eventTime': '${eventDuration.hour.toString().padLeft(2, '0')}:'
        '${eventDuration.minute.toString().padLeft(2, '0')}:00',
  };

  void update(MapEventData otherMatching , LoggerService loggerService){
    if(otherMatching.eventID != eventID){
      loggerService.log.e("Wrong MapEventData, eventID is different , current $eventID , matching: ${otherMatching.eventID}");
    }
    if(eventName != otherMatching.eventName) {
      eventName = otherMatching.eventName;
      invokeOnDataChangedCallbacks();
    }
    if(eventDescription != otherMatching.eventDescription){
      eventDescription = otherMatching.eventDescription;
      invokeOnDataChangedCallbacks();
    }
    if(eventPlaceName != otherMatching.eventPlaceName){
      eventPlaceName = otherMatching.eventPlaceName;
      invokeOnDataChangedCallbacks();
    }
    if(sportEventType != otherMatching.sportEventType){
      sportEventType = otherMatching.sportEventType;
      invokeOnDataChangedCallbacks();
    }

    bool participantsChanged = syncParticipantsMap(participantsIDs, otherMatching.participantsIDs);
    if(participantsChanged){
      invokeOnDataChangedCallbacks();
    }

    if(eventStartDate != otherMatching.eventStartDate){
      eventStartDate = otherMatching.eventStartDate;
      invokeOnDataChangedCallbacks();
    }
    if(eventDuration != otherMatching.eventDuration){
      eventDuration = otherMatching.eventDuration;
      invokeOnDataChangedCallbacks();
    }
    if(capacity.currentParticipants != otherMatching.capacity.currentParticipants || capacity.maxParticipants != otherMatching.capacity.maxParticipants){
      capacity = otherMatching.capacity;
      invokeOnDataChangedCallbacks();
    }
  }

  void invokeOnDataChangedCallbacks(){
    for(int i=0; i<onDataChangeSubscriber.length; i++){
      onDataChangeSubscriber[i]();
    }
  }

  bool syncParticipantsMap(
      Map<String, Participant> target,
      Map<String, Participant> source,
      ) {
    bool hasChanged = false;

    // Remove entries that no longer exist in source
    final keysToRemove = target.keys
        .where((key) => !source.containsKey(key))
        .toList();

    for (final key in keysToRemove) {
      target.remove(key);
      hasChanged = true;
    }

    // Insert or update entries from source
    for (final entry in source.entries) {
      final key = entry.key;
      final sourceParticipant = entry.value;
      final targetParticipant = target[key];

      if (targetParticipant == null) {
        target[key] = sourceParticipant;
        hasChanged = true;
        continue;
      }

      final isDifferent =
          targetParticipant.participantID != sourceParticipant.participantID ||
              targetParticipant.isConfirmed != sourceParticipant.isConfirmed ||
              !targetParticipant.joinedAt.isAtSameMomentAs(sourceParticipant.joinedAt);

      if (isDifferent) {
        target[key] = sourceParticipant;
        hasChanged = true;
      }
    }

    return hasChanged;
  }

  void registerToDataChange(VoidCallback voidCallback){
    if(!onDataChangeSubscriber.contains(voidCallback)) {
      onDataChangeSubscriber.add(voidCallback);
    }
    else{
      LoggerService().log.e("Trying to register twice the same method for MapEventDataChange Data: $eventID , Callback:$voidCallback");
    }
  }

  void unregisterToDataChange(VoidCallback voidCallback){
    if(onDataChangeSubscriber.contains(voidCallback)){
      onDataChangeSubscriber.remove(voidCallback);
    }
    else{
      LoggerService().log.e("Trying to unregister twice the same method for MapEventDataChange Data: $eventID , Callback:$voidCallback");
    }
  }
}

class Capacity{
  final int maxParticipants;
  final int currentParticipants;

  Capacity({required this.maxParticipants , required this.currentParticipants});
  
  factory Capacity.fromJson(Map<String, dynamic>? json){
    json ??= const {};
    return Capacity(
      maxParticipants: (json['maxParticipants'] as num?)?.toInt() ?? 0,
      currentParticipants: (json['currentParticipants'] as num?)?.toInt() ?? 0,
    );
  }
}

class Participant{
  final String participantID;
  final bool isConfirmed;
  final DateTime joinedAt;

  Participant({required this.participantID , required this.isConfirmed , required this.joinedAt});

  factory Participant.fromJson(Map<String, dynamic>? json) {
    json ??= const {};
    return Participant(
      participantID: json['participantID'] as String? ?? '',
      isConfirmed: json['isConfirmed'] as bool? ?? false,
      joinedAt: DateTime.tryParse(json['joinedAt'] as String? ?? '')?.toLocal()
          ?? DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  Map<String,dynamic> toJson() =>
  {
    'participantID': participantID,
    'isConfirmed': isConfirmed,
    'joinedAt': joinedAt.toUtc().toIso8601String(),
  };
}

class EventDateTimeContainer{
  final EventDataTimeType eventDataTimeType;
  final DateTime eventDateTime;
  final List<MapEventData> mapEventDatas;

  EventDateTimeContainer(this.eventDataTimeType , this.eventDateTime , this.mapEventDatas);

  EventDateTimeContainer copyWith(EventDataTimeType? timeType , DateTime? eventTime , List<MapEventData>? otherDatas){
    return EventDateTimeContainer(timeType ?? eventDataTimeType , eventTime ?? eventDateTime, otherDatas ?? mapEventDatas);
  }
}