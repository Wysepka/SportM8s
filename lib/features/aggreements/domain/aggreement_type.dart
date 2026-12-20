// Enum value names are part of the wire format, so they stay UpperCamelCase.
// ignore_for_file: constant_identifier_names

enum AggreementType{
  PrivacyPolicy("PrivacyPolicyAccepted"),
  TermsOfService("TermsOfServiceAccepted"),
  EndUserLicense("EndUserLicenseAccepted"),
  ConsentForDataCollection("DataCollectionConsentAccepted");

  const AggreementType(this.storageKey);

  /// Name of the agreement on the server and of the local flag.
  final String storageKey;

  /// Agreements every user has to accept, in the order they are shown.
  static const List<AggreementType> required = [PrivacyPolicy, TermsOfService];
}
