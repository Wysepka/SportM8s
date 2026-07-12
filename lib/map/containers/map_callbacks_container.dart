import 'package:flutter/material.dart';
import 'package:sportm8s/map/models/map_event_data.dart';

class MapCallbacksContainer{
  final void Function(MapEventData mapEventData) onCreateEventCallback;
  final void Function(MapEventData mapEventData) onJoinEventCallback;
  final MapEventData Function() getCurrentMapEventData;
  final Future<void> Function(MapEventData mapEventData) onEditEventCallback;

  MapCallbacksContainer({
    required this.onCreateEventCallback,
    required this.onJoinEventCallback,
    required this.getCurrentMapEventData,
    required this.onEditEventCallback,
  });
}