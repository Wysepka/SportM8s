import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:sportm8s/features/events/domain/event_enums.dart';
import 'package:sportm8s/core/logging/logger_service.dart';
import 'package:sportm8s/features/events/presentation/sport_utility.dart';
import 'package:sportm8s/features/map/domain/osm_marker_data_callbacks.dart';
import 'package:sportm8s/features/events/domain/map_event_data.dart';

class MapSportEventData
{
  final Marker marker;
  final MapEventData eventData;

  const MapSportEventData(this.marker, this.eventData);

  factory MapSportEventData.fromJson(Map<String,dynamic> value , OSMMarkerDataCallbacks markerData){
    MapSportEventData mapSportEventDataParsed;
    
    final positionJson = value['eventPosition'];
    final num? latitude = positionJson is Map ? positionJson['latitude'] as num? : null;
    final num? longitude = positionJson is Map ? positionJson['longitude'] as num? : null;
    if(latitude == null || longitude == null){
      throw Exception("Could not parse EventPosition for Event: ${value['eventName']} , ID: ${value['eventID']}");
    }
    final LatLng position = LatLng(latitude.toDouble(), longitude.toDouble());

    final rawSportType = value['sportEventType'];
    SportEventType sportEventType = SportEventUtils.parseIntToSportEventType(rawSportType is int ? rawSportType : -1);

    final Map<String, Participant> participantsIDs =
    (value['participantsIDs'] as Map<String, dynamic>? ?? {})
        .map(
          (key, val) => MapEntry(
        key,
        Participant.fromJson(val is Map<String, dynamic> ? val : null),
      ),
    );

    MapEventData eventData = MapEventData(
        eventName: value['eventName'] as String? ?? '',
        eventDescription: value['eventDescription'] as String? ?? '',
        sportEventType: sportEventType,
        position: position,
        eventID: value['eventID'] as String? ?? '',
        creatorID: value['creatorID'] as String? ?? '',
        participantsIDs: participantsIDs,
        eventStartDate: DateTime.tryParse(value["eventDateTime"] as String? ?? '') ?? DateTime.now(),
        eventDuration: parseTimeOfDay(value["eventTime"] as String?),
        capacity: Capacity.fromJson(value['capacity'] as Map<String, dynamic>?),
        eventPlaceName: value['eventPlaceName'] as String? ?? '',
    );

    Marker marker = _buildMarker(position, markerData.mapIconEvent(eventData));

    mapSportEventDataParsed = MapSportEventData(marker, eventData);

    return mapSportEventDataParsed;
  }

  factory MapSportEventData.rebuild(MapSportEventData other, LatLng position , Widget iconWidget){
    Marker marker = _buildMarker(position, iconWidget);
    return MapSportEventData(marker, other.eventData);
  }

  /// The marker box sits *above* the point (flutter_map 6: topCenter = the
  /// box's bottom-centre is on the point). MapIcon bottom-aligns its pin in
  /// the box, so the pointer tip marks the exact event position.
  /// Size matches MapIcon.boxWidth / MapIcon.boxHeight.
  static Marker _buildMarker(LatLng position, Widget child) =>
      Marker(point: position, child: child, width: 170, height: 150, alignment: Alignment.topCenter);

  void update(MapSportEventData mapEventData , LoggerService loggerService){
    eventData.update(mapEventData.eventData , loggerService);
  }

  static TimeOfDay parseTimeOfDay(String? timeString) {
    final parts = (timeString ?? '').split(':');
    final hour = parts.isNotEmpty ? (int.tryParse(parts[0]) ?? 0) : 0;
    final minute = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;
    return TimeOfDay(hour: hour.clamp(0, 23), minute: minute.clamp(0, 59));
  }
}