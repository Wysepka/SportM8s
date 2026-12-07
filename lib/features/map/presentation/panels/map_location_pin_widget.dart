import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:latlong2/latlong.dart';
import 'package:sportm8s/core/logging/logger_service.dart';
import 'package:sportm8s/core/location/location_utility.dart';
import 'package:sportm8s/shared/animations/pressable_scale.dart';
import 'package:sportm8s/shared/theme/sportm8s_tokens.dart';
import 'package:sportm8s/features/map/presentation/map_animations.dart';
import 'package:sportm8s/features/map/presentation/map_view_initializer.dart';

/// "Go to my location" button in the map's top-right corner. Shows a small
/// spinner while the position is being fetched. Returns a Positioned, so it
/// must be a direct child of the map's Stack.
class MapLocationPinWidget extends StatefulWidget{
  final LoggerService loggerService;
  final MapAnimations mapAnimations;
  final MapViewDataContainer mapViewDataContainer;

  const MapLocationPinWidget(this.loggerService, this.mapAnimations,this.mapViewDataContainer, {super.key});

  @override
  State<MapLocationPinWidget> createState() => _MapLocationPinWidgetState();
}

class _MapLocationPinWidgetState extends State<MapLocationPinWidget> {
  bool _isLocating = false;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Positioned(
      right: 16,
      top: 16,
      child: Tooltip(
        message: AppLocalizations.of(context)?.map_MyLocation ?? 'My location',
        child: PressableScale(
          onTap: _isLocating ? null : _lerpMapToCurrentUserLocation,
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHigh,
              borderRadius: SportM8sRadius.mdAll,
              border: Border.all(color: colorScheme.outlineVariant),
              boxShadow: [
                BoxShadow(
                  color: colorScheme.shadow.withValues(alpha: 0.35),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: AnimatedSwitcher(
              duration: SportM8sMotion.fast,
              child: _isLocating
                  ? const SizedBox(
                      key: ValueKey('locating'),
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                  : Icon(
                      Icons.my_location_rounded,
                      key: const ValueKey('idle'),
                      color: colorScheme.primary,
                      size: 24,
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _lerpMapToCurrentUserLocation() async {
    setState(() => _isLocating = true);
    try {
      LatLng currentPos = await LocationUtility.loadCurrentUserLocation(widget.loggerService);
      if (!mounted) return;
      widget.mapAnimations.animateTo(destination: currentPos, zoom: 16);
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }
}
