import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:sportm8s/features/events/presentation/create/map_create_event.dart';
import 'package:sportm8s/features/events/domain/map_event_data.dart';
import 'package:sportm8s/features/events/data/events_api.dart';
import 'package:sportm8s/features/map/presentation/map_view_initializer.dart';
import 'package:sportm8s/features/map/state_machine/state_instance_map_create_event_select_point.dart';
import 'package:sportm8s/features/map/state_machine/state_instance_map_idle.dart';
import 'package:sportm8s/core/state_machine/state_instance.dart';

class StateInstanceMapCreateEventScreen extends StateInstance{
  final EventsApi _serverSportService;
  final void Function(MapEventData) _onApplyCallback;
  final MapViewDataContainer _mapViewDataContainer;

  StateInstanceMapCreateEventScreen(super.stateMachineResolver , this._serverSportService , this._onApplyCallback , this._mapViewDataContainer);

  @override
  void onEntered(BuildContext context) {
    final position = _mapViewDataContainer.position;
    final selectedPlaceName = _mapViewDataContainer.selectedPlaceName;
    if(context.mounted) {
      pushStateRoute(
        context,
        MaterialPageRoute(
            builder: (context) =>
                Scaffold(
                  appBar: AppBar(
                    title: Text(AppLocalizations.of(context)?.event_Title_CreateEvent ?? "Create Event"),
                  ),
                  body: SafeArea(
                      child: MapCreateEventPanel(
                        _onApplyClicked,
                        _serverSportService,
                        position: position,
                        selectedPlaceName: selectedPlaceName,
                      ),
                  ),
                )
        ),
        returnTo: StateInstanceMapCreateEventSelectPoint,
      );
    }
  }

  @override
  void onExited(BuildContext context) {

  }

  void _onApplyClicked(MapEventData mapEventData , BuildContext context){
    // Leave the flow before popping, so the two route pops below are not
    // treated as "back" (which would step back through Select Point).
    stateMachineResolver.goToState(StateInstanceMapIdle, context);
    _onApplyCallback(mapEventData);

    final navigator = Navigator.of(context);
    navigator.pop(); // Create Event screen
    navigator.pop(); // Select Event Location screen
  }

}