import 'package:flutter/material.dart';
import 'package:sportm8s/core/extensions/date_time_formatting.dart';
import 'package:sportm8s/features/events/domain/event_utility.dart';
import 'package:sportm8s/features/events/domain/map_event_data.dart';
import 'package:sportm8s/features/events/presentation/sport_utility.dart';
import 'package:sportm8s/features/events/presentation/widgets/sport_badge.dart';
import 'package:sportm8s/features/map/domain/map_enums.dart';
import 'package:sportm8s/features/map/domain/map_marker_rect.dart';
import 'package:sportm8s/features/map/presentation/map_side_view_controller.dart';
import 'package:sportm8s/features/map/presentation/markers/map_icon_controller.dart';
import 'package:sportm8s/shared/animations/pressable_scale.dart';
import 'package:sportm8s/shared/l10n/relative_day_label.dart';
import 'package:sportm8s/shared/theme/sportm8s_theme.dart';
import 'package:sportm8s/shared/theme/sportm8s_tokens.dart';

/// Map marker for one sport event, drawn as a pin:
///
///   ╭──────────────────────╮
///   │ Sunday match   7/10  │   label (hidden when it collides with another)
///   │ Today · 18:00        │
///   ╰──────────────────────╯
///            (⚽)              sport badge
///             ▼               pointer, its tip is the event position
///
/// The marker box is anchored above the point (see MapSportEventData), and the
/// content is bottom-aligned inside it.
class MapIcon extends StatefulWidget{

  /// Size of the marker box (see MapSportEventData). Content is bottom-aligned
  /// inside it; the rest is transparent and not hit-testable.
  static const double boxWidth = 170;
  static const double boxHeight = 150;

  final double Function() zoomMultiplierFunc;
  final MapIconController controller;
  final MapEventData mapEventData;
  final MapSideViewController mapSideViewController;

  final void Function(MapMarkerRect mapMarkerRect)? onPanelGeometryChanged;
  final void Function(MapEventData mapEventData) onMapIconClicked;

  const MapIcon(this.zoomMultiplierFunc,this.onPanelGeometryChanged, this.onMapIconClicked , this.controller, this.mapEventData , this.mapSideViewController, {super.key});

  @override
  State<StatefulWidget> createState() => _MapIcon();
}

class _MapIcon extends State<MapIcon>{

  /// The label: its on-screen rect is what the collision check uses.
  final GlobalKey _textContainerKey = GlobalKey();

  MapIconController get mapIconController => widget.controller;

  @override
  void initState() {
    super.initState();
    mapIconController.addListener(_onControllerChanged);
    widget.mapSideViewController.addListener(_onControllerChanged);
    widget.mapEventData.registerToDataChange(_onEventDataChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => measurePanel());
  }

  @override
  void didUpdateWidget(covariant MapIcon oldWidget) {
    super.didUpdateWidget(oldWidget);

    if(oldWidget.controller != widget.controller){
      oldWidget.controller.removeListener(_onControllerChanged);
      widget.controller.addListener(_onControllerChanged);
    }

    if(oldWidget.mapSideViewController != widget.mapSideViewController){
      oldWidget.mapSideViewController.removeListener(_onControllerChanged);
      widget.mapSideViewController.addListener(_onControllerChanged);
    }

    if(oldWidget.mapEventData != widget.mapEventData){
      oldWidget.mapEventData.unregisterToDataChange(_onEventDataChanged);
      widget.mapEventData.registerToDataChange(_onEventDataChanged);
    }

    WidgetsBinding.instance.addPostFrameCallback((_) => measurePanel());
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    widget.mapSideViewController.removeListener(_onControllerChanged);
    widget.mapEventData.unregisterToDataChange(_onEventDataChanged);
    super.dispose();
  }

  void _onControllerChanged()
  {
    if(!mounted){return;}

    setState(() {});

    WidgetsBinding.instance.addPostFrameCallback((_) => measurePanel());
  }

  /// Name / time / participants changed on the server (poll update).
  void _onEventDataChanged() {
    _onControllerChanged();
  }

