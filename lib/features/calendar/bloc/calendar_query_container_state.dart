import 'package:sportm8s/features/calendar/presentation/widgets/calendar_week_bar.dart';

import 'package:sportm8s/core/enums/enums_container.dart';

class CalendarQueryContainerState{
  final SportEventType queriedSportEventType;
  final EventDistanceQueryType queriedEventDistanceType;
  final CalendarBarDateContainer barDateContainer;

  const CalendarQueryContainerState(this.queriedSportEventType , this.queriedEventDistanceType , this.barDateContainer);
}