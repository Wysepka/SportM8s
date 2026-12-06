import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sportm8s/features/calendar/bloc/calendar_query_container_bloc.dart';
import 'package:sportm8s/features/calendar/presentation/widgets/calendar_events_browser.dart';
import 'package:sportm8s/features/calendar/presentation/widgets/calendar_events_sorter.dart';
import 'package:sportm8s/features/calendar/presentation/widgets/calendar_events_tile.dart';
import 'package:sportm8s/features/calendar/presentation/widgets/calendar_top_bar.dart';
import 'package:sportm8s/features/calendar/presentation/widgets/calendar_week_bar.dart';
import 'package:sportm8s/features/calendar/domain/calendar_enums.dart';
import 'package:sportm8s/features/events/domain/event_enums.dart';
import 'package:sportm8s/core/logging/logger_service.dart';
import 'package:sportm8s/features/user/application/current_user_provider.dart';
import 'package:sportm8s/shared/feedback/api_error_snackbar.dart';
import 'package:sportm8s/features/events/domain/event_utility.dart';
import 'package:sportm8s/core/network/api_result.dart';
import 'package:sportm8s/features/events/presentation/edit/map_edit_event.dart';
import 'package:sportm8s/features/events/presentation/join/map_join_event.dart';
import 'package:sportm8s/features/map/engine/sport_event_engine.dart';
import 'package:sportm8s/features/map/engine/sport_event_repository.dart';
import 'package:sportm8s/features/events/domain/map_event_data.dart';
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
    final currentUser = await readCurrentUserOrShowError(context,
        failedAction: AppLocalizations.of(context)?.apiAction_OpenEvent);

    if(!mounted || currentUser == null) return;

    // Derived from the event at tap time, never cached.
    bool isEventCreator = currentUser.isCreatorOf(eventsTile.mapSportEventData);
    bool isEventPastDate = EventUtility.isEventPastDate(eventsTile.mapSportEventData);
    EventTimeDisplayType eventTimeDisplayType = EventUtility.eventTimeDisplayType(eventsTile.mapSportEventData, isEventCreator);
    String eventScreenTitleLocValue = EventUtility.getEventTimeDisplayTitleLocValue(eventTimeDisplayType , AppLocalizations.of(context));

    await Navigator.of(context).push(
      MaterialPageRoute(builder:
        (context) => Scaffold(
          appBar: AppBar(
              title: Text(eventScreenTitleLocValue)
          ),
          body: SafeArea(
            child: (isEventCreator && !isEventPastDate) ?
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

    // Joining / leaving / deleting on that screen changes which section the
    // event belongs to, so rebuild the grid to re-split it.
    if(mounted) {
      setState(() {});
    }
  }

  Future<void> _onUserButtonRequestSend(UserEventRequestType requestType) async {
    await widget.sportEventEngine.update(force: true);
  }

  Future<void> _onEditEvent(MapEventData mapEventData) async{
    ApiResult<bool> result = await widget.sportEventEngine.sportService.updateMapEventData(mapEventData);

    if(mounted) {
      showApiError(context, result, failedAction: AppLocalizations.of(context)?.apiAction_UpdateEvent);
    }

    await widget.sportEventEngine.update();
  }

  void _onDeleteEvent(BuildContext otherContext) {
    Navigator.of(context).pop();
    widget.sportEventEngine.update();
  }

}