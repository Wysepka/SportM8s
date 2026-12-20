import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:sportm8s/core/state_machine/state_instance_widget_type.dart';
import 'package:sportm8s/features/map/domain/map_enums.dart';
import 'package:sportm8s/features/events/presentation/create/map_select_event_position.dart';
import 'package:sportm8s/features/map/engine/sport_event_engine.dart';
import 'package:sportm8s/features/map/presentation/map_view_initializer.dart';
import 'package:sportm8s/features/map/presentation/map_side_view_controller.dart';
import 'package:sportm8s/features/map/state_machine/state_instance_map_create_event_screen.dart';
import 'package:sportm8s/features/map/state_machine/state_instance_map_idle.dart';
import 'package:sportm8s/core/state_machine/state_instance.dart';

class StateInstanceMapCreateEventSelectPoint extends StateInstance{

  final MapSideViewController mapSideViewController;
  final MapViewDataContainer mapInitializationDataResult;
  final SportEventEngine sportEventEngine;

  bool isViewOpened = false;

  StateInstanceMapCreateEventSelectPoint(super.stateMachineResolver , this.mapSideViewController , this.mapInitializationDataResult , this.sportEventEngine);

  @override
  void onEntered(BuildContext context) {
    mapSideViewController.setMapScreenType(MapScreenType.MapSelectEventPosition);
    // Re-entered from the Create Event screen: this route is still open below it.
    if(isViewOpened){
      return;
    }
    if(context.mounted) {
      isViewOpened = true;
      pushStateRoute(
        context,
        MaterialPageRoute(
            builder: (context) =>
                Scaffold(
                  appBar: AppBar(
                    title: Text(AppLocalizations.of(context)?.event_SelectLocation_Title ?? "Event location"),
                  ),
                  body: SafeArea(
                    child: MapSelectEventPosition(mapInitializationDataResult , sportEventEngine , goToNextState),
                  ),
                )
        ),
        returnTo: StateInstanceMapIdle,
        onPopped: () => isViewOpened = false,
      );
    }
  }

  @override
  void onExited(BuildContext context) {
    mapSideViewController.setMapScreenType(MapScreenType.MapSideView);
  }

  final StateInstanceWidgetType _stateInstanceWidgetType = StateInstanceWidgetType.None;

  @override
  StateInstanceWidgetType get stateInstanceWidgetType => _stateInstanceWidgetType;


  void goToNextState(BuildContext context){
    stateMachineResolver.goToState(StateInstanceMapCreateEventScreen , context);
  }

}