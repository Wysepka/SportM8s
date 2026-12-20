import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:sportm8s/core/location/location_utility.dart';
import 'package:sportm8s/core/logging/logger_service.dart';

/// The user's position, fetched once and shared by every widget that needs a
/// distance. Invalidate it to get a fresh fix; the previous value stays
/// readable meanwhile.
final currentPositionProvider = FutureProvider<LatLng>(
  (ref) => LocationUtility.loadCurrentUserLocation(LoggerService()),
);

/// Short place name ("Kabaty") for a position, or `null` when it cannot be
/// resolved. Reverse geocoding is rate-limited by the OS, so a resolved name
/// is kept for the whole session; a failed lookup is retried next time.
final placeNameProvider = FutureProvider.autoDispose.family<String?, LatLng>((ref, position) async {
  final name = await LocationUtility.getShortPlaceNameFromLatLng(position);
  if (name.isEmpty || name == _unknownPlace) return null;

  ref.keepAlive();
  return name;
});

/// What [LocationUtility.getShortPlaceNameFromLatLng] returns on failure.
const String _unknownPlace = 'Unknown place';
