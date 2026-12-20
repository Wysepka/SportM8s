import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:sportm8s/features/events/presentation/edit/map_edit_event.dart';
import 'package:sportm8s/features/map/engine/sport_event_engine.dart';
import 'package:sportm8s/features/events/domain/map_event_data.dart';
import 'package:sportm8s/features/map/state_machine/state_instance_map_idle.dart';
import 'package:sportm8s/core/state_machine/state_instance.dart';

class StateInstanceMapEditEvent extends StateInstance{
  final MapEventData Function() _getMapEventData;
  final Future<void> Function(MapEventData) onEditEventCallback;
  final SportEventEngine sportEventEngine;

  StateInstanceMapEditEvent(super.stateMachineResolver , this._getMapEventData , this.onEditEventCallback, this.sportEventEngine);

  @override
  void onEntered(BuildContext context) {
    if(context.mounted) {
      pushStateRoute(
        context,
        MaterialPageRoute(
            builder: (context) =>
                Scaffold(
                  appBar: AppBar(
                    title: Text(AppLocalizations.of(context)?.map_Event_EventScreenTitle_ModifyEvent ?? "Modify Event"),
                  ),
                  body: SafeArea(
                    child: MapEditEvent(mapEventData:  _getMapEventData() , onEditEvent: onEditEventCallback,onDeletedEvent: onDeletedEvent),
                  ),
                )
        ),
        returnTo: StateInstanceMapIdle,
      );
    }
  }


  @override
  void onExited(BuildContext context) {

  }

  void onDeletedEvent(BuildContext context){
    // Popping the route returns the state machine to Idle (see pushStateRoute).
    Navigator.of(context).pop();
    sportEventEngine.update();
  }

  
}