
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:sportm8s/core/logging/logger_service.dart';
import 'package:sportm8s/features/map/presentation/markers/map_icon.dart';
import 'package:sportm8s/features/events/domain/map_event_data.dart';
import 'package:sportm8s/features/map/domain/map_marker_rect.dart';
import 'package:sportm8s/features/map/domain/map_sport_event_marker.dart';

abstract class SportEventRepository
{
  final List<MapMarkerRect> _osmMarkersRects = [];
  UpdateSportEventsResult updateSportEvents(List<MapSportEventData> events);
  List<MapSportEventData> getMapSportEventDatas();
  void updateOSMMarkerRects(MapMarkerRect mapMarkerRect);
  List<Marker> getOSMMarkers();
  List<MapMarkerRect> getMarkerRects();
  MapSportIconWidgetResult getMapSportIconWidgetBasedOnID(String id);
  List<MapSportIconWidgetResult> getMapSportIconsWidgetBasedOnID(List<String> ids);
  TryGetMapSportEventData getMapSportEventDataBasedOnID(String id);

  void rebuildMarkers(Widget Function(MapEventData mapEventData) markerWidget);
}

class MainSportEventRepository extends SportEventRepository
{
  final LoggerService loggerService;

  MainSportEventRepository(this.loggerService);

  final List<MapSportEventData> _mapSportEventDatas = [];

  @override
  UpdateSportEventsResult updateSportEvents(List<MapSportEventData> events) {

    List<String> fetchedIDS = events.map((x) => x.eventData.eventID).toList();
    List<String> currentIDs = _mapSportEventDatas.map((x) => x.eventData.eventID).toList();

    List<String> idsToInclude = fetchedIDS.where((e) => !currentIDs.contains(e)).toList();
    List<String> idsToDelete = currentIDs.where((e) => !fetchedIDS.contains(e)).toList();

    if(idsToDelete.isNotEmpty) {
      final Set<String> idsToDeleteSet = idsToDelete.toSet();
      _mapSportEventDatas.removeWhere((e) => idsToDeleteSet.contains(e.eventData.eventID));
      // Drop panel rects of removed events too, otherwise stale rects keep
      // taking part in collision checks and can hide live marker panels.
      _osmMarkersRects.removeWhere((r) => idsToDeleteSet.contains(r.iconID));
    }

    for(int i = 0; i < _mapSportEventDatas.length; i++){
      MapSportEventData? matchingData = events.where((e) => e.eventData.eventID == _mapSportEventDatas[i].eventData.eventID).firstOrNull;
      if(matchingData == null){
        continue;
      }
      _mapSportEventDatas[i].update(matchingData , loggerService);
    }

    for(int i = 0; i < idsToInclude.length; i++){
      _mapSportEventDatas.add(events.where((e) => e.eventData.eventID == idsToInclude[i]).first);
    }

    return UpdateSportEventsResult(idsToInclude.isNotEmpty || idsToDelete.isNotEmpty);
  }

  @override
  List<Marker> getOSMMarkers() {
    List<Marker> markers = [];

    for(int i = 0; i < _mapSportEventDatas.length; i++){
      markers.add(_mapSportEventDatas[i].marker);
    }

    return markers;
  }

  @override
  void updateOSMMarkerRects(MapMarkerRect mapMarkerRect) {
    if(!_osmMarkersRects.any((x) => x.iconID == mapMarkerRect.iconID)) {
      _osmMarkersRects.add(mapMarkerRect);
    }
    else{
      final result = _osmMarkersRects.firstWhere((x) => x.iconID == mapMarkerRect.iconID);
      result.rect = mapMarkerRect.rect;
      result.mapIcon = mapMarkerRect.mapIcon;
    }
  }

  @override
  List<MapMarkerRect> getMarkerRects() {
    // TODO: implement getMarkerRects
    return _osmMarkersRects;
  }

  @override
  MapSportIconWidgetResult getMapSportIconWidgetBasedOnID(String id) {
    // TODO: implement getMapSportEventDataBasedOnIDl
    for(int i = 0; i < _osmMarkersRects.length; i++){
      if(_osmMarkersRects[i].iconID == id){
        return MapSportIconWidgetResult(true, _osmMarkersRects[i].mapIcon);
      }
    }

    return MapSportIconWidgetResult(false, null);
  }

  @override
  List<MapSportIconWidgetResult> getMapSportIconsWidgetBasedOnID(List<String> ids) {
    List<MapSportIconWidgetResult> results = [];
    for(int i = 0; i < ids.length; i++){
      MapSportIconWidgetResult result = getMapSportIconWidgetBasedOnID(ids[i]);
      if(result.hasFound){
        results.add(result);
      }
    }
    return results;
  }

  @override
  TryGetMapSportEventData getMapSportEventDataBasedOnID(String id) {
    for(int i=0; i < _mapSportEventDatas.length; i++){
      if(_mapSportEventDatas[i].eventData.eventID == id){
        return TryGetMapSportEventData(true, _mapSportEventDatas[i]);
      }
    }
    return TryGetMapSportEventData(false, null);
  }

  @override
  List<MapSportEventData> getMapSportEventDatas() => _mapSportEventDatas;

  @override
  void rebuildMarkers(Widget Function(MapEventData mapEventData) markerWidget) {
    for(int i=0; i<_mapSportEventDatas.length; i++){
      final cachedEvent = _mapSportEventDatas[i];
      _mapSportEventDatas[i] = MapSportEventData.rebuild(cachedEvent, cachedEvent.eventData.position, markerWidget(cachedEvent.eventData) );
    }
  }
}

class TryGetMapSportEventData{
  bool success = false;
  MapSportEventData? data;
  TryGetMapSportEventData(this.success , this.data);
}

class UpdateSportEventsResult{
  bool hasChanged;
  UpdateSportEventsResult(this.hasChanged);
}

class MapSportIconWidgetResult{
  bool hasFound;
  MapIcon? mapIcon;
  MapSportIconWidgetResult(this.hasFound, this.mapIcon);
}