import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:sportm8s/features/events/domain/event_enums.dart';
import 'package:sportm8s/features/map/domain/map_enums.dart';
import 'package:sportm8s/core/logging/logger_service.dart';
import 'package:sportm8s/features/user/application/current_user_provider.dart';
import 'package:sportm8s/shared/feedback/api_error_snackbar.dart';
import 'package:sportm8s/features/events/domain/event_utility.dart';
import 'package:sportm8s/core/location/location_utility.dart';
import 'package:sportm8s/core/network/api_result.dart';
import 'package:sportm8s/features/map/domain/map_callbacks_container.dart';
import 'package:sportm8s/features/map/presentation/markers/map_icon.dart';
import 'package:sportm8s/features/map/presentation/markers/map_icon_controller.dart';
import 'package:sportm8s/features/map/presentation/map_view_initializer.dart';
import 'package:sportm8s/features/map/presentation/map_side_view_controller.dart';
import 'package:sportm8s/features/events/domain/map_event_data.dart';
import 'package:sportm8s/features/map/domain/map_marker_rect.dart';
import 'package:sportm8s/features/map/domain/osm_marker_data_callbacks.dart';
import 'package:sportm8s/features/map/presentation/panels/map_attribution_label.dart';
import 'package:sportm8s/features/map/presentation/panels/map_location_pin_widget.dart';
import 'package:sportm8s/features/map/presentation/panels/map_view_bottom_panel.dart';
import 'package:sportm8s/features/map/presentation/panels/map_view_bottom_panel_controller.dart';
import 'package:sportm8s/features/map/state_machine/state_instance_map_create_event_select_point.dart';
import 'package:sportm8s/features/map/state_machine/state_instance_map_edit_event.dart';
import 'package:sportm8s/features/map/state_machine/state_instance_map_join_event.dart';
import 'package:sportm8s/features/map/state_machine/state_machine_map_resolver.dart';
import 'package:vector_map_tiles/vector_map_tiles.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:sportm8s/features/map/engine/sport_event_engine.dart';
import 'package:sportm8s/features/map/presentation/map_animations.dart';
import 'package:sportm8s/features/events/presentation/preview/event_preview_sheet.dart';
import 'package:sportm8s/gen/assets.gen.dart';
import 'package:sportm8s/shared/animations/pulse.dart';
import 'package:sportm8s/shared/theme/sportm8s_tokens.dart';
import 'package:sportm8s/shared/widgets/blocking_overlay.dart';
import 'package:sportm8s/shared/widgets/empty_state.dart';


class MapSideView extends StatefulWidget{
  final SportEventEngine sportEventEngine;
  final MapSideViewController sideViewController;

  const MapSideView(this.sportEventEngine, this.sideViewController, {super.key});

  @override
  State<StatefulWidget> createState() => _MapSideView();
}

class _MapSideView extends State<MapSideView> with TickerProviderStateMixin{
  final LoggerService _loggerService = LoggerService();
  final MapController _mapController = MapController();
  double _zoomValue = 0;
  EventServiceRequestType _eventRequestType = EventServiceRequestType.Idle;
  /// Last non-idle request, so the overlay keeps its message while fading out.
  EventServiceRequestType _overlayMessageType = EventServiceRequestType.Idle;
  MapEventData? _currentClickedMapEvent;
  /// Created once (it used to be re-created on every build, P7).
  final MapViewBottomPanelController _bottomPanelController = MapViewBottomPanelController();

  late Future<MapViewDataContainer> _initializationFuture;

  late final MapAnimations _mapAnimations;
  late final StateMachineMapResolver _stateMachineResolver;

  @override void initState() {
    super.initState();

    OSMMarkerDataCallbacks markerData = OSMMarkerDataCallbacks(_getMapIconEvent, _getMarkerWidth, _getMarkerHeight, _getZoomMultiplier);
    widget.sportEventEngine.eventController.addListener(onSportEventsChanged);
    widget.sportEventEngine.initialize(markerData);
    widget.sportEventEngine.eventRepository.rebuildMarkers(markerData.mapIconEvent);
    widget.sportEventEngine.eventController.addListener(refreshMarkers);

    final mapViewInitialize = MapViewInitializer(_loggerService);

    _initializationFuture = mapViewInitialize.initializeMapData();

    _mapAnimations = MapAnimations(mapController: _mapController, vsync: this ,mapViewDataContainer:  widget.sideViewController.mapViewDataContainer);

    final mapCallbacksContainer = MapCallbacksContainer(
      onCreateEventCallback: _applyCreateEvent,
      getCurrentMapEventData: getCurrentClickedMapEvent,
      onEditEventCallback: _applyEditEvent
    );

    _stateMachineResolver = StateMachineMapResolver(widget.sportEventEngine , mapCallbacksContainer , widget.sideViewController , widget.sideViewController.mapViewDataContainer);
    _stateMachineResolver.init(context);

    widget.sideViewController.mapViewDataContainer.addListener(_updateMapPosition);
  }

  @override
  void didUpdateWidget(covariant MapSideView oldWidget) {
    // TODO: implement didUpdateWidget
    super.didUpdateWidget(oldWidget);

    if(oldWidget.sideViewController.mapViewDataContainer != widget.sideViewController.mapViewDataContainer){
      oldWidget.sideViewController.mapViewDataContainer.removeListener(_updateMapPosition);
      widget.sideViewController.mapViewDataContainer.addListener(_updateMapPosition);
    }
  }

  @override
  void dispose() {
    widget.sportEventEngine.eventController.removeListener(onSportEventsChanged);
    widget.sportEventEngine.eventController.removeListener(refreshMarkers);
    widget.sideViewController.mapViewDataContainer.removeListener(_updateMapPosition);

    // The engine is owned (and disposed) by HomeScreen: polling keeps running on
    // the Calendar tab, and a quick Map -> Calendar -> Map switch (two map views
    // alive during the cross-fade) can't cancel the new view's timer.
    _mapAnimations.dispose();
    _bottomPanelController.dispose();

    super.dispose();
  }

  void onSportEventsChanged(){
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {

    final mapInitializationDataResult = widget.sideViewController.mapViewDataContainer;
    // TODO: implement build
    return SafeArea(
      child: (mapInitializationDataResult.locationIntialized && mapInitializationDataResult.styleInitialized) ?
        getMapWidget(mapInitializationDataResult.position , mapInitializationDataResult.style!) :
        futureInitializeMapData()
    );
  }

  Widget futureInitializeMapData(){
    final l10n = AppLocalizations.of(context);

    return FutureBuilder<MapViewDataContainer>(
      future: _initializationFuture,
      builder: (context, snapshot) {

        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Pulse(child: Assets.illustrations.mapIllustration.svg(width: 180)),
                const SizedBox(height: 24),
                Text(
                  l10n?.map_MapIsLoading ?? "Initializing Map...",
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 14),
                const SizedBox(
                  width: 160,
                  child: ClipRRect(
                    borderRadius: SportM8sRadius.pillAll,
                    child: LinearProgressIndicator(minHeight: 4),
                  ),
                ),
              ],
            ),
          );
        }

        if (snapshot.hasError || !snapshot.hasData) {
          return EmptyState(
            illustration: Opacity(
              opacity: 0.6,
              child: Assets.illustrations.mapIllustration.svg(width: 180),
            ),
            title: snapshot.hasError
                ? (l10n?.map_LoadingDataError ?? "Error while initializing map")
                : (l10n?.map_LoadedDataEmpty ?? "Loaded map data is empty"),
            action: FilledButton.icon(
              onPressed: _retryInitialization,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(l10n?.common_Retry ?? "Retry"),
            ),
          );
        }

        final data = snapshot.data!;

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if(mounted) {
            setState(() {
              widget.sideViewController.mapViewDataContainer.locationIntialized = data.locationIntialized;
              widget.sideViewController.mapViewDataContainer.styleInitialized = data.styleInitialized;
              widget.sideViewController.mapViewDataContainer.position = data.position;
              widget.sideViewController.mapViewDataContainer.style = data.style;
            });
          }
        });

        return const SizedBox(); // or your actual Map widget
      },
    );

  }

  void _retryInitialization() {
    setState(() {
      _initializationFuture = MapViewInitializer(_loggerService).initializeMapData();
    });
  }

  void _updateMapPosition(){
    MapViewDataContainer mapViewDataContainer = widget.sideViewController.mapViewDataContainer;
    _mapController.move(mapViewDataContainer.position, mapViewDataContainer.currentZoom);
    _mapController.rotate(widget.sideViewController.mapViewDataContainer.rotation);
  }

  Widget getMapWidget(LatLng initialPosition , Style mapStyle) {
      return Stack(
          children: [
            FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  //TODO add LatLng info getting from phone localization
                  initialCenter: initialPosition,
                  // Remembered across tab switches (defaults to 13).
                  initialZoom: widget.sideViewController.mapViewDataContainer.currentZoom,
                  minZoom: 7,
                  maxZoom: 16,
                  cameraConstraint: CameraConstraint.containCenter(bounds: LocationUtility.polandLatLngBounds),
                  onMapEvent: (event) {
                    if (event is MapEventDoubleTapZoomEnd ||
                        event is MapEventDoubleTapZoomStart
                        || event is MapEventMoveStart ||
                        event is MapEventMoveEnd) {
                      setState(() {
                        _zoomValue = event.camera.zoom;
                        widget.sideViewController.mapViewDataContainer.currentZoom = event.camera.zoom;
                        widget.sideViewController.mapViewDataContainer.rotation = _mapController.camera.rotation;
                        widget.sideViewController.mapViewDataContainer.setMapPosition(_mapController.camera.center);
                        widget.sportEventEngine.updateRectsNoAddition(_mapController
                            .camera.visibleBounds);
                        _currentClickedMapEvent = null;
                        _trySetBottomPanelEventType(MapViewBottomPanelType
                            .CreatingEvent);
                      });
                    }
                    if (event is MapEventTap) {
                      _currentClickedMapEvent = null;
                      _trySetBottomPanelEventType(
                          MapViewBottomPanelType.CreatingEvent);
                    }
                  },
                ),
                children: [
                  VectorTileLayer(
                    theme: mapStyle.theme,
                    tileProviders: mapStyle.providers,
                  ),
                  SafeArea(child: MarkerLayer(markers: _getMarkers()))
                ]
            ),

            const MapAttributionLabel(),

            MapViewBottomPanel(_bottomPanelController, _onCreateEventTap),

            MapLocationPinWidget(_loggerService, _mapAnimations , widget.sideViewController.mapViewDataContainer),

            // Blocks taps on the map / markers while a backend request is in
            // flight. Kept in the tree so it can fade out.
            Positioned.fill(
              child: BlockingOverlay(
                visible: _eventRequestType != EventServiceRequestType.Idle,
                message: _requestMessage(_overlayMessageType),
              ),
            ),
          ]
      );
  }

  void _onCreateEventTap(){
    if(!mounted) return;
    _stateMachineResolver.goToState(StateInstanceMapCreateEventSelectPoint , context);
  }

  /// Shows the blocking overlay for [type] while [request] runs, and always
  /// hides it again (also when [request] throws).
  Future<T> _withRequestOverlay<T>(EventServiceRequestType type, Future<T> Function() request) async {
    setState(() {
      _eventRequestType = type;
      _overlayMessageType = type;
    });
    try {
      return await request();
    } finally {
      if (mounted) {
        setState(() {
          _eventRequestType = EventServiceRequestType.Idle;
        });
      }
    }
  }

  String? _requestMessage(EventServiceRequestType type) {
    final l10n = AppLocalizations.of(context);
    switch (type) {
      case EventServiceRequestType.Idle:
        return null;
      case EventServiceRequestType.CreatingEvent:
        return l10n?.map_Request_Creating ?? "Creating event…";
      case EventServiceRequestType.ModifyingEvent:
        return l10n?.map_Request_Modifying ?? "Saving changes…";
      case EventServiceRequestType.JoiningEvent:
        return l10n?.map_Request_Joining ?? "Joining event…";
      case EventServiceRequestType.LoadingEventScreen:
        return l10n?.map_Request_Loading ?? "Opening event…";
    }
  }

  void _applyCreateEvent(MapEventData eventData) async {
    final ApiResult<bool> response = await _withRequestOverlay(EventServiceRequestType.CreatingEvent, () {
      MapEventData dataWithPos = eventData.copyProvidePosition(eventData, widget.sideViewController.mapViewDataContainer.position);
      return widget.sportEventEngine.sportService.addSportEvent(dataWithPos);
    });
    if(!mounted) return;
    showApiError(context, response, failedAction: AppLocalizations.of(context)?.apiAction_CreateEvent);

    widget.sportEventEngine.update();
  }

  Future<void> _applyEditEvent(MapEventData mapEventData) async {
    final ApiResult<bool> result = await _withRequestOverlay(EventServiceRequestType.ModifyingEvent,
        () => widget.sportEventEngine.sportService.updateMapEventData(mapEventData));
    if(!mounted) return;
    showApiError(context, result, failedAction: AppLocalizations.of(context)?.apiAction_UpdateEvent);

    widget.sportEventEngine.update();
  }

  List<Marker> _getMarkers(){
    List<Marker> markers = widget.sportEventEngine.eventRepository.getOSMMarkers();

    WidgetsBinding.instance.addPostFrameCallback((_) => recalculateMarkersRects(markers));

    return markers;
  }

  void recalculateMarkersRects(List<Marker> markers){
    for(int i = 0; i < markers.length; i++){
      if(markers[i].child is MapIcon) {
        (markers[i].child as MapIcon).controller.recalculateRects();
      }
    }
  }

  void refreshMarkers(){
    if(context.mounted) {
      setState(() {});
    }
  }

  void onPanelGeometryChanged(MapMarkerRect mapMarkerRect){
    widget.sportEventEngine.updateRects(mapMarkerRect , _mapController.camera.visibleBounds);
  }

  Widget _getMapIconEvent(MapEventData mapEventData){
    MapIcon mapIcon = MapIcon(_getZoomMultiplier , onPanelGeometryChanged , _onMapIconClicked , MapIconController() , mapEventData , widget.sideViewController);
    return mapIcon;
  }

  double _getMarkerWidth(){
    return 120 * _getZoomMultiplier();
  }

  double _getMarkerHeight(){
    return 180 * _getZoomMultiplier();
  }

  double _getZoomMultiplier() => (_zoomValue / 14.0).clamp(0.85, 1.25);

  void _onMapIconClicked(MapEventData mapEventData) async
  {
    _currentClickedMapEvent = mapEventData;

    // The user ID is normally already loaded, so there is no network call and
    // no overlay. The overlay is only shown for the first load or a retry.
    final cachedUser = ProviderScope.containerOf(context, listen: false).read(currentUserProvider);
    final String? failedAction = AppLocalizations.of(context)?.apiAction_OpenEvent;
    final CurrentUser? currentUser = cachedUser is AsyncData<CurrentUser>
        ? cachedUser.value
        : await _withRequestOverlay(EventServiceRequestType.LoadingEventScreen,
            () => readCurrentUserOrShowError(context, failedAction: failedAction));
    if(!mounted || currentUser == null) return;

    // Derived from the event at tap time, never cached.
    bool isEventCreator = currentUser.isCreatorOf(mapEventData);
    bool isEventPastDate = EventUtility.isEventPastDate(mapEventData);

    // Quick look first; the full Join / Edit screen only on request.
    final bool? openEvent = await showEventPreviewSheet(
      context,
      event: mapEventData,
      isCreator: isEventCreator,
      isParticipant: currentUser.isParticipantOf(mapEventData),
    );
    if(!mounted || openEvent != true) return;

    // A map move (e.g. fling inertia) while the sheet was open clears the
    // selection; the states below read it.
    _currentClickedMapEvent = mapEventData;

    if(isEventCreator && !isEventPastDate){
      _stateMachineResolver.goToState(StateInstanceMapEditEvent, context);
    }
    else {
      _stateMachineResolver.goToState(StateInstanceMapJoinEvent, context);
    }
  }

  void _trySetBottomPanelEventType(MapViewBottomPanelType type){
    _bottomPanelController.changeBottomPanelType(type);
  }

  bool isMapEventClicked() => _currentClickedMapEvent != null;

  MapEventData getCurrentClickedMapEvent() => _currentClickedMapEvent!;
}