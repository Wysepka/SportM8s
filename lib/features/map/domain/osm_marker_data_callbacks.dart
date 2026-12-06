import 'package:flutter/widgets.dart';
import 'package:sportm8s/features/events/domain/map_event_data.dart';

/// Callbacks the map view hands to the event engine so parsed events can build
/// their marker widget and read the current marker size and zoom.
class OSMMarkerDataCallbacks{

  Widget Function(MapEventData mapEventData) mapIconEvent;
  double Function() markerWidth;
  double Function() markerHeight;
  double Function() zoomValue;

  OSMMarkerDataCallbacks(this.mapIconEvent , this.markerWidth , this.markerHeight , this.zoomValue);

}
