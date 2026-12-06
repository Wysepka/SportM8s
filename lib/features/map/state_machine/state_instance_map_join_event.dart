import 'package:flutter/material.dart';
import 'package:sportm8s/features/events/domain/event_enums.dart';
import 'package:sportm8s/features/events/domain/event_utility.dart';
import 'package:sportm8s/features/events/presentation/join/map_join_event.dart';
import 'package:sportm8s/features/map/engine/sport_event_engine.dart';
import 'package:sportm8s/features/events/domain/map_event_data.dart';
import 'package:sportm8s/features/map/state_machine/state_instance_map_idle.dart';
import 'package:sportm8s/core/state_machine/state_instance.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

class StateInstanceMapJoinEvent extends StateInstance{
  final MapEventData Function() _getCurrentMapEventData;
  final SportEventEngine sportEventEngine;

  StateInstanceMapJoinEvent(super.stateMachineResolver , this._getCurrentMapEventData , this.sportEventEngine);

  @override
  void onEntered(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    MapEventData currentMapEventData = _getCurrentMapEventData();
    EventTimeDisplayType eventTimeDisplayType = EventUtility.eventTimeDisplayType(currentMapEventData, false);
    String appBarLabelLocValue = EventUtility.getEventTimeDisplayTitleLocValue(eventTimeDisplayType , l10n);
    if(context.mounted) {
      pushStateRoute(
        context,
        MaterialPageRoute(
            builder: (context) =>
                Scaffold(
                  appBar: AppBar(
                    title: Text(appBarLabelLocValue),
                  ),
                  body: SafeArea(
                      child: MapJoinEvent(currentMapEventData , sportEventEngine.sportService , onUserButtonRequest, sportEventEngine.eventRepository),
                  ),
                )
        ),
        returnTo: StateInstanceMapIdle,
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