import 'package:sportm8s/features/events/domain/event_utility.dart';
import 'package:sportm8s/features/events/domain/map_event_data.dart';

/// Events of one calendar day.
class CalendarDay {
  /// Midnight of the day.
  final DateTime day;
  final List<MapEventData> events;

  const CalendarDay(this.day, this.events);
}

/// The calendar's three lists. The split is per event, so two events on the
/// same day can end up in different sections.
class CalendarSections {
  /// Upcoming events the user joined or created, nearest first.
  final List<CalendarDay> participating;

  /// Other upcoming events, nearest first.
  final List<CalendarDay> upcoming;

  /// Past events the user took part in, most recent first.
  final List<CalendarDay> past;

  const CalendarSections({required this.participating, required this.upcoming, required this.past});

  /// [isMine] tells whether the user takes part in (or created) an event.
  /// Past events of other people are left out.
  factory CalendarSections.split(
    Iterable<MapEventData> events, {
    required bool Function(MapEventData event) isMine,
  }) {
    final participating = <MapEventData>[];
    final upcoming = <MapEventData>[];
    final past = <MapEventData>[];

    for (final event in events) {
      final mine = isMine(event);
      if (EventUtility.isEventPastDate(event)) {
        if (mine) past.add(event);
      } else {
        (mine ? participating : upcoming).add(event);
      }
    }

    return CalendarSections(
      participating: _groupByDay(participating),
      upcoming: _groupByDay(upcoming),
      past: _groupByDay(past, newestFirst: true),
    );
  }

  bool get isEmpty => participating.isEmpty && upcoming.isEmpty && past.isEmpty;

  /// Every day that has at least one event in any section.
  Set<DateTime> get days => {
        for (final section in [participating, upcoming, past])
          for (final calendarDay in section) calendarDay.day,
      };

  static List<CalendarDay> _groupByDay(List<MapEventData> events, {bool newestFirst = false}) {
    final sorted = [...events]..sort((a, b) {
        final order = EventUtility.eventStart(a).compareTo(EventUtility.eventStart(b));
        return newestFirst ? -order : order;
      });

    final byDay = <DateTime, List<MapEventData>>{};
    for (final event in sorted) {
      final date = event.eventStartDate;
      byDay.putIfAbsent(DateTime(date.year, date.month, date.day), () => []).add(event);
    }

    return [for (final entry in byDay.entries) CalendarDay(entry.key, entry.value)];
  }
}
