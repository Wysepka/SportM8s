import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:sportm8s/core/location/place_search_api.dart';
import 'package:sportm8s/core/logging/logger_config.dart';
import 'package:sportm8s/core/logging/logger_service.dart';
import 'package:sportm8s/core/network/api_result.dart';
import 'package:sportm8s/features/events/data/events_api.dart';
import 'package:sportm8s/features/events/presentation/create/map_select_event_position.dart';
import 'package:sportm8s/features/map/engine/sport_event_calculator.dart';
import 'package:sportm8s/features/map/engine/sport_event_controller.dart';
import 'package:sportm8s/features/map/engine/sport_event_engine.dart';
import 'package:sportm8s/features/map/engine/sport_event_repository.dart';
import 'package:sportm8s/features/map/presentation/map_view_initializer.dart';
import 'package:sportm8s/shared/theme/sportm8s_theme.dart';
import 'package:vector_map_tiles/vector_map_tiles.dart';
import 'package:vector_tile_renderer/vector_tile_renderer.dart' as vtr;

class _FakeEventsApi extends Fake implements EventsApi {}

/// The map stays empty; only its camera matters here.
class _NoTiles extends VectorTileProvider {
  @override
  int get maximumZoom => 14;

  @override
  int get minimumZoom => 1;

  @override
  Future<Uint8List> provide(TileIdentity tile) => Completer<Uint8List>().future;
}

const _krakow = PlaceSuggestion(
  name: 'Rynek Główny',
  details: 'Stare Miasto, Kraków',
  position: LatLng(50.0617, 19.9373),
  zoom: 16,
);

class _FakePlaceSearchApi extends Fake implements PlaceSearchApi {
  @override
  Future<ApiResult<List<PlaceSuggestion>>> search(String query, {required LatLng near}) async =>
      const OkResult(data: [_krakow], statusCode: 200);
}

void main() {
  setUpAll(LoggerConfig.initialize);

  testWidgets('flies to the found place, then the pin can still be moved', (tester) async {
    tester.view.physicalSize = const Size(360, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final container = MapViewDataContainer.returnDummy()
      ..style = Style(
        theme: vtr.ThemeReader().read({
          'version': 8,
          'sources': {
            'test': {'type': 'vector'},
          },
          'layers': [
            {
              'id': 'roads',
              'type': 'line',
              'source': 'test',
              'source-layer': 'roads',
              'paint': {'line-color': '#ffffff'},
            },
          ],
        }),
        providers: TileProviders({'test': _NoTiles()}),
      );
    final engine = SportEventEngine(
      SportEventController(),
      _FakeEventsApi(),
      MainSportEventRepository(LoggerService()),
      SportEventCalculator(),
    );
    int confirmed = 0;

    await tester.pumpWidget(ProviderScope(
      overrides: [placeSearchApiProvider.overrideWithValue(_FakePlaceSearchApi())],
      child: MaterialApp(
        theme: SportM8sTheme.dark(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: Scaffold(body: MapSelectEventPosition(container, engine, (_) => confirmed++)),
      ),
    ));
    await tester.pumpAndSettle();

    Future<void> search() async {
      await tester.enterText(find.byType(TextField), 'rynek');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
    }

    Future<void> dragMap(double dy) async {
      await tester.timedDragFrom(const Offset(180, 360), Offset(0, dy), const Duration(seconds: 1));
      await tester.pumpAndSettle();
    }

    String searchText() => tester.widget<TextField>(find.byType(TextField)).controller!.text;
    LatLng mapCenter() => tester.widget<FlutterMap>(find.byType(FlutterMap)).mapController!.camera.center;

    await search();
    expect(mapCenter().latitude, closeTo(_krakow.position.latitude, 1e-6));
    expect(mapCenter().longitude, closeTo(_krakow.position.longitude, 1e-6));
    expect(container.selectedPlaceName, 'Rynek Główny');

    // A small correction moves the point and keeps the name.
    await dragMap(100);
    expect(mapCenter().latitude, greaterThan(_krakow.position.latitude + 0.0005));
    expect(container.selectedPlaceName, 'Rynek Główny');
    expect(searchText(), 'Rynek Główny');

    await tester.tap(find.text('Confirm location'));
    expect(confirmed, 1);
    expect(container.position, mapCenter());

    // Far away the name would be wrong, so it is dropped.
    for (int i = 0; i < 6; i++) {
      await dragMap(300);
    }
    expect(container.selectedPlaceName, isNull);
    expect(searchText(), isEmpty);

    // Searching again works after the user took over.
    await search();
    expect(mapCenter().latitude, closeTo(_krakow.position.latitude, 1e-6));
    expect(container.selectedPlaceName, 'Rynek Główny');
  });
}
