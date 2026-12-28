import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:sportm8s/core/logging/logger_service.dart';
import 'package:sportm8s/core/location/location_utility.dart';
import 'package:sportm8s/core/location/place_search_api.dart';
import 'package:vector_map_tiles/vector_map_tiles.dart';

class MapViewDataContainer extends ChangeNotifier{
  LatLng position;
  double rotation;
  Style? style;
  bool locationIntialized;
  bool styleInitialized;
  double currentZoom = 13;

  /// Place picked in the search box while choosing an event position.
  PlaceSuggestion? selectedPlace;

  /// The pin can be fine-tuned around the picked place; further away than this
  /// its name would be wrong.
  static const double _selectedPlaceMaxKm = 1;

  bool get isNearSelectedPlace {
    final place = selectedPlace;
    return place != null && LocationUtility.getDistanceKm(place.position, position) <= _selectedPlaceMaxKm;
  }

  /// Name of [selectedPlace], or `null` when nothing (close enough) is picked.
  String? get selectedPlaceName => isNearSelectedPlace ? selectedPlace!.name : null;

  void setMapPosition(LatLng position){
    this.position = position;
    notifyListeners();
  }

  void setMapZoom(double zoom){
    currentZoom = zoom;
    notifyListeners();
  }

  MapViewDataContainer(this.position,this.style , this.locationIntialized , this.styleInitialized , this.rotation);

  factory MapViewDataContainer.returnDummy(){
    return MapViewDataContainer(LocationUtility.defaultPosition , null , false ,false , 0);
  }
}

class MapViewInitializer{
  final LoggerService loggerService;

  MapViewInitializer(this.loggerService);

  Future<MapViewDataContainer> initializeMapData() async {
    try {
      final location = await LocationUtility.loadCurrentUserLocation(loggerService);
      loggerService.info("Current user location initialized properly");

      bool locationInitialized = true;

      final style = await loadMapStyle();
      loggerService.info("Map style loaded properly");

      bool styleInitialized = true;

      return MapViewDataContainer(location, style, locationInitialized , styleInitialized , 0);

    } catch (e) {
      loggerService.error("Initialization error: $e");

      rethrow;
    }
  }

  Future<Style> loadMapStyle() => StyleReader(
    uri: 'https://maps.sportm8s.app/styles/sportm8s-dark/style.json',
    // apiKey: '', // not needed for your own server
  ).read();
}