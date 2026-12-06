import 'package:flutter/material.dart';
import 'package:sportm8s/core/state_machine/state_instance_widget_type.dart';
import 'package:sportm8s/core/state_machine/state_machine_resolver.dart';

abstract class StateInstance{
  final List<StateInstance> _connections = [];
  final StateMachineResolver stateMachineResolver;

  StateInstance(this.stateMachineResolver);

  void onEntered(BuildContext context);
  void onExited(BuildContext context);

  void registerConnection(StateInstance stateInstance){
    _connections.add(stateInstance);
  }

  StateInstance? _tryGetStateInstance(Type stateType){
    if(_connections.any((x) => x.runtimeType == stateType)) {
      return _connections.where((x) => x.runtimeType == stateType).first;
    }
    else{
      return null;
    }
  }

  /// Pushes this state's screen and keeps the state machine in sync with the
  /// Navigator. However [route] gets popped (AppBar back, Android back button
  /// or gesture, or code), the machine moves to [returnTo] if this state is
  /// still the current one. Flows that leave the state themselves before
  /// popping (e.g. apply or delete) are not affected.
  void pushStateRoute(BuildContext context, Route<void> route, {required Type returnTo, VoidCallback? onPopped}){
    Navigator.of(context).push(route).then((_) {
      onPopped?.call();
      // The view that owns this state machine is gone: nothing left to sync.
      if(!context.mounted) return;
      stateMachineResolver.returnFromState(this, returnTo, context);
    });
  }

  StateConnectionResultValue goToState(Type stateType , BuildContext context){
    StateInstance? stateInstance = _tryGetStateInstance(stateType);
    if(stateInstance != null) {
      onExited(context);
      stateInstance.onEntered(context);
      return StateConnectionResultValue(true, stateInstance);
    }
    else{
      return StateConnectionResultValue(false, null);
    }
  }

  Widget getStateInstanceWidget(BuildContext context){
    return Center(
      child: Text("Error"),
    );
  }

  List<Widget> getStateInstanceWidgets(BuildContext context){
    return [Center(child: Text("SomeData"),)];
  }

  StateInstanceWidgetType stateInstanceWidgetType = StateInstanceWidgetType.None;
}

class StateConnectionResultValue{
  final bool connectionEstablished;
  final StateInstance? stateEntered;

  StateConnectionResultValue(this.connectionEstablished , this.stateEntered);
}