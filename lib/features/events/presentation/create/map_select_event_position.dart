import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sportm8s/core/logging/logger_service.dart';
import 'package:sportm8s/core/location/location_utility.dart';
import 'package:sportm8s/core/location/place_search_api.dart';
import 'package:sportm8s/core/network/api_result.dart';
import 'package:sportm8s/features/events/presentation/create/widgets/place_search_field.dart';
import 'package:sportm8s/gen/assets.gen.dart';
import 'package:sportm8s/shared/animations/fade_slide_in.dart';
import 'package:sportm8s/shared/theme/sportm8s_tokens.dart';
import 'package:sportm8s/features/map/engine/sport_event_engine.dart';
import 'package:sportm8s/features/map/presentation/map_animations.dart';
import 'package:sportm8s/features/map/presentation/map_view_initializer.dart';
import 'package:sportm8s/features/map/presentation/panels/map_location_pin_widget.dart';
import 'package:vector_map_tiles/vector_map_tiles.dart';

/// Step 1 of creating an event: search for a place and / or move the map under
/// a fixed centre pin, then confirm. The map centre (= the pin tip) becomes the
/// event position.
class MapSelectEventPosition extends StatefulWidget{

  final MapViewDataContainer mapViewDataContainer;
  final SportEventEngine sportEventEngine;
  final void Function(BuildContext) onConfirmedLocationCallback;

  const MapSelectEventPosition(this.mapViewDataContainer, this.sportEventEngine , this.onConfirmedLocationCallback, {super.key});

  @override
  State<StatefulWidget> createState() => _MapSelectEventPosition();

}

class _MapSelectEventPosition extends State<MapSelectEventPosition> with TickerProviderStateMixin{

  final MapController mapController = MapController();
  late final MapAnimations mapAnimations;

  /// The pin lifts while the map is being dragged and drops when it stops.
  bool _isMoving = false;

  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode(debugLabel: "PlaceSearchFocusNode");

  @override
  void initState() {
    super.initState();

    mapAnimations = MapAnimations(mapController: mapController, vsync: this , mapViewDataContainer: widget.mapViewDataContainer);
    widget.mapViewDataContainer.addListener(_onMapPositionChanged);
  }

