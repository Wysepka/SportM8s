import 'package:flutter/foundation.dart';
import 'package:sportm8s/features/user/domain/profile_display_property_type.dart';

/// The signed-in user's editable profile. Fields are empty when not set yet.
@immutable
class UserProfile {
  final String name;
  final String surname;
  final String displayName;
  final String pictureUrl;

  const UserProfile({
    required this.name,
    required this.surname,
    required this.displayName,
    required this.pictureUrl,
  });

  String valueOf(ProfileDisplayPropertyType type) => switch (type) {
        ProfileDisplayPropertyType.Name => name,
        ProfileDisplayPropertyType.Surname => surname,
        ProfileDisplayPropertyType.DisplayName => displayName,
      };

  UserProfile withValues(Map<ProfileDisplayPropertyType, String> values) => UserProfile(
        name: values[ProfileDisplayPropertyType.Name] ?? name,
        surname: values[ProfileDisplayPropertyType.Surname] ?? surname,
        displayName: values[ProfileDisplayPropertyType.DisplayName] ?? displayName,
        pictureUrl: pictureUrl,
      );
}