  @override
  Widget build(BuildContext context) {
    final zoom = widget.zoomMultiplierFunc();
    final mapEventData = widget.mapEventData;
    final isPast = EventUtility.isEventPastDate(mapEventData);
    final hideLabel = mapIconController.isColliding ||
        widget.mapSideViewController.mapScreenType == MapScreenType.MapSelectEventPosition;
    final sportColor = SportEventUtils.getSportEventColor(mapEventData.sportEventType);

    return Align(
      alignment: Alignment.bottomCenter,
      child: Opacity(
        // Past events stay visible but step back.
        opacity: isPast ? 0.55 : 1,
        child: PressableScale(
          onTap: () => widget.onMapIconClicked(widget.mapEventData),
          pressedScale: 0.92,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // LABEL — only opacity is animated: a transform would change the
              // measured rect and could make the collision check flip-flop.
              IgnorePointer(
                ignoring: hideLabel,
                child: AnimatedOpacity(
                  opacity: hideLabel ? 0 : 1,
                  duration: SportM8sMotion.fast,
                  curve: SportM8sMotion.standard,
                  child: _MarkerLabel(
                    key: _textContainerKey,
                    mapEventData: mapEventData,
                    zoom: zoom,
                    sportColor: sportColor,
                  ),
                ),
              ),
              SizedBox(height: 4 * zoom),
              // BADGE + POINTER — pops in when the marker first appears.
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: SportM8sMotion.slow,
                curve: Curves.easeOutBack,
                builder: (context, value, child) => Transform.scale(
                  scale: value,
                  alignment: Alignment.bottomCenter,
                  child: child,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SportBadge(sportType: mapEventData.sportEventType, size: 44 * zoom),
                    CustomPaint(
                      size: Size(12 * zoom, 8 * zoom),
                      painter: _PointerPainter(sportColor),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void measurePanel() {
    final ctx = _textContainerKey.currentContext;
    if (ctx == null) return;

    final renderBox = ctx.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.hasSize) return;

    final size = renderBox.size;
    final topLeft = renderBox.localToGlobal(Offset.zero);

    // Rect in GLOBAL SCREEN COORDINATES
    final rect = Rect.fromLTWH(
      topLeft.dx,
      topLeft.dy,
      size.width,
      size.height,
    );

    // callback to parent
    widget.onPanelGeometryChanged!.call(MapMarkerRect(widget.mapEventData.eventID, rect , widget));
  }
}

/// Dark rounded pill: name + participants count, and "Today · 18:00".
class _MarkerLabel extends StatelessWidget {
  final MapEventData mapEventData;
  final double zoom;
  final Color sportColor;

  const _MarkerLabel({
    super.key,
    required this.mapEventData,
    required this.zoom,
    required this.sportColor,
  });

  @override
  Widget build(BuildContext context) {
    final capacity = mapEventData.capacity;
    final isFull = capacity.maxParticipants > 0 && capacity.currentParticipants >= capacity.maxParticipants;
    final countColor = isFull ? SportM8sColors.warning : SportM8sColors.textPrimary;

    return Container(
      constraints: const BoxConstraints(maxWidth: 160),
      padding: EdgeInsets.fromLTRB(10 * zoom, 6 * zoom, 8 * zoom, 6 * zoom),
      decoration: BoxDecoration(
        color: SportM8sColors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12 * zoom),
        border: Border.all(color: sportColor.withValues(alpha: 0.75), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 8 * zoom,
            offset: Offset(0, 3 * zoom),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  mapEventData.eventName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: SportM8sColors.textPrimary,
                    fontSize: 12.5 * zoom,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
              ),
              SizedBox(width: 6 * zoom),
              Icon(Icons.group_rounded, size: 13 * zoom, color: countColor),
              SizedBox(width: 2 * zoom),
              Text(
                '${capacity.currentParticipants}/${capacity.maxParticipants}',
                style: TextStyle(
                  color: countColor,
                  fontSize: 11 * zoom,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                ),
              ),
            ],
          ),
          SizedBox(height: 2 * zoom),
          Text(
            '${relativeDayLabel(context, mapEventData.eventStartDate)} · ${mapEventData.eventDuration.to24h()}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: SportM8sColors.textSecondary,
              fontSize: 10.5 * zoom,
              fontWeight: FontWeight.w500,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

/// Small downward triangle under the badge; its tip marks the exact position.
class _PointerPainter extends CustomPainter {
  final Color color;

  const _PointerPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _PointerPainter oldDelegate) => oldDelegate.color != color;
}
