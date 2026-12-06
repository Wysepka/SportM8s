import 'package:flutter/material.dart';
import 'package:sportm8s/core/logging/logger_service.dart';
import 'package:sportm8s/core/state_machine/state_instance.dart';

class StateMachineResolver{
  final LoggerService _logger = LoggerService();
  late StateInstance currentState;

  StateMachineResolver();

  void goToState(Type stateType , BuildContext context){
    var connectionResult = currentState.goToState(stateType , context);
    if(connectionResult.connectionEstablished){
      currentState = connectionResult.stateEntered!;
    }
    else{
      _logger.warning("No transition from ${currentState.runtimeType} to $stateType, ignored");
    }
  }

  /// Moves from [state] to [returnTo], but only if [state] is still current.
  /// Used when a state's route is popped.
  void returnFromState(StateInstance state, Type returnTo, BuildContext context){
    if(!identical(currentState, state)) return;
    goToState(returnTo, context);
  }

  void init(BuildContext context){}

  void enterDefaultState(StateInstance defaultState , BuildContext context){
    currentState = defaultState;
    currentState.onEntered(context);
  }

  bool isCurrentStateActive(Type stateType) => currentState.runtimeType == stateType;
}