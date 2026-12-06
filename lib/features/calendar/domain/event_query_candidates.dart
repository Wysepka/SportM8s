import 'package:latlong2/latlong.dart';
import 'package:sportm8s/features/calendar/domain/calendar_enums.dart';
import 'package:sportm8s/features/events/domain/event_enums.dart';
import 'package:sportm8s/core/location/location_utility.dart';
import 'package:sportm8s/core/time/time_utility.dart';
import 'package:sportm8s/features/calendar/bloc/calendar_query_container_state.dart';
import 'package:sportm8s/features/events/domain/map_event_data.dart';

/// Applies the calendar filters (sport type, distance, date range) to event lists.
abstract final class CalendarEventQuery{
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
