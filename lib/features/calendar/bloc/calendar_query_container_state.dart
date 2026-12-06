import 'package:sportm8s/features/calendar/domain/calendar_bar_date_container.dart';

import 'package:sportm8s/features/calendar/domain/calendar_enums.dart';
import 'package:sportm8s/features/events/domain/event_enums.dart';

class CalendarQueryContainerState{
  final SportEventType queriedSportEventType;
  final EventDistanceQueryType queriedEventDistanceType;
  final CalendarBarDateContainer barDateContainer;

  const CalendarQueryContainerState(this.queriedSportEventType , this.queriedEventDistanceType , this.barDateContainer);
}