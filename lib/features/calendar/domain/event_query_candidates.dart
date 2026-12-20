import 'package:latlong2/latlong.dart';
import 'package:sportm8s/core/location/location_utility.dart';
import 'package:sportm8s/core/time/time_utility.dart';
import 'package:sportm8s/features/calendar/bloc/calendar_query_container_state.dart';
import 'package:sportm8s/features/events/domain/event_enums.dart';
import 'package:sportm8s/features/events/domain/map_event_data.dart';

/// Applies the calendar filters (sport type, distance, day) to an event.
abstract final class CalendarEventQuery{
  /// [currentPosition] may be `null` while it is still loading; then only
  /// queries without a distance limit can match.
  static bool matches(MapEventData event, CalendarQueryContainerState query, LatLng? currentPosition) {
    return _matchesSport(event, query) &&
        _matchesDay(event, query) &&
        _matchesDistance(event, query, currentPosition);
  }

  static bool _matchesSport(MapEventData event, CalendarQueryContainerState query) =>
      query.queriedSportEventType == SportEventType.Invalid ||
      query.queriedSportEventType == event.sportEventType;

  static bool _matchesDay(MapEventData event, CalendarQueryContainerState query) {
    final selectedDay = query.selectedDay;
    return selectedDay == null || TimeUtility.isSameDate(selectedDay, event.eventStartDate);
  }

  static bool _matchesDistance(MapEventData event, CalendarQueryContainerState query, LatLng? currentPosition) {
    final maxKm = query.queriedEventDistanceType.maxKm;
    if (maxKm == null) return true;
    if (currentPosition == null) return false;
    return LocationUtility.getDistanceKm(currentPosition, event.position) < maxKm;
  }
}
