import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:sportm8s/core/logger/logger_config.dart';
import 'package:sportm8s/core/logger/logger_service.dart';
import 'package:sportm8s/events/controllers/map_modify_event_controller.dart';
import 'package:sportm8s/map/models/map_event_data.dart';

class MapModifyEventValidator{

  final LoggerService loggerService;

  MapModifyEventValidator(this.loggerService);

  bool checkIfMissingSomeData(BuildContext context , MapModifyEventController controller){

    final l10n = AppLocalizations.of(context);

    if(!controller.eventNameSelected){
      _showMissingDataSnackbar( l10n?.event_Validation_EventNameEmpty ?? "Event Name not edited, Write Event Name." , context);
      return true;
    }

    if(!controller.eventDescriptionSelected){
      _showMissingDataSnackbar(l10n?.event_Validation_EventDescriptionEmpty ?? "Event Description not edited, Write Event Description" , context);
      return true;
    }

    if(!controller.sportEventTypeSelected){
      _showMissingDataSnackbar(l10n?.event_Validation_EventTypeEmpty ?? "Event Type not selected. Choose activity type", context);
      return true;
    }

    if(!controller.maxParticipantsSelected){
      _showMissingDataSnackbar(l10n?.event_Validation_MaxParticipantsEmpty ?? "Max Participants not selected , choose how many Sport M8s can join", context);
      return true;
    }

    if(!controller.eventDataSelected){
      _showMissingDataSnackbar(l10n?.event_Validation_EventStartDateEmpty ?? "Event Date not selected. Select Date of this activity" , context);
      return true;
    }

    if(!controller.eventTimeSelected){
      _showMissingDataSnackbar(l10n?.event_Validation_EventTimeEmpty ?? "Event Time not selected. Select time of this Activity" , context);
      return true;
    }

    return false;
  }

  void _showMissingDataSnackbar(String info , BuildContext context){
    if(context.mounted){
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(info)));
    }
  }

  void validateMaxParticipantsValue(String? fieldValue , MapModifyEventController controller , MapEventData? mapEventData){
    if(fieldValue == null){
      controller.maxParticipantsSelected = false;
      return;
    }
    int? intValue = int.tryParse(fieldValue!);
    if(intValue == null){
      loggerService.log.e("Could not parse: ${fieldValue} as MaxParticipants number");
      controller.maxParticipantsSelected = false;
      return;
    }
    if(mapEventData != null){
      if(mapEventData.capacity.currentParticipants > intValue){
        intValue = mapEventData.capacity.currentParticipants;
      }
    }
    controller.maxParticipantsValue = intValue;
    controller.maxParticipantsSelected = true;
  }
}