// Enum value names are part of the wire format (sent to / parsed from the
// backend via `.name`, e.g. ProfileDisplayPropertyType, SportEventType), so
// they intentionally stay UpperCamelCase.
// ignore_for_file: constant_identifier_names

enum AggreementType{
  PrivacyPolicy,
  TermsOfService,
  EndUserLicense,
  ConsentForDataCollection,
}

enum ProfileDisplayPropertyType{
  Name,
  Surname,
  DisplayName,
}

typedef AggreementTypeCallback = void Function(AggreementType type);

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

enum MapViewBottomPanelType{
  Invalid,
  CreatingEvent,
  JoiningEvent,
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

enum APIAuthConnectionType{
  Invalid,
  Login,
  Signup,
}

enum ResetPasswordEmailState{
  Invalid,
  InSendProcess,
  SendSuccesfull,
  SendError
}

enum CalendarWeekDay{
  Invalid ,
  Monday,
  Tuesday,
  Wednesday,
  Thursday,
  Friday,
  Saturday,
  Sunday,
}

enum MapBodyType{
  Invalid,
  Map,
  Calendar,
  Profile,
}

enum EventDataTimeType{
  Past,
  Upcoming,
}

enum EventDistanceQueryType{
  All,
  km10,
  km25,
  km100,
}

enum CalendarWeekButtonType{
  Invalid,
  All,
  DateTime,
}

enum MapJoinEventScreenType{
  Invalid,
  Map,
  Calendar,
}

enum StateInstanceWidgetType{
  None,
  Single,
  Multiple
}

enum MapScreenType{
  Invalid,
  MapSideView,
  MapSelectEventPosition,
}

enum EventTimeDisplayType{
  Invalid,
  Modify,
  Join,
  Past,
}