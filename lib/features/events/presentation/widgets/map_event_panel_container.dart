import 'package:flutter/material.dart';

/// Body of the Join / Create / Edit event screens.
///
/// These screens are full pages under an AppBar, so the content (hero header,
/// section cards) brings its own decoration; this only gives a consistent
/// background and clips scrolling content under the AppBar edge.
class MapEventPanelContainer extends StatelessWidget{
  final Widget child;

  const MapEventPanelContainer({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: ClipRect(child: child),
    );
  }
}
