import 'package:sportm8s/features/calendar/domain/calendar_enums.dart';
import 'package:sportm8s/features/events/domain/event_enums.dart';

abstract class CalendarQueryContainerEvent{}

class CalendarSportEventChangedEvent extends CalendarQueryContainerEvent
{
  final SportEventType sportEventType;

  CalendarSportEventChangedEvent(this.sportEventType);
}
class CalendarEventDistanceChangedEvent extends CalendarQueryContainerEvent{
  final EventDistanceQueryType eventDistanceQueryType;

  CalendarEventDistanceChangedEvent(this.eventDistanceQueryType);
}
class CalendarEventDayChangedEvent extends CalendarQueryContainerEvent{
  /// `null` selects all days.
  final DateTime? selectedDay;

  CalendarEventDayChangedEvent(this.selectedDay);
}
/// Back to all sports, any distance, all days.
class CalendarFiltersClearedEvent extends CalendarQueryContainerEvent{}
