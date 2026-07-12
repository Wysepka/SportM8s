class LocalisedKeyValue{
  final String? localisedValue;
  final String defaultValue;

  LocalisedKeyValue(this.localisedValue , this.defaultValue);

  String get getValue => localisedValue ?? defaultValue;
}