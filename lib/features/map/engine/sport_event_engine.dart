import 'dart:async';
import 'package:flutter_map/flutter_map.dart';
import 'package:sportm8s/features/map/engine/sport_event_calculator.dart';
import 'package:sportm8s/features/map/engine/sport_event_controller.dart';
import 'package:sportm8s/features/map/engine/sport_event_repository.dart';
import 'package:sportm8s/features/map/domain/osm_marker_data_callbacks.dart';
import 'package:sportm8s/features/map/domain/map_marker_rect.dart';
import 'package:sportm8s/features/events/data/events_api.dart';
import 'package:sportm8s/core/logging/logger_service.dart';

class SportEventEngine{
  final LoggerService _logger = LoggerService();
  final SportEventController eventController;
  final EventsApi sportService;
  final SportEventRepository eventRepository;
  final SportEventCalculator eventCalculator;

  Timer? updateTimer;

  /// The fetch currently running, if any.
  Future<void>? _inFlightUpdate;
  /// A single follow-up fetch queued while [_inFlightUpdate] was running.
  Future<void>? _queuedUpdate;

  SportEventEngine(this.eventController , this.sportService , this.eventRepository, this.eventCalculator);

  void initialize(OSMMarkerDataCallbacks markerData){
    sportService.markerData = markerData;
    updateTimer?.cancel();
    updateTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      // Periodic tick: if a fetch is still running (slow network / many pages),
      // just skip this tick instead of stacking requests.
      if(_inFlightUpdate == null) {
        update();
      }
    });

    update();
  }

  void dispose(){
    updateTimer?.cancel();
    updateTimer = null;
  }

  /// Fetches events and diffs them into the repository.
  ///
  /// Never runs two fetches concurrently. If called while a fetch is in flight
  /// (e.g. right after the user joined/created an event), the running fetch may
  /// predate that change, so exactly one follow-up fetch is queued and every
  /// such caller awaits it.
  Future<void> update({bool force = false}) {
    final inFlight = _inFlightUpdate;
    if(inFlight == null) {
      return _inFlightUpdate = _runUpdate().whenComplete(() => _inFlightUpdate = null);
    }

    return _queuedUpdate ??= () async {
      try {
        await inFlight;
      } catch (_) {
        // The running fetch failing must not block the queued one.
      }
      _queuedUpdate = null;
      await update();
    }();
  }

  Future<void> _runUpdate() async {
    final sportEvents = await sportService.fetchUpdate();
    // A null result means the fetch failed; skip the diff so we don't delete
    // every marker on a transient error.
    if(sportEvents == null){
      return;
    }

    final UpdateSportEventsResult updateResult = eventRepository.updateSportEvents(sportEvents);

    if(updateResult.hasChanged){
      eventController.onSportEventChanged();
    }
  }

  void updateRects(MapMarkerRect mapMarkerRect , LatLngBounds mapBounds){
    eventRepository.updateOSMMarkerRects(mapMarkerRect);
    List<MapMarkerRect> rects = eventRepository.getMarkerRects();
    final collidingMarkers = eventCalculator.returnSportEventsRectsColliding(rects , mapBounds);
    eventCalculator.toggleCollisionProperties(collidingMarkers, rects);
    if(collidingMarkers.isNotEmpty){
      _logger.info("Found CollidingMarkers Count: ${collidingMarkers.length}");
    }
  }

  void updateRectsNoAddition(LatLngBounds mapBounds){
    List<MapMarkerRect> rects = eventRepository.getMarkerRects();
    final collidingMarkers = eventCalculator.returnSportEventsRectsColliding(rects , mapBounds);
    eventCalculator.toggleCollisionProperties(collidingMarkers, rects);
    if(collidingMarkers.isNotEmpty) {
      _logger.info("Found CollidingMarkers Count: ${collidingMarkers.length}");
    }
  }
}