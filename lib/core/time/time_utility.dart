import 'package:flutter/material.dart';
import 'package:sportm8s/core/time/calendar_week_day.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

class TimeUtility{
  static String weekDayShortcut(CalendarWeekDay weekDay , BuildContext context){
    final l10n = AppLocalizations.of(context);
    switch(weekDay){
      case CalendarWeekDay.Invalid:
        return "Inv";
      case CalendarWeekDay.Monday:
        return l10n?.calendar_WeekDayMondayShortcut ?? "Mon";
      case CalendarWeekDay.Tuesday:
        return l10n?.calendar_WeekDayTuesdayShortcut ?? "Tue";
      case CalendarWeekDay.Wednesday:
        return l10n?.calendar_WeekDayWednesdayShortcut ?? "Wed";
      case CalendarWeekDay.Thursday:
        return l10n?.calendar_WeekDayThursdayShortcut ?? "Thu";
      case CalendarWeekDay.Friday:
        return l10n?.calendar_WeekDayFridayShortcut ?? "Fri";
      case CalendarWeekDay.Saturday:
        return l10n?.calendar_WeekDaySaturdayShortcut ?? "Sat";
      case CalendarWeekDay.Sunday:
        return l10n?.calendar_WeekDaySundayShortcut ?? "Sun";
    }
  }

  static bool isSameDate(DateTime a, DateTime b) {
    return a.year == b.year &&
        a.month == b.month &&
        a.day == b.day;
  }

  static List<DateTime> getDaysInRange(DateTimeRange range) {
    final List<DateTime> days = [];

    DateTime current = DateTime(
      range.start.year,
      range.start.month,
      range.start.day,
    );

    final DateTime end = DateTime(
      range.end.year,
      range.end.month,
      range.end.day,
    );

    while (!current.isAfter(end)) {
      days.add(current);
      current = current.add(const Duration(days: 1));
    }

    return days;
  }

  static DateTimeRange getWeekRange(DateTime someDay) {
    final DateTime normalizedDay = DateTime(
      someDay.year,
      someDay.month,
      someDay.day,
    );

    final int daysFromMonday = normalizedDay.weekday - DateTime.monday;
    final DateTime startDate = normalizedDay.subtract(Duration(days: daysFromMonday));
    final DateTime endDate = startDate.add(const Duration(days: 6));

    return DateTimeRange(
      start: startDate,
      end: endDate,
    );
  }

  static CalendarWeekDay dateTimeToWeekDay(DateTime someDate) {
    switch (someDate.weekday) {
      case DateTime.monday:
        return CalendarWeekDay.Monday;
      case DateTime.tuesday:
        return CalendarWeekDay.Tuesday;
      case DateTime.wednesday:
        return CalendarWeekDay.Wednesday;
      case DateTime.thursday:
        return CalendarWeekDay.Thursday;
      case DateTime.friday:
        return CalendarWeekDay.Friday;
      case DateTime.saturday:
        return CalendarWeekDay.Saturday;
      case DateTime.sunday:
        return CalendarWeekDay.Sunday;
      default:
        return CalendarWeekDay.Invalid;
    }
  }

  static DateTime combineDateAndTime(DateTime date, TimeOfDay time) {
    return DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
  }
}