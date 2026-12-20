import 'package:sportm8s/features/calendar/domain/calendar_enums.dart';
import 'package:sportm8s/features/events/domain/event_enums.dart';

class CalendarQueryContainerState{
  /// [SportEventType.Invalid] means "all sports".
  final SportEventType queriedSportEventType;
  final EventDistanceQueryType queriedEventDistanceType;
  /// `null` means "all days".
  final DateTime? selectedDay;

  const CalendarQueryContainerState({
    this.queriedSportEventType = SportEventType.Invalid,
    this.queriedEventDistanceType = EventDistanceQueryType.All,
    this.selectedDay,
  });

  bool get hasActiveFilters =>
      queriedSportEventType != SportEventType.Invalid ||
      queriedEventDistanceType != EventDistanceQueryType.All ||
      selectedDay != null;
}
