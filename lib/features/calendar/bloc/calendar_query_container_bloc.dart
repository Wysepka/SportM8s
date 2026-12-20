import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sportm8s/features/calendar/bloc/calendar_query_container_event.dart';
import 'package:sportm8s/features/calendar/bloc/calendar_query_container_state.dart';

class CalendarQueryContainerBloc extends Bloc<CalendarQueryContainerEvent , CalendarQueryContainerState>{
  CalendarQueryContainerBloc() : super(const CalendarQueryContainerState()){
    on<CalendarSportEventChangedEvent>((event, emit) {
      emit(CalendarQueryContainerState(
        queriedSportEventType: event.sportEventType,
        queriedEventDistanceType: state.queriedEventDistanceType,
        selectedDay: state.selectedDay,
      ));
    });
    on<CalendarEventDistanceChangedEvent>((event, emit){
      emit(CalendarQueryContainerState(
        queriedSportEventType: state.queriedSportEventType,
        queriedEventDistanceType: event.eventDistanceQueryType,
        selectedDay: state.selectedDay,
      ));
    });
    on<CalendarEventDayChangedEvent>((event, emit){
      emit(CalendarQueryContainerState(
        queriedSportEventType: state.queriedSportEventType,
        queriedEventDistanceType: state.queriedEventDistanceType,
        selectedDay: event.selectedDay,
      ));
    });
    on<CalendarFiltersClearedEvent>((event, emit){
      emit(const CalendarQueryContainerState());
    });
  }
}
