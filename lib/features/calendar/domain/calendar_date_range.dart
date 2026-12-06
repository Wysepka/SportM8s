import 'package:flutter/material.dart';
import 'package:sportm8s/core/time/time_utility.dart';

class CalendarDateRange{
  DateTime selectedDateTime;
  DateTimeRange monSunRange;
  List<int> dateDayRange;
  List<DateTime> weekDateTime;

  CalendarDateRange(this.selectedDateTime , this.monSunRange , this.dateDayRange , this.weekDateTime);
  factory CalendarDateRange.createDummy(){
    return CalendarDateRange(DateTime.now(),DateTimeRange(start: DateTime.now(), end: DateTime.now()) ,[] ,[]);
  }

  /// The Monday–Sunday week that contains [selectedDate].
  factory CalendarDateRange.fromSelectedDate(DateTime selectedDate){
    DateTimeRange monSunRange = TimeUtility.getWeekRange(selectedDate);
    List<int> dateDayRange = TimeUtility.getDateTimeDays(monSunRange.start , monSunRange.end);
    List<DateTime> weekDateTimeRange = TimeUtility.getDaysInRange(monSunRange);

    return CalendarDateRange(selectedDate , monSunRange , dateDayRange , weekDateTimeRange);
  }
}
