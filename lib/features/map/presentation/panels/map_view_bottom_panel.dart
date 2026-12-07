import 'package:flutter/material.dart';
import 'package:sportm8s/features/map/presentation/panels/map_view_bottom_panel_controller.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:sportm8s/features/map/domain/map_enums.dart';
import 'package:sportm8s/shared/animations/fade_slide_in.dart';
import 'package:sportm8s/shared/theme/sportm8s_tokens.dart';
import 'package:sportm8s/shared/widgets/blocking_overlay.dart';

/// Overlay at the bottom of the map: the "Create event" pill, or a loading
/// overlay. Must be a direct child of the map's Stack (returns Positioned).
class MapViewBottomPanel extends StatefulWidget{

  final MapViewBottomPanelController controller;
  final void Function() onCreateEventEvent;

  const MapViewBottomPanel(this.controller, this.onCreateEventEvent, {super.key});

  @override
  State<StatefulWidget> createState() => _MapViewBottomPanel();

}

class _MapViewBottomPanel extends State<MapViewBottomPanel>{

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onControllerChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant MapViewBottomPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if(oldWidget.controller != widget.controller){
      oldWidget.controller.removeListener(_onControllerChanged);
      widget.controller.addListener(_onControllerChanged);
    }
  }

  void _onControllerChanged(){
    if(!mounted){return;}

    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    switch (widget.controller.bottomPanelType) {
      case MapViewBottomPanelType.Invalid:
        return Positioned.fill(
          child: BlockingOverlay(visible: true, message: l10n?.loading ?? "Loading..."),
        );
      case MapViewBottomPanelType.CreatingEvent:
        return Positioned(
          left: 16,
          right: 16,
          bottom: 20,
          child: Center(
            child: FadeSlideIn(
              offset: const Offset(0, 0.8),
              child: _CreateEventButton(
                label: l10n?.event_Title_CreateEvent ?? "Create Event",
                onPressed: widget.onCreateEventEvent,
              ),
            ),
          ),
        );
      case MapViewBottomPanelType.JoiningEvent:
        return const SizedBox.shrink();
    }
  }
}

/// Orange pill with a soft glow, floating above the map.
class _CreateEventButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;

  const _CreateEventButton({required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: SportM8sRadius.pillAll,
        boxShadow: [
          BoxShadow(
            color: colorScheme.primary.withValues(alpha: 0.35),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: colorScheme.shadow.withValues(alpha: 0.4),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: FilledButton.icon(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 16),
          textStyle: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        icon: const Icon(Icons.add_rounded, size: 24),
        label: Text(label),
      ),
    );
  }
}
