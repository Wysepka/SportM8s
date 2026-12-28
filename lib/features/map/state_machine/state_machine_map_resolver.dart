import 'package:flutter/cupertino.dart';
import 'package:sportm8s/features/map/domain/map_callbacks_container.dart';
import 'package:sportm8s/features/map/engine/sport_event_engine.dart';
import 'package:sportm8s/features/map/presentation/map_view_initializer.dart';
import 'package:sportm8s/features/map/presentation/map_side_view_controller.dart';
import 'package:sportm8s/features/map/state_machine/state_instance_map_create_event_screen.dart';
import 'package:sportm8s/features/map/state_machine/state_instance_map_create_event_select_point.dart';
import 'package:sportm8s/features/map/state_machine/state_instance_map_edit_event.dart';
import 'package:sportm8s/features/map/state_machine/state_instance_map_idle.dart';
import 'package:sportm8s/features/map/state_machine/state_instance_map_join_event.dart';
import 'package:sportm8s/core/state_machine/state_machine_resolver.dart';

class StateMachineMapResolver extends StateMachineResolver{

  final SportEventEngine sportEventEngine;
  final MapCallbacksContainer mapCallbacksContainer;
  final MapSideViewController mapSideViewController;
  final MapViewDataContainer mapInitializationDataResult;

  StateMachineMapResolver(this.sportEventEngine , this.mapCallbacksContainer , this.mapSideViewController , this.mapInitializationDataResult);

  @override
  void init(BuildContext context){
    StateInstanceMapIdle mapIdleState = StateInstanceMapIdle(this , mapInitializationDataResult);
    StateInstanceMapCreateEventSelectPoint selectPointState = StateInstanceMapCreateEventSelectPoint(this , mapSideViewController , mapInitializationDataResult , sportEventEngine);
    StateInstanceMapCreateEventScreen eventScreenState = StateInstanceMapCreateEventScreen(this ,sportEventEngine.sportService , mapCallbacksContainer.onCreateEventCallback , mapInitializationDataResult);
    StateInstanceMapJoinEvent mapJoinEvent = StateInstanceMapJoinEvent(this , mapCallbacksContainer.getCurrentMapEventData , sportEventEngine);
    StateInstanceMapEditEvent mapEditEvent = StateInstanceMapEditEvent(this, mapCallbacksContainer.getCurrentMapEventData, mapCallbacksContainer.onEditEventCallback , sportEventEngine);

    mapIdleState.registerConnection(selectPointState);
    mapIdleState.registerConnection(mapJoinEvent);
    mapIdleState.registerConnection(mapEditEvent);
    selectPointState.registerConnection(eventScreenState);
    eventScreenState.registerConnection(mapIdleState);

    //reverse
    selectPointState.registerConnection(mapIdleState);
    eventScreenState.registerConnection(selectPointState);
    mapJoinEvent.registerConnection(mapIdleState);
    mapEditEvent.registerConnection(mapIdleState);

    enterDefaultState(mapIdleState , context);
  }
}