import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:sportm8s/core/location/location_utility.dart';
import 'package:sportm8s/core/logging/logger_service.dart';
import 'package:sportm8s/core/network/api_client.dart';
import 'package:sportm8s/core/network/api_envelope.dart';
import 'package:sportm8s/core/network/api_result.dart';

/// A street, POI, address or town found by [PlaceSearchApi].
class PlaceSuggestion {
  /// The server stores at most this many characters.
  static const int maxNameLength = 200;

  /// "Łazienki Królewskie", "Marszałkowska", "Marszałkowska 10".
  final String name;

  /// Where it is, to tell places with the same name apart: "Śródmieście, Warszawa".
  final String details;
  final LatLng position;

  /// Map zoom that shows the place well: a town needs less than a street.
  final double zoom;

  const PlaceSuggestion({
    required this.name,
    required this.details,
    required this.position,
    required this.zoom,
  });

  /// Reads one GeoJSON feature, or returns `null` when it can't be used (no
  /// name, no coordinates, or outside the area the map can show).
  static PlaceSuggestion? fromFeature(dynamic feature) {
    if (feature is! Map) return null;
    final properties = feature['properties'];
    final geometry = feature['geometry'];
    if (properties is! Map || geometry is! Map) return null;

    // GeoJSON order: longitude first.
    final coordinates = geometry['coordinates'];
    if (coordinates is! List || coordinates.length < 2) return null;
    final longitude = coordinates[0];
    final latitude = coordinates[1];
    if (longitude is! num || latitude is! num) return null;

    final position = LatLng(latitude.toDouble(), longitude.toDouble());
    if (properties['countrycode'] != 'PL' || !LocationUtility.polandLatLngBounds.contains(position)) return null;

    String read(String key) => (properties[key] as Object?)?.toString().trim() ?? '';

    final address = [read('street'), read('housenumber')].where((e) => e.isNotEmpty).join(' ');
    final fullName = read('name').isNotEmpty ? read('name') : address;
    if (fullName.isEmpty) return null;
    final name = fullName.length > maxNameLength ? fullName.substring(0, maxNameLength) : fullName;

    final district = read('district').isNotEmpty ? read('district') : read('locality');
    final area = read('city').isNotEmpty ? read('city') : read('state');
    final details = <String>{if (read('street').isNotEmpty) address, district, area}
        .where((e) => e.isNotEmpty && e != name)
        .join(', ');

    return PlaceSuggestion(
      name: name,
      details: details,
      position: position,
      zoom: switch (read('type')) {
        'city' || 'county' || 'state' => 12,
        'district' || 'locality' => 14,
        _ => 16,
      },
    );
  }
}

final placeSearchApiProvider = Provider((ref) => PlaceSearchApi(ref.read(apiClientProvider)));

/// Finds places by name through our server, which forwards the search to its
/// own Photon instance (OpenStreetMap data) and returns Photon's GeoJSON.
class PlaceSearchApi {
  static const int maxResults = 6;

  final ApiClient _client;
  final LoggerService _logger = LoggerService();

  PlaceSearchApi(this._client);

  /// Places matching [query], those close to [near] first. Never throws.
  Future<ApiResult<List<PlaceSuggestion>>> search(String query, {required LatLng near}) async {
    final result = await _client.request(HttpMethod.get, 'Places/search', query: {
      'q': query,
      // About 1 km precision: enough for ranking, without sending the exact position.
      'lat': near.latitude.toStringAsFixed(2),
      'lon': near.longitude.toStringAsFixed(2),
    });
    if (result is ErrorResult<ApiPayload>) {
      _logger.error('Place search failed: ${result.error.errorMessage}');
    }
    // A payload without a feature list becomes an ErrorResult.
    return result.mapData((payload) => _parse((payload.data as Map)['features'] as List));
  }

  static List<PlaceSuggestion> _parse(List<dynamic> features) {
    // A long street comes back as many separate segments: keep the best one.
    final seen = <String>{};
    final places = <PlaceSuggestion>[];
    for (final feature in features) {
      final place = PlaceSuggestion.fromFeature(feature);
      if (place == null || !seen.add('${place.name}|${place.details}'.toLowerCase())) continue;
      places.add(place);
      if (places.length == maxResults) break;
    }
    return places;
  }
}
