import 'package:sportm8s/features/calendar/presentation/widgets/calendar_week_bar.dart';
import 'package:sportm8s/core/enums/enums_container.dart';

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
class CalendarEventDateRangeChanged extends CalendarQueryContainerEvent{
  final CalendarBarDateContainer barDateContainer;

  CalendarEventDateRangeChanged(this.barDateContainer);
}