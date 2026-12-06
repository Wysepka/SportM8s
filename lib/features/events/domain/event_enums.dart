// Enum value names are part of the wire format (sent to / parsed from the
// backend via `.name`, e.g. SportEventType), so they stay UpperCamelCase.
// ignore_for_file: constant_identifier_names

enum SportEventType{
  Invalid,
  Soccer,
  Volleyball,
  Basketball,
  Tennis,
  Running,
  Cycling,
  ClimbingBouldering,
  ClimbingLeading,
  ClimbingTopRope,
  CrossCountrySkiing,
  Other
}

enum EventParamType{
  EventName,
  EventDescription,
  EventParticipants,
  EventDate,
  EventTime,
}

enum EventServiceRequestType{
  Idle,
  CreatingEvent,
  JoiningEvent,
  ModifyingEvent,
  LoadingEventScreen,
}

enum UserEventRequestType{
  Invalid,
  Join,
  Leave,
}

enum EventDataTimeType{
  Past,
  Upcoming,
}

enum EventTimeDisplayType{
  Invalid,
  Modify,
  Join,
  Past,
}
