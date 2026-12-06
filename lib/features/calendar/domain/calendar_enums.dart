// ignore_for_file: constant_identifier_names

enum CalendarWeekButtonType{
  Invalid,
  All,
  DateTime,
}

enum EventDistanceQueryType{
  All,
  km10,
  km25,
  km100;

  /// Parses the distance filter label shown in the calendar sorter.
  static EventDistanceQueryType fromLabel(String distanceSortTypeString){
    switch(distanceSortTypeString){
      case "All":
        return EventDistanceQueryType.All;
      case "10km":
        return EventDistanceQueryType.km10;
      case "25km":
        return EventDistanceQueryType.km25;
      case "100km":
        return EventDistanceQueryType.km100;
      default:
        return EventDistanceQueryType.All;
    }
  }
}
