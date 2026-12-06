// Enum value names are part of the wire format, so they stay UpperCamelCase.
// ignore_for_file: constant_identifier_names

enum AggreementType{
  PrivacyPolicy,
  TermsOfService,
  EndUserLicense,
  ConsentForDataCollection,
}

typedef AggreementTypeCallback = void Function(AggreementType type);
