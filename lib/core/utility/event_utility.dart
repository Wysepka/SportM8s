import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:sportm8s/bloc/calendar_sorter/calendar_query_container_state.dart';
import 'package:sportm8s/core/logger/logger_service.dart';
import 'package:sportm8s/core/utility/location_utility.dart';
import 'package:sportm8s/core/utility/time_utility.dart';
import 'package:sportm8s/gen/assets.gen.dart';
import 'package:sportm8s/map/models/map_event_data.dart';
import 'package:sportm8s/map/models/map_sport_event_marker.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import '../enums/enums_container.dart';

class EventUtility{
  static Image GetEventIconBasedOnEventParam(EventParamType eventParamType , double width, double height){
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

  static List<EventDateTimeContainer> getEventDateTimeContainerQueried(List<EventDateTimeContainer> container , CalendarQueryContainerState queryContainer, LatLng currentPosition){
    List<EventDateTimeContainer> containerQueried = [];
    for(int i = 0; i< container.length; i++){
      if(container[i].mapEventDatas.isEmpty){
        continue;
      }

      List<MapEventData> mapEventDatas = [];

      for(int j = 0; j < container[i].mapEventDatas.length; j++){
        MapEventData mapEventData = container[i].mapEventDatas[j];
        bool sportEventTypeApproved = SportEventTypeQueryCandidate(queryContainer.queriedSportEventType).isCandidateOk(mapEventData, currentPosition , queryContainer);
        bool eventDistanceApproved = EventDistanceTypeQueryCandidate(queryContainer.queriedEventDistanceType).isCandidateOk(mapEventData, currentPosition , queryContainer);
        bool eventDateApproved = EventDateRangeQueryCandidate().isCandidateOk(mapEventData, currentPosition, queryContainer);

        if(sportEventTypeApproved && eventDistanceApproved && eventDateApproved){
          mapEventDatas.add(mapEventData);
        }
      }

      if(mapEventDatas.isNotEmpty) {
        containerQueried.add(EventDateTimeContainer(container[i].eventDataTimeType, container[i].eventDateTime, mapEventDatas));
      }
    }

    return containerQueried;
  }

  static bool isEventPastDate(MapEventData mapEventData){
    DateTime combinedDateTime = TimeUtility.combineDateAndTime(mapEventData.eventStartDate, mapEventData.eventDuration);
    return  DateTime.now().compareTo(combinedDateTime) > 0;
  }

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

abstract class MapEventDataQueryCandidate{

  bool isCandidateOk(MapEventData mapEventData , LatLng currentPosition , CalendarQueryContainerState queryState);
}

class SportEventTypeQueryCandidate extends MapEventDataQueryCandidate{
  final SportEventType sportEventType;

  SportEventTypeQueryCandidate(this.sportEventType);

  @override
  bool isCandidateOk(MapEventData mapEventData , LatLng currentPosition, CalendarQueryContainerState queryState) {
    return sportEventType == SportEventType.Invalid ||
           sportEventType == mapEventData.sportEventType;
  }
}

class EventDistanceTypeQueryCandidate extends MapEventDataQueryCandidate{
  final EventDistanceQueryType eventDistanceSortType;

  EventDistanceTypeQueryCandidate(this.eventDistanceSortType);

  @override
  bool isCandidateOk(MapEventData mapEventData , LatLng currentPosition, CalendarQueryContainerState queryState) {
    double distanceToEvent = LocationUtility.getDistanceKm(currentPosition, mapEventData.position);
    double queryDistance = 10000000;
    switch(eventDistanceSortType){

      case EventDistanceQueryType.All:
        queryDistance = 10000000;
      case EventDistanceQueryType.km10:
        queryDistance = 10;
      case EventDistanceQueryType.km25:
        queryDistance = 25;
      case EventDistanceQueryType.km100:
        queryDistance = 100;
    }

    return distanceToEvent < queryDistance;
  }
}

class EventDateRangeQueryCandidate extends MapEventDataQueryCandidate{
  @override
  bool isCandidateOk(MapEventData mapEventData, LatLng currentPosition, CalendarQueryContainerState queryState) {
    if(queryState.barDateContainer.weekButtonType == CalendarWeekButtonType.All){
      return true;
    }
    else{
      return TimeUtility.isDateInRangeByDay(range: queryState.barDateContainer.calendarDateRange.monSunRange, date: mapEventData.eventStartDate);
    }
  }
  
}