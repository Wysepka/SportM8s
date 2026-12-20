// ignore_for_file: constant_identifier_names

enum EventDistanceQueryType{
  All(null),
  km10(10),
  km25(25),
  km100(100);

  /// Upper distance limit in kilometres; `null` means no limit.
  final int? maxKm;

  const EventDistanceQueryType(this.maxKm);
}
