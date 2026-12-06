import 'package:flutter/material.dart';
import 'package:sportm8s/features/events/domain/event_enums.dart';
import 'package:sportm8s/features/map/domain/map_enums.dart';
import 'package:sportm8s/core/extensions/date_time_formatting.dart';
import 'package:sportm8s/features/events/domain/event_utility.dart';
import 'package:sportm8s/features/events/presentation/sport_utility.dart';
import 'package:sportm8s/features/map/presentation/map_side_view_controller.dart';
import 'package:sportm8s/features/events/domain/map_event_data.dart';
import 'package:sportm8s/features/map/presentation/markers/marker_info_row.dart';
import 'package:sportm8s/features/map/domain/map_marker_rect.dart';

import 'package:sportm8s/features/map/presentation/markers/map_icon_controller.dart';

class MapIcon extends StatefulWidget{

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

  final GlobalKey _textContainerKey = GlobalKey();

  MapIconController get mapIconController => widget.controller;

  @override
  void initState() {
    // TODO: implement didChangeDependencies
    super.initState();
    mapIconController.addListener(_onControllerChanged);
    widget.mapSideViewController.addListener(_onControllerChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => measurePanel());
  }

  @override
  void didUpdateWidget(covariant MapIcon oldWidget) {
    // TODO: implement didUpdateWidget
    super.didUpdateWidget(oldWidget);

    if(oldWidget.controller != widget.controller){
      oldWidget.controller.removeListener(_onControllerChanged);
      widget.controller.addListener(_onControllerChanged);
    }

    if(oldWidget.mapSideViewController != widget.mapSideViewController){
      oldWidget.mapSideViewController.removeListener(_onControllerChanged);
      widget.mapSideViewController.addListener(_onControllerChanged);
    }

    WidgetsBinding.instance.addPostFrameCallback((_) => measurePanel());
  }

  @override
  Widget build(BuildContext context) {
      return _getMarkerChildSportEventV2(widget.zoomMultiplierFunc , context);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    widget.mapSideViewController.removeListener(_onControllerChanged);
    super.dispose();
  }

  void _onControllerChanged()
  {
    if(!mounted){return;}

    setState(() {

    });

    WidgetsBinding.instance.addPostFrameCallback((_) => measurePanel());
  }

  Widget _getMarkerChildSportEventV2(double Function() getZoomMultiplier , BuildContext context) {
    final zoom = getZoomMultiplier();
    final double sportIconSize = 60 * zoom;
    final sportType = widget.mapEventData.sportEventType;
    MapEventData mapEventData = widget.mapEventData;

    final Image sportEventAssetImage =
    SportEventUtils.getTransparentIconBasedOnSportEventType(
      sportType,
      sportIconSize,
      sportIconSize,
    );

    return GestureDetector(
      onTap: () => widget.onMapIconClicked(widget.mapEventData),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // TOP ICON
          SizedBox(
            width: sportIconSize,
            height: sportIconSize,
            child: sportEventAssetImage,
          ),

          SizedBox(height: 4 * zoom),

          // PANEL
          IgnorePointer(
            ignoring: mapIconController.isColliding || widget.mapSideViewController.mapScreenType == MapScreenType.MapSelectEventPosition,
            child: Opacity(
              opacity: (mapIconController.isColliding || widget.mapSideViewController.mapScreenType == MapScreenType.MapSelectEventPosition) ? 0 : 1,
              child: Container(
                key: _textContainerKey,
                padding: EdgeInsets.all(6 * zoom),
                constraints: const BoxConstraints(
                  minWidth: 120,
                  maxWidth: 180,   // good for marker, not too wide
                  minHeight: 80,
                  maxHeight: 260,  // keep it reasonable on map
                ),
                decoration: BoxDecoration(
                  color: SportEventUtils.getSportEventBackgroundColor(type: sportType),
                  borderRadius: BorderRadius.circular(10 * zoom),
                  border: Border.all(
                    color: SportEventUtils.getSportEventColor(sportType),
                    width: 3 * zoom,
                  ),
                  boxShadow: [
                    BoxShadow(
                      blurRadius: 4 * zoom,
                      offset: Offset(0, 2 * zoom),
                      color: Colors.black.withValues(alpha: 0.2),
                    ),
                  ],
                ),
                child: DefaultTextStyle(
                  style: TextStyle(
                    fontSize: 12 * zoom,
                    color: Colors.black,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // EVENT NAME (title)
                      MarkerInfoRow(
                        zoom: zoom,
                        icon: EventUtility.getEventIconBasedOnEventParam(
                          EventParamType.EventName,
                          18,
                          18,
                        ),
                        text: mapEventData.eventName,
                        maxLines: 1,
                        isTitle: true,
                      ),

                      SizedBox(height: 2 * zoom),

                      // DESCRIPTION
                      MarkerInfoRow(
                        zoom: zoom,
                        icon: EventUtility.getEventIconBasedOnEventParam(
                          EventParamType.EventDescription,
                          18,
                          18,
                        ),
                        text: mapEventData.eventDescription,
                        maxLines: 2, // description can be a bit longer
                      ),

                      SizedBox(height: 2 * zoom),

                      // PARTICIPANTS
                      MarkerInfoRow(
                        zoom: zoom,
                        icon: EventUtility.getEventIconBasedOnEventParam(
                          EventParamType.EventParticipants,
                          18,
                          18,
                        ),
                        text:
                        '${mapEventData.capacity.currentParticipants}/${mapEventData.capacity.maxParticipants}',
                        maxLines: 1,
                      ),

                      SizedBox(height: 2 * zoom),

                      // SPORT TYPE
                      MarkerInfoRow(
                        zoom: zoom,
                        icon: SportEventUtils.getTransparentIconBasedOnSportEventType(
                          sportType,
                          18,
                          18,
                        ),
                        text: SportEventUtils
                            .getSportNameLocalisedBasedOnSportEventType(sportType),
                        maxLines: 1,
                      ),

                      SizedBox(height: 2 * zoom),

                      MarkerInfoRow(
                        zoom: zoom,
                        icon: EventUtility.getEventIconBasedOnEventParam(
                            EventParamType.EventDate,
                            18,
                            18
                        ),
                        text: mapEventData.eventStartDate.toDate(),
                        maxLines: 1,
                      ),

                      SizedBox(height: 2 * zoom),

                      MarkerInfoRow(
                        zoom: zoom,
                        icon: EventUtility.getEventIconBasedOnEventParam(
                            EventParamType.EventTime,
                            18,
                            18
                        ),
                        text: mapEventData.eventDuration.to24h(),
                        maxLines: 1,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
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