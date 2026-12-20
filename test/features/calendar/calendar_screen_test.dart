import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:sportm8s/core/location/location_providers.dart';
import 'package:sportm8s/core/logging/logger_config.dart';
import 'package:sportm8s/core/logging/logger_service.dart';
import 'package:sportm8s/features/calendar/bloc/calendar_query_container_state.dart';
import 'package:sportm8s/features/calendar/domain/calendar_enums.dart';
import 'package:sportm8s/features/calendar/domain/calendar_sections.dart';
import 'package:sportm8s/features/calendar/domain/event_query_candidates.dart';
import 'package:sportm8s/features/calendar/presentation/calendar_screen.dart';
import 'package:sportm8s/features/calendar/presentation/widgets/calendar_day_tile.dart';
import 'package:sportm8s/features/events/data/events_api.dart';
import 'package:sportm8s/features/events/domain/event_enums.dart';
import 'package:sportm8s/features/events/domain/map_event_data.dart';
import 'package:sportm8s/features/map/domain/map_sport_event_marker.dart';
import 'package:sportm8s/features/map/engine/sport_event_calculator.dart';
import 'package:sportm8s/features/map/engine/sport_event_controller.dart';
import 'package:sportm8s/features/map/engine/sport_event_engine.dart';
import 'package:sportm8s/features/map/engine/sport_event_repository.dart';
import 'package:sportm8s/features/user/application/current_user_provider.dart';
import 'package:sportm8s/features/user/application/user_avatar_provider.dart';
import 'package:sportm8s/shared/theme/sportm8s_theme.dart';

const _warsaw = LatLng(52.2297, 21.0122);
const _krakow = LatLng(50.0647, 19.9450);
const _me = 'me';

class _FakeEventsApi extends Fake implements EventsApi {}

DateTime _day(int offset) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day + offset);
}

MapEventData _event(
  String id, {
  required int day,
  int hour = 12,
  List<String> participants = const ['other'],
  SportEventType sport = SportEventType.Soccer,
  LatLng position = _warsaw,
}) =>
    MapEventData(
      eventName: 'Event $id with quite a long name that needs to wrap somewhere',
      eventDescription: '',
      sportEventType: sport,
      position: position,
      eventID: id,
      creatorID: 'other',
      participantsIDs: {
        for (final user in participants)
          user: Participant(participantID: user, isConfirmed: true, joinedAt: DateTime(2026)),
      },
      eventStartDate: _day(day),
      eventDuration: TimeOfDay(hour: hour, minute: 0),
      capacity: Capacity(maxParticipants: 10, currentParticipants: participants.length),
    );

bool _isMine(MapEventData event) => event.participantsIDs.containsKey(_me);

List<String> _ids(List<CalendarDay> days) => [
      for (final day in days)
        for (final event in day.events) event.eventID,
    ];

void main() {
  setUpAll(LoggerConfig.initialize);

  group('CalendarSections', () {
    test('splits events of the same day one by one', () {
      final sections = CalendarSections.split([
        _event('joined', day: 1, participants: [_me]),
        _event('foreign', day: 1),
      ], isMine: _isMine);

      expect(_ids(sections.participating), ['joined']);
      expect(_ids(sections.upcoming), ['foreign']);
    });

    test('sorts upcoming nearest first, past newest first, hides foreign past events', () {
      final sections = CalendarSections.split([
        _event('later', day: 3),
        _event('evening', day: 1, hour: 18),
        _event('morning', day: 1, hour: 8),
        _event('old', day: -5, participants: [_me]),
        _event('recent', day: -1, participants: [_me]),
        _event('foreignPast', day: -1),
      ], isMine: _isMine);

      expect(_ids(sections.upcoming), ['morning', 'evening', 'later']);
      expect(sections.upcoming, hasLength(2));
      expect(_ids(sections.past), ['recent', 'old']);
      expect(sections.days, {_day(1), _day(3), _day(-1), _day(-5)});
    });
  });

  group('CalendarEventQuery', () {
    test('day filter matches that day only', () {
      final query = CalendarQueryContainerState(selectedDay: _day(1));
      expect(CalendarEventQuery.matches(_event('a', day: 1), query, null), isTrue);
      expect(CalendarEventQuery.matches(_event('b', day: 2), query, null), isFalse);
    });

    test('distance and sport filters', () {
      const near = CalendarQueryContainerState(queriedEventDistanceType: EventDistanceQueryType.km25);
      expect(CalendarEventQuery.matches(_event('a', day: 1), near, _warsaw), isTrue);
      expect(CalendarEventQuery.matches(_event('b', day: 1, position: _krakow), near, _warsaw), isFalse);

      const tennis = CalendarQueryContainerState(queriedSportEventType: SportEventType.Tennis);
      expect(CalendarEventQuery.matches(_event('c', day: 1), tennis, _warsaw), isFalse);
    });
  });

  group('CalendarScreen', () {
    late MainSportEventRepository repository;
    late SportEventEngine engine;

    void setEvents(List<MapEventData> events) {
      repository.updateSportEvents([
        for (final event in events)
          MapSportEventData(Marker(point: event.position, child: const SizedBox()), event),
      ]);
      engine.eventController.onSportEventChanged();
    }

    setUp(() {
      repository = MainSportEventRepository(LoggerService());
      engine = SportEventEngine(SportEventController(), _FakeEventsApi(), repository, SportEventCalculator());
    });

    Future<void> pumpCalendar(WidgetTester tester, Locale locale) async {
      // A narrow phone.
      tester.view.physicalSize = const Size(360, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(ProviderScope(
        overrides: [
          currentUserProvider.overrideWith((ref) async => const CurrentUser(id: _me)),
          currentPositionProvider.overrideWith((ref) async => _warsaw),
          placeNameProvider.overrideWith((ref, position) async => 'Nowoursynowska i okolice'),
          userAvatarUrlProvider.overrideWith((ref, userID) async => ''),
        ],
        child: MaterialApp(
          theme: SportM8sTheme.dark(),
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: CalendarScreen(engine),
        ),
      ));
      await tester.pumpAndSettle();
    }

    for (final locale in const [Locale('en'), Locale('pl')]) {
      testWidgets('fits a 360 px wide phone (${locale.languageCode})', (tester) async {
        setEvents([
          _event('mine', day: 1, participants: [_me, 'a', 'b', 'c', 'd', 'e', 'f']),
          _event('upcoming', day: 1, sport: SportEventType.ClimbingLeading),
          _event('past', day: -1, participants: [_me]),
        ]);
        await pumpCalendar(tester, locale);

        // Any overflow would fail the test by itself.
        expect(find.textContaining('Event mine'), findsOneWidget);
        expect(find.textContaining('Event upcoming'), findsOneWidget);
        expect(find.textContaining('Event past'), findsOneWidget);
        expect(find.text('+3'), findsOneWidget);
      });
    }

    testWidgets('shows events the poll adds while it is open', (tester) async {
      await pumpCalendar(tester, const Locale('en'));
      expect(find.text('No events found'), findsOneWidget);

      setEvents([_event('new', day: 1)]);
      await tester.pumpAndSettle();
      expect(find.textContaining('Event new'), findsOneWidget);
    });

    testWidgets('tapping a day filters by it, clearing shows everything again', (tester) async {
      // No event today: a tap on today must hide the one in ten days.
      setEvents([_event('later', day: 10)]);
      await pumpCalendar(tester, const Locale('en'));
      expect(find.textContaining('Event later'), findsOneWidget);

      await tester.tap(find.descendant(
        of: find.byType(CalendarDayTile),
        matching: find.text('${DateTime.now().day}'),
      ));
      await tester.pumpAndSettle();
      expect(find.textContaining('Event later'), findsNothing);

      await tester.tap(find.text('Clear filters'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Event later'), findsOneWidget);
    });

    testWidgets('sport filter sheet and distance menu', (tester) async {
      setEvents([
        _event('soccer', day: 1),
        _event('tennis', day: 1, sport: SportEventType.Tennis, position: _krakow),
      ]);
      await pumpCalendar(tester, const Locale('en'));

      await tester.tap(find.text('All sports'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tennis').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('Event soccer'), findsNothing);
      expect(find.textContaining('Event tennis'), findsOneWidget);

      await tester.tap(find.text('Any distance'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Up to 25 km').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('Event tennis'), findsNothing);
    });
  });
}
