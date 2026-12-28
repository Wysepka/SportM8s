import 'package:flutter/material.dart';
import 'package:sportm8s/shared/theme/sportm8s_tokens.dart';

/// Map data copyright in the map's bottom-left corner; opens the credits
/// screen. Returns a Positioned, so it must be a direct child of the map's
/// Stack.
class MapAttributionLabel extends StatelessWidget {
  const MapAttributionLabel({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Positioned(
      left: 4,
      bottom: 2,
      child: GestureDetector(
        onTap: () => Navigator.of(context).pushNamed('/credits'),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
          decoration: BoxDecoration(
            color: colorScheme.surface.withValues(alpha: 0.7),
            borderRadius: SportM8sRadius.smAll,
          ),
          child: Text(
            '© OpenMapTiles © OpenStreetMap',
            style: TextStyle(fontSize: 10, color: colorScheme.onSurface.withValues(alpha: 0.8)),
          ),
        ),
      ),
    );
  }
}
