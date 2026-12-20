import 'package:flutter/material.dart';
import 'package:sportm8s/core/time/time_utility.dart';
import 'package:sportm8s/gen/assets.gen.dart';
import 'package:sportm8s/features/events/domain/map_event_data.dart';
import 'package:sportm8s/features/map/domain/map_sport_event_marker.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:sportm8s/features/events/domain/event_enums.dart';

class EventUtility{
  static Image getEventIconBasedOnEventParam(EventParamType eventParamType , double width, double height){
    switch(eventParamType){
      case EventParamType.EventDate:
        return Image.asset(Assets.icons.events.iconsCalendar.path ,width: width, height: height);
      case EventParamType.EventName:
        // TODO: Handle this case.
        return Image.asset(Assets.icons.events.iconsEventName.path, width: width , height: height);
      case EventParamType.EventDescription:
        // TODO: Handle this case.
        return Image.asset(Assets.icons.events.iconsEventDescription.path, width: width , height: height);
      case EventParamType.EventParticipants:
        // TODO: Handle this case.
        return Image.asset(Assets.icons.events.iconsSportPeople.path, width: width , height: height);
      case EventParamType.EventTime:
        return Image.asset(Assets.icons.events.iconsEventClock.path , width: width , height: height);
    }
  }

  static String getLocalisedEventParamTypeName(EventParamType eventParamType){
    switch(eventParamType){
      case EventParamType.EventDate:
        return "Event Date";
      case EventParamType.EventName:
        // TODO: Handle this case.
        return "Event Name";
      case EventParamType.EventDescription:
        // TODO: Handle this case.
        return "Event Description";
      case EventParamType.EventParticipants:
        // TODO: Handle this case.
        return "Event Participants";
      case EventParamType.EventTime:
        // TODO: Handle this case.
        return "Event Time";
    }
  }

  static String getLocalisedEventRequestTypeName(EventServiceRequestType requestType){
    switch(requestType){
      case EventServiceRequestType.Idle:
        return "Idle nothing to do here";
      case EventServiceRequestType.CreatingEvent:
        return "Create Event Request is being send to server";
      case EventServiceRequestType.JoiningEvent:
        return "Join Event Request is being send to server";
      case EventServiceRequestType.ModifyingEvent:
        return "Modifying Event Request is being send to server";
      case EventServiceRequestType.LoadingEventScreen:
        return "Loading Event Screen";
    }
  }

  static Map<String,dynamic> toJson(Map<String,Participant> participants){
    return participants.map((key, value) => MapEntry(key, value.toJson()));
  }

  static List<EventDateTimeContainer> sortMapEventDatasByDay(
      List<MapSportEventData> mapEventDatas,
      ) {
    final now = DateTime.now();

    final sortedList = List<MapSportEventData>.from(mapEventDatas);

    sortedList.sort((a, b) {
      final DateTime aDate = a.eventData.eventStartDate;
      final DateTime bDate = b.eventData.eventStartDate;

      final bool aIsPast = aDate.isBefore(now);
      final bool bIsPast = bDate.isBefore(now);

      // Upcoming first, past after
      if (aIsPast != bIsPast) {
        return aIsPast ? 1 : -1;
      }

      // Upcoming -> nearest first
      if (!aIsPast) {
        return aDate.compareTo(bDate);
      }

      // Past -> most recent past first
      return bDate.compareTo(aDate);
    });

    final List<EventDateTimeContainer> result = [];

    for (final mapSportEventData in sortedList) {
      final DateTime eventDateTime = mapSportEventData.eventData.eventStartDate;

      final DateTime eventDay = DateTime(
        eventDateTime.year,
        eventDateTime.month,
        eventDateTime.day,
      );

      final EventDataTimeType eventDataTimeType =
      eventDateTime.isBefore(now)
          ? EventDataTimeType.Past
          : EventDataTimeType.Upcoming;

      final int existingIndex = result.indexWhere((container) =>
      container.eventDataTimeType == eventDataTimeType &&
          container.eventDateTime.year == eventDay.year &&
          container.eventDateTime.month == eventDay.month &&
          container.eventDateTime.day == eventDay.day);

      if (existingIndex != -1) {
        result[existingIndex].mapEventDatas.add(mapSportEventData.eventData);
      } else {
        result.add(
          EventDateTimeContainer(
            eventDataTimeType,
            eventDay,
            [mapSportEventData.eventData],
          ),
        );
      }
    }

    return result;
  }

  static List<EventDateTimeContainer> getEventDateTimeContainerWithUserID(List<EventDateTimeContainer> container, String userID , EventDataTimeType dateTimeType){
    List<EventDateTimeContainer> eventDateContainerWithUserID = [];
    for(int i = 0; i< container.length; i++){
      if(container[i].mapEventDatas.isEmpty){
        continue;
      }

      if(container[i].eventDataTimeType != dateTimeType){
        continue;
      }

      for(int j = 0; j < container[i].mapEventDatas.length; j++){
        if(container[i].mapEventDatas[j].participantsIDs.containsKey(userID)){
          eventDateContainerWithUserID.add(container[i]);
          break;
        }
      }
    }

    return eventDateContainerWithUserID;
  }

  static bool isEventPastDate(MapEventData mapEventData){
    return DateTime.now().isAfter(eventStart(mapEventData));
  }

  /// The event's start day and start time combined.
  static DateTime eventStart(MapEventData mapEventData) =>
      TimeUtility.combineDateAndTime(mapEventData.eventStartDate, mapEventData.eventDuration);

  static EventTimeDisplayType eventTimeDisplayType(MapEventData mapEventData , bool isEventCreator){
    if(isEventPastDate(mapEventData)){
      return EventTimeDisplayType.Past;
    }
    else{
      if(isEventCreator){
        return EventTimeDisplayType.Modify;
      }
      else{
        return EventTimeDisplayType.Join;
      }
    }
  }

  static getEventTimeDisplayTitleLocValue(EventTimeDisplayType eventTimeDisplayTime , AppLocalizations? l10n){
    switch(eventTimeDisplayTime){

      case EventTimeDisplayType.Invalid:
        return "Invalid Request";
      case EventTimeDisplayType.Modify:
        return l10n?.map_Event_EventScreenTitle_ModifyEvent;
      case EventTimeDisplayType.Join:
        return l10n?.map_Event_EventScreenTitle_JoinEvent;
      case EventTimeDisplayType.Past:
        return l10n?.map_Event_EventScreenTitle_PastDate;
    }
  }
}