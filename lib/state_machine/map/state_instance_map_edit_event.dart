import 'package:flutter/material.dart';
import 'package:flutter/src/widgets/framework.dart';
import 'package:sportm8s/core/enums/enums_container.dart';
import 'package:sportm8s/events/map_edit_event.dart';
import 'package:sportm8s/map/engine/sport_event_engine.dart';
import 'package:sportm8s/map/models/map_event_data.dart';
import 'package:sportm8s/state_machine/map/state_instance_map_idle.dart';
import 'package:sportm8s/state_machine/state_instance.dart';

class StateInstanceMapEditEvent extends StateInstance{
  final MapEventData Function() _getMapEventData;
  final Future<void> Function(MapEventData) onEditEventCallback;
  final SportEventEngine sportEventEngine;

  StateInstanceMapEditEvent(super.stateMachineResolver , this._getMapEventData , this.onEditEventCallback, this.sportEventEngine);

  @override
  void onEntered(BuildContext context) {
    if(context.mounted) {
      Navigator.of(context).push(
          MaterialPageRoute(
              builder: (context) =>
                  Scaffold(
                    appBar: AppBar(
                      title: Text("Edit Event"),
                      leading: IconButton(
                          onPressed: (){
                            Navigator.of(context).pop();
                            stateMachineResolver.goToState(StateInstanceMapIdle, context);
                          },
                          icon: Icon(Icons.arrow_back)
                      ),
                    ),
                    body: SafeArea(
                      child: MapEditEvent(mapEventData:  _getMapEventData() , onEditEvent: onEditEventCallback,onDeletedEvent: onDeletedEvent),
                    ),
                  )
          )
      );
    }
  }


  @override
  void onExited(BuildContext context) {

  }

  void onDeletedEvent(BuildContext context){
    stateMachineResolver.goToState(StateInstanceMapIdle, context);
    Navigator.of(context).pop();
    sportEventEngine.update();
  }

  
}