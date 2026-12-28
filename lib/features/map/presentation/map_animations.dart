import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:sportm8s/features/map/presentation/map_view_initializer.dart';

class MapAnimations {
  final MapController mapController;
  final TickerProvider vsync;
  final MapViewDataContainer mapViewDataContainer;

  late final AnimationController _animationController;

  LatLng? _startCenter;
  LatLng? _targetCenter;
  double? _startZoom;
  double? _targetZoom;
  Curve _curve = Curves.easeInOut;

  MapAnimations({
    required this.mapController,
    required this.vsync,
    required this.mapViewDataContainer,
    Duration duration = const Duration(milliseconds: 800),
  }) {
    _animationController = AnimationController(
      vsync: vsync,
      duration: duration,
    );

    _animationController.addListener(_onTick);
  }

  void animateTo({
    required LatLng destination,
    required double zoom,
    Curve curve = Curves.easeInOut,
  }) {
    final camera = mapController.camera;

    _startCenter = camera.center;
    _targetCenter = destination;
    _startZoom = camera.zoom;
    _targetZoom = zoom;

    _curve = curve;

    _animationController.forward(from: 0);
  }

  bool get isAnimating => _animationController.isAnimating;

  /// Leaves the map where it is, e.g. when the user starts dragging it.
  void stop() => _animationController.stop();

  void _onTick() {
    _onTickWithValue(_curve.transform(_animationController.value));
  }

  void _onTickWithValue(double t) {
    if (_startCenter == null ||
        _targetCenter == null ||
        _startZoom == null ||
        _targetZoom == null) {
      return;
    }

    final lat = lerpDouble(
      _startCenter!.latitude,
      _targetCenter!.latitude,
      t,
    )!;

    final lng = lerpDouble(
      _startCenter!.longitude,
      _targetCenter!.longitude,
      t,
    )!;

    final zoom = lerpDouble(_startZoom!, _targetZoom!, t)!;
    final latLng = LatLng(lat, lng);
    mapController.move(latLng, zoom);

    mapViewDataContainer.setMapPosition(latLng);
    mapViewDataContainer.setMapZoom(zoom);
  }

  void dispose() {
    _animationController.dispose();
  }
}