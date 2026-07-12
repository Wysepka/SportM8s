import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:logger/logger.dart';
import 'package:sportm8s/bloc/calendar_sorter/calendar_query_container_bloc.dart';
import 'package:sportm8s/calendar/widgets/calendar_events_browser.dart';
import 'package:sportm8s/calendar/widgets/calendar_events_sorter.dart';
import 'package:sportm8s/calendar/widgets/calendar_events_tile.dart';
import 'package:sportm8s/calendar/widgets/calendar_top_bar.dart';
import 'package:sportm8s/calendar/widgets/calendar_week_bar.dart';
import 'package:sportm8s/core/enums/enums_container.dart';
import 'package:sportm8s/core/logger/logger_service.dart';
import 'package:sportm8s/core/utility/event_utility.dart';
import 'package:sportm8s/dto/api_result.dart';
import 'package:sportm8s/events/map_edit_event.dart';
import 'package:sportm8s/events/map_join_event.dart';
import 'package:sportm8s/map/engine/sport_event_engine.dart';
import 'package:sportm8s/map/engine/sport_event_repository.dart';
import 'package:sportm8s/map/models/map_event_data.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

class CalendarScreen extends StatefulWidget{

  final SportEventEngine sportEventEngine;
  final LoggerService loggerService = LoggerService();

  CalendarScreen(this.sportEventEngine, {super.key});

  @override
  State<StatefulWidget> createState() => _CalendarScreen();
}

class _CalendarScreen extends State<CalendarScreen>{

  SportEventType sportEventTypeSelected = SportEventType.Invalid;
  EventDistanceQueryType eventDistanceSortType = EventDistanceQueryType.All;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<CalendarQueryContainerBloc>(
      create: (BuildContext context) {
        return CalendarQueryContainerBloc();
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              CalendarTopBar(),
              SizedBox(height: 10,),
              CalendarWeekBar(),
              SizedBox(height: 10,),
              CalendarEventsSorter(),
              SizedBox(height: 10,),
              Expanded(
                  child: CalendarEventsBrowser(widget.sportEventEngine.eventRepository as MainSportEventRepository, onCalendarEventTileClicked , sportEventTypeSelected , eventDistanceSortType)
              ),
            ],
          ),
        )
      ),
    );
  }

  void onCalendarEventTileClicked(CalendarEventsTile eventsTile) async{
    final isEventCreatorResult = await widget.sportEventEngine.sportService.getIsCurrentUserEventCreator(eventsTile.mapSportEventData.eventID);

    if(!isEventCreatorResult.success){
      widget.loggerService.error("Could not get api endpoint result getIsCurrentUserEventCreator");
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Could not open Event Screen...")));
      return;
    }

    OkResult<bool> isEventCreatorOkResult = isEventCreatorResult as OkResult<bool>;
    bool isEventPastDate = EventUtility.isEventPastDate(eventsTile.mapSportEventData);
    EventTimeDisplayType eventTimeDisplayType = EventUtility.eventTimeDisplayType(eventsTile.mapSportEventData, isEventCreatorOkResult.data);
    String eventScreenTitleLocValue = EventUtility.getEventTimeDisplayTitleLocValue(eventTimeDisplayType , AppLocalizations.of(context));

    Navigator.of(context).push(
      MaterialPageRoute(builder:
        (context) => Scaffold(
          appBar: AppBar(
              title: Text(eventScreenTitleLocValue)
          ),
          body: SafeArea(
            child: (isEventCreatorOkResult.data && !isEventPastDate) ?
              MapEditEvent(
                  mapEventData: eventsTile.mapSportEventData,
                  onEditEvent: _onEditEvent,
                  onDeletedEvent: _onDeleteEvent
              )
              :
              MapJoinEvent(
                eventsTile.mapSportEventData,
                widget.sportEventEngine.sportService,
                _onUserButtonRequestSend,
                widget.sportEventEngine.eventRepository as MainSportEventRepository,
              )
          ),
        )
    ));
  }

  Future<void> _onUserButtonRequestSend(UserEventRequestType requestType) async {
    await widget.sportEventEngine.update(force: true);
  }

  Future<void> _onEditEvent(MapEventData mapEventData) async{
    ApiResult<bool> result = await widget.sportEventEngine.sportService.updateMapEventData(mapEventData);

    if(!result.success){
      if(mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text("Could not send MapEventData E: ${(result as ErrorResult<bool>).error.errorMessage}")));
      }
    }

    await widget.sportEventEngine.update();
  }

  void _onDeleteEvent(BuildContext otherContext) {
    Navigator.of(context).pop();
    widget.sportEventEngine.update();
  }

}