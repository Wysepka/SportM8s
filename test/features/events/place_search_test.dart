import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:sportm8s/core/location/location_providers.dart';
import 'package:sportm8s/core/location/place_search_api.dart';
import 'package:sportm8s/core/logging/logger_config.dart';
import 'package:sportm8s/core/network/api_client.dart';
import 'package:sportm8s/core/network/api_envelope.dart';
import 'package:sportm8s/core/network/api_result.dart';
import 'package:sportm8s/features/events/domain/event_enums.dart';
import 'package:sportm8s/features/events/domain/map_event_data.dart';
import 'package:sportm8s/features/events/presentation/create/widgets/place_search_field.dart';
import 'package:sportm8s/features/events/presentation/widgets/event_place_section.dart';
import 'package:sportm8s/features/map/presentation/map_view_initializer.dart';
import 'package:sportm8s/shared/theme/sportm8s_theme.dart';

const _warsaw = LatLng(52.2297, 21.0122);
const _park = PlaceSuggestion(
  name: 'Łazienki Królewskie',
  details: 'Śródmieście, Warszawa',
  position: LatLng(52.2126, 21.0339),
  zoom: 16,
);

Map<String, dynamic> _feature(
  Map<String, dynamic> properties, {
  double lat = 52.2126,
  double lon = 21.0339,
}) =>
    {
      'type': 'Feature',
      'properties': {'countrycode': 'PL', 'city': 'Warszawa', ...properties},
      'geometry': {
        'type': 'Point',
        'coordinates': [lon, lat],
      },
    };

/// Answers every request with [result] and remembers the last one.
class _FakeApiClient extends Fake implements ApiClient {
  final ApiResult<ApiPayload> result;
  String? endpoint;
  Map<String, String>? query;

  _FakeApiClient(this.result);

  @override
  Future<ApiResult<ApiPayload>> request(HttpMethod method, String endpoint,
      {Map<String, dynamic>? body, Map<String, String>? query}) async {
    this.endpoint = endpoint;
    this.query = query;
    return result;
  }
}

/// The server's envelope around Photon's answer, read like the real client does.
_FakeApiClient _client(List<dynamic> features) => _FakeApiClient(ApiEnvelope.parse(200, {
      'okResult': {
        'statusCode': 200,
        'data': {'type': 'FeatureCollection', 'features': features},
      },
    }));

List<PlaceSuggestion> _data(ApiResult<List<PlaceSuggestion>> result) =>
    (result as OkResult<List<PlaceSuggestion>>).data;

MapEventData _event({String placeName = ''}) => MapEventData(
      eventName: 'Match',
      eventDescription: '',
      sportEventType: SportEventType.Soccer,
      position: _warsaw,
      eventID: 'id',
      creatorID: 'me',
      participantsIDs: {},
      eventStartDate: DateTime(2026, 12, 30),
      eventDuration: const TimeOfDay(hour: 12, minute: 0),
      capacity: Capacity(maxParticipants: 10, currentParticipants: 1),
      eventPlaceName: placeName,
    );

Widget _app(Widget child, {List<Override> overrides = const []}) => ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        theme: SportM8sTheme.dark(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: Scaffold(body: child),
      ),
    );

void main() {
  setUpAll(LoggerConfig.initialize);

  group('PlaceSearchApi', () {
    test('reads places and merges segments of one street', () async {
      final street = {'name': 'Marszałkowska', 'district': 'Śródmieście', 'type': 'street'};
      final client = _client([
        _feature(street),
        _feature(street, lat: 52.235),
        _feature({'street': 'Agrykola', 'housenumber': '1', 'type': 'house'}),
        _feature({'name': 'Warszawa', 'type': 'city'}),
      ]);
      final result = await PlaceSearchApi(client).search('marsz', near: _warsaw);

      final places = _data(result);
      expect(places.map((p) => p.name), ['Marszałkowska', 'Agrykola 1', 'Warszawa']);
      expect(places.first.details, 'Śródmieście, Warszawa');
      expect(places.first.position, const LatLng(52.2126, 21.0339));
      expect(places.last.zoom, lessThan(places.first.zoom));
      // Only a rough position leaves the app.
      expect(client.endpoint, 'Places/search');
      expect(client.query, {'q': 'marsz', 'lat': '52.23', 'lon': '21.01'});
    });

    test('skips places the map cannot show and malformed ones', () async {
      final result = await PlaceSearchApi(_client([
        _feature({'name': 'Praha', 'countrycode': 'CZ'}),
        _feature({'name': 'Far away'}, lat: 10, lon: 10),
        _feature({}),
        'broken',
      ])).search('abc', near: _warsaw);
      expect(_data(result), isEmpty);
    });

    test('returns errors instead of throwing', () async {
      // A server without the endpoint yet, then an answer without a feature list.
      for (final answer in [ApiEnvelope.parse(404, null), ApiEnvelope.parse(200, null)]) {
        final result = await PlaceSearchApi(_FakeApiClient(answer)).search('abc', near: _warsaw);
        expect(result.success, isFalse);
      }
    });
  });

  test('a picked place names the point only while the pin is near it', () {
    final container = MapViewDataContainer.returnDummy()..selectedPlace = _park;
    container.position = const LatLng(52.2140, 21.0339);
    expect(container.selectedPlaceName, 'Łazienki Królewskie');
    container.position = const LatLng(52.2500, 21.0339);
    expect(container.selectedPlaceName, isNull);
  });

  test('the place name is sent only when known, and survives a new position', () {
    expect(_event().toCreateJson().containsKey('eventPlaceName'), isFalse);
    final event = _event(placeName: 'Orlik');
    expect(event.toCreateJson()['eventPlaceName'], 'Orlik');
    expect(event.copyProvidePosition(event, _warsaw).toJson()['eventPlaceName'], 'Orlik');
  });

  group('PlaceSearchField', () {
    late TextEditingController controller;
    late FocusNode focusNode;
    late List<String> queries;
    PlaceSuggestion? selected;

    setUp(() {
      controller = TextEditingController();
      focusNode = FocusNode();
      queries = [];
      selected = null;
    });
    tearDown(() {
      controller.dispose();
      focusNode.dispose();
    });

    Widget field({List<PlaceSuggestion> places = const [_park]}) => _app(PlaceSearchField(
          controller: controller,
          focusNode: focusNode,
          onSearch: (query) async {
            queries.add(query);
            return OkResult(data: places, statusCode: 200);
          },
          onSelected: (place) => selected = place,
          onCleared: () => selected = null,
        ));

    testWidgets('searches once after typing and selects the tapped place', (tester) async {
      await tester.pumpWidget(field());
      await tester.enterText(find.byType(TextField), 'laz');
      await tester.pump(const Duration(milliseconds: 100));
      await tester.enterText(find.byType(TextField), 'lazienki');
      await tester.pump(PlaceSearchField.debounce);
      await tester.pumpAndSettle();
      expect(queries, ['lazienki']);

      await tester.tap(find.text('Łazienki Królewskie'));
      await tester.pumpAndSettle();
      expect(selected, _park);
      expect(controller.text, 'Łazienki Królewskie');
      expect(find.byType(ListTile), findsNothing);

      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();
      expect(controller.text, isEmpty);
      expect(selected, isNull);
    });

    testWidgets('the search key picks the best match without waiting', (tester) async {
      await tester.pumpWidget(field());
      await tester.enterText(find.byType(TextField), 'lazienki');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(selected, _park);
      expect(queries, hasLength(1));
    });

    testWidgets('says when nothing was found', (tester) async {
      await tester.pumpWidget(field(places: []));
      await tester.enterText(find.byType(TextField), 'qwerty');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.text('No places found'), findsOneWidget);
      expect(selected, isNull);
    });
  });

  group('EventPlaceSection', () {
    testWidgets('shows the stored name, read-only', (tester) async {
      await tester.pumpWidget(_app(const EventPlaceSection(placeName: 'Orlik', position: _warsaw)));
      expect(find.text('Orlik'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
    });

    testWidgets('falls back to the looked-up name', (tester) async {
      await tester.pumpWidget(_app(
        const EventPlaceSection(placeName: '', position: _warsaw),
        overrides: [placeNameProvider.overrideWith((ref, position) async => 'Kabaty')],
      ));
      await tester.pumpAndSettle();
      expect(find.text('Kabaty'), findsOneWidget);
    });
  });
}
