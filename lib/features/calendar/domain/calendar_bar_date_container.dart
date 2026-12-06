import 'package:sportm8s/features/calendar/domain/calendar_enums.dart';
import 'package:sportm8s/features/calendar/domain/calendar_date_range.dart';

/// The date selection made in the calendar week bar, sent to the calendar bloc.
class CalendarBarDateContainer{
  DateTime selectedDateTime = DateTime.now();
  CalendarDateRange calendarDateRange = CalendarDateRange.fromSelectedDate(DateTime.now());
  CalendarWeekButtonType weekButtonType = CalendarWeekButtonType.All;
}
