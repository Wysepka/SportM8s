import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sportm8s/features/calendar/bloc/calendar_query_container_event.dart';
import 'package:sportm8s/features/calendar/bloc/calendar_query_container_state.dart';
import 'package:sportm8s/features/calendar/domain/calendar_bar_date_container.dart';
import 'package:sportm8s/features/calendar/domain/calendar_enums.dart';
import 'package:sportm8s/features/events/domain/event_enums.dart';

class CalendarQueryContainerBloc extends Bloc<CalendarQueryContainerEvent , CalendarQueryContainerState>{
  CalendarQueryContainerBloc()
  : super(CalendarQueryContainerState(SportEventType.Invalid, EventDistanceQueryType.All , CalendarBarDateContainer())){
    on<CalendarSportEventChangedEvent>((event, emit) {
      emit(CalendarQueryContainerState(event.sportEventType, state.queriedEventDistanceType , state.barDateContainer));
    });
    on<CalendarEventDistanceChangedEvent>((event, emit){
      emit(CalendarQueryContainerState(state.queriedSportEventType, event.eventDistanceQueryType , state.barDateContainer));
    });
    on<CalendarEventDateRangeChanged>((event, emit){
      emit(CalendarQueryContainerState(state.queriedSportEventType, state.queriedEventDistanceType, event.barDateContainer));
    });
  }
}