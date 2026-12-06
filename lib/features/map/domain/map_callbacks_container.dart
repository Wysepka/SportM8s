import 'package:sportm8s/features/events/domain/map_event_data.dart';

class MapCallbacksContainer{
  final void Function(MapEventData mapEventData) onCreateEventCallback;
  final MapEventData Function() getCurrentMapEventData;
  final Future<void> Function(MapEventData mapEventData) onEditEventCallback;

  MapCallbacksContainer({
    required this.onCreateEventCallback,
    required this.getCurrentMapEventData,
    required this.onEditEventCallback,
  });
}