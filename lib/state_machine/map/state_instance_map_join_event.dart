import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:sportm8s/core/enums/enums_container.dart';
import 'package:sportm8s/core/utility/event_utility.dart';
import 'package:sportm8s/events/map_join_event.dart';
import 'package:sportm8s/map/engine/sport_event_engine.dart';
import 'package:sportm8s/map/models/map_event_data.dart';
import 'package:sportm8s/state_machine/map/state_instance_map_idle.dart';
import 'package:sportm8s/state_machine/state_instance.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

class StateInstanceMapJoinEvent extends StateInstance{
  final void Function(MapEventData mapEventData) onJoinEventCallback;
  final MapEventData Function() _getCurrentMapEventData;
  final SportEventEngine sportEventEngine;

  StateInstanceMapJoinEvent(super.stateMachineResolver , this.onJoinEventCallback , this._getCurrentMapEventData , this.sportEventEngine);

  @override
  void onEntered(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    MapEventData currentMapEventData = _getCurrentMapEventData();
    bool isEventPastDate = EventUtility.isEventPastDate(currentMapEventData);
    EventTimeDisplayType eventTimeDisplayType = EventUtility.eventTimeDisplayType(currentMapEventData, false);
    String appBarLabelLocValue = EventUtility.getEventTimeDisplayTitleLocValue(eventTimeDisplayType , l10n);
    if(context.mounted) {
      Navigator.of(context).push(
          MaterialPageRoute(
              builder: (context) =>
                  Scaffold(
                    appBar: AppBar(
                      title: Text(appBarLabelLocValue),
                      leading: IconButton(
                          onPressed: (){
                            Navigator.of(context).pop();
                            stateMachineResolver.goToState(StateInstanceMapIdle, context);
                          },
                          icon: Icon(Icons.arrow_back)
                      ),
                    ),
                    body: SafeArea(
                        //child: _getMapCreateEventScreen(_getCurrentMapEventData()),
                        child: MapJoinEvent(_getCurrentMapEventData() , sportEventEngine.sportService , onUserButtonRequest, sportEventEngine.eventRepository),
                    ),
                  )
          )
      );
    }
  }

  Future<void> onUserButtonRequest(UserEventRequestType userEventRequestType) async {
    await sportEventEngine.update(force: true);
  }


  @override
  void onExited(BuildContext context) {

  }

}