  @override
  void dispose() {
    widget.mapViewDataContainer.removeListener(_onMapPositionChanged);
    mapAnimations.dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  /// Forgets the picked place once the pin is too far from it.
  void _onMapPositionChanged(){
    final container = widget.mapViewDataContainer;
    // While flying to a place the map is still far away from it.
    if(mapAnimations.isAnimating || container.selectedPlace == null || container.isNearSelectedPlace){
      return;
    }
    container.selectedPlace = null;
    _searchController.clear();
  }

  Future<ApiResult<List<PlaceSuggestion>>> _searchPlaces(String query) =>
      ProviderScope.containerOf(context, listen: false)
          .read(placeSearchApiProvider)
          .search(query, near: widget.mapViewDataContainer.position);

  void _onPlaceSelected(PlaceSuggestion place){
    mapAnimations.animateTo(destination: place.position, zoom: place.zoom);
    // After animateTo: its first tick still reports the old position.
    widget.mapViewDataContainer.selectedPlace = place;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Stack(
      children: [
        FlutterMap(
          mapController: mapController,
          options: MapOptions(
            initialCenter: widget.mapViewDataContainer.position,
            initialZoom: widget.mapViewDataContainer.currentZoom,
            initialRotation: widget.mapViewDataContainer.rotation,
            minZoom: 7,
            maxZoom: 16,
            cameraConstraint: CameraConstraint.containCenter(bounds: LocationUtility.polandLatLngBounds),
            onMapEvent: (event){
              // The user takes over: stop flying to a place, close the search.
              if (event is MapEventMoveStart || event is MapEventDoubleTapZoomStart) mapAnimations.stop();
              if (event is MapEventMoveStart || event is MapEventTap) _searchFocusNode.unfocus();
              if (event is MapEventDoubleTapZoomEnd ||
                  event is MapEventDoubleTapZoomStart
                  || event is MapEventMoveStart ||
                  event is MapEventMoveEnd) {
                setState(() {
                  if (event is MapEventMoveStart) _isMoving = true;
                  if (event is MapEventMoveEnd) _isMoving = false;
                  widget.mapViewDataContainer.currentZoom = event.camera.zoom;
                  widget.mapViewDataContainer.rotation = mapController.camera.rotation;
                  widget.mapViewDataContainer.setMapPosition(mapController.camera.center);
                  widget.sportEventEngine.updateRectsNoAddition(mapController
                      .camera.visibleBounds);
                });
              }
            }
          ),
          children: [
            VectorTileLayer(
              theme: widget.mapViewDataContainer.style!.theme,
              tileProviders: widget.mapViewDataContainer.style!.providers,
            ),
            SafeArea(child: MarkerLayer(markers: _getMarkers()))
          ]
        ),

        // Centre pin: its tip is exactly the map centre.
        IgnorePointer(
          child: Center(child: _CenterPin(lifted: _isMoving)),
        ),

        Positioned(
          left: 16,
          right: 80,
          top: 76,
          child: FadeSlideIn(
            offset: const Offset(0, -0.6),
            child: _HintPill(text: l10n?.event_SelectLocation_Hint ?? "Move the map to place the pin"),
          ),
        ),

        // Above the hint, so the result list covers it.
        Positioned(
          left: 16,
          right: 80,
          top: 16,
          child: FadeSlideIn(
            offset: const Offset(0, -0.6),
            child: PlaceSearchField(
              controller: _searchController,
              focusNode: _searchFocusNode,
              onSearch: _searchPlaces,
              onSelected: _onPlaceSelected,
              onCleared: () => widget.mapViewDataContainer.selectedPlace = null,
            ),
          ),
        ),

        Positioned(
          left: 20,
          right: 20,
          bottom: 20,
          child: FadeSlideIn(
            offset: const Offset(0, 0.8),
            child: _ConfirmButton(
              label: l10n?.event_SelectLocation_Confirm ?? "Confirm location",
              onPressed: () => onConfirmedLocationClicked(context),
            ),
          ),
        ),

        MapLocationPinWidget(LoggerService(),mapAnimations , widget.mapViewDataContainer),
      ]
    );
  }

  List<Marker> _getMarkers(){
    List<Marker> markers = widget.sportEventEngine.eventRepository.getOSMMarkers();

    return markers;
  }

  void onConfirmedLocationClicked(BuildContext context){
    mapAnimations.stop();
    _searchFocusNode.unfocus();
    // The point under the pin right now, also when the map was still gliding.
    widget.mapViewDataContainer.setMapPosition(mapController.camera.center);
    widget.onConfirmedLocationCallback(context);
  }

}

/// Pin whose tip sits at the centre of a 48×120 box (so centring the box
/// centres the tip), plus a small ground shadow under the tip.
class _CenterPin extends StatelessWidget {
  final bool lifted;

  static const double _pinWidth = 48;
  static const double _pinHeight = 60;

  const _CenterPin({required this.lifted});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _pinWidth,
      height: _pinHeight * 2,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Ground shadow at the tip; smaller and lighter while lifted.
          Positioned(
            left: 0,
            right: 0,
            top: _pinHeight - 3,
            child: Center(
              child: AnimatedContainer(
                duration: SportM8sMotion.fast,
                width: lifted ? 10 : 18,
                height: lifted ? 4 : 6,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: lifted ? 0.2 : 0.4),
                  borderRadius: const BorderRadius.all(Radius.elliptical(9, 3)),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            top: 0,
            width: _pinWidth,
            height: _pinHeight,
            child: AnimatedSlide(
              offset: Offset(0, lifted ? -0.22 : 0),
              duration: lifted ? SportM8sMotion.fast : SportM8sMotion.medium,
              curve: lifted ? Curves.easeOut : Curves.easeOutBack,
              child: Assets.illustrations.locationPin.svg(width: _pinWidth, height: _pinHeight),
            ),
          ),
        ],
      ),
    );
  }
}

class _HintPill extends StatelessWidget {
  final String text;

  const _HintPill({required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHigh,
        borderRadius: SportM8sRadius.pillAll,
        border: Border.all(color: colorScheme.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withValues(alpha: 0.35),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.pan_tool_alt_rounded, size: 18, color: colorScheme.primary),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfirmButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;

  const _ConfirmButton({required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: SportM8sRadius.mdAll,
        boxShadow: [
          BoxShadow(
            color: colorScheme.primary.withValues(alpha: 0.35),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: SizedBox(
        height: 56,
        child: FilledButton.icon(
          onPressed: onPressed,
          icon: const Icon(Icons.check_circle_rounded),
          label: Text(label),
          style: FilledButton.styleFrom(
            textStyle: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
      ),
    );
  }
}
