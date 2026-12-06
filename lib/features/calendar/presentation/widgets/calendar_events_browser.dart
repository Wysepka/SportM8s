import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:sportm8s/features/calendar/presentation/widgets/calendar_events_grid.dart';
import 'package:sportm8s/features/calendar/presentation/widgets/calendar_events_tile.dart';
import 'package:sportm8s/features/calendar/domain/calendar_enums.dart';
import 'package:sportm8s/features/events/domain/event_enums.dart';
import 'package:sportm8s/features/map/engine/sport_event_repository.dart';

class CalendarEventsBrowser extends StatefulWidget{
  final MainSportEventRepository mainSportEventRepository;
  final Function(CalendarEventsTile) calendarEventsTileClicked;
  final SportEventType sportEventTypeSelected;
  final EventDistanceQueryType eventDistanceSortTypeSelected;

  const CalendarEventsBrowser(this.mainSportEventRepository,this.calendarEventsTileClicked,this.sportEventTypeSelected , this.eventDistanceSortTypeSelected, {super.key});

  @override
  State<StatefulWidget> createState() => _CalendarEventsBrowser();
}

class _CalendarEventsBrowser extends State<CalendarEventsBrowser>{
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(height: 6,),
        Expanded(
            child: CalendarEventsGrid(widget.mainSportEventRepository ,widget.calendarEventsTileClicked)
        ),
      ],
    );
  }

  void getDaySelectionString(){

  }

}