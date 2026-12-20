import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sportm8s/core/network/api_result.dart';
import 'package:sportm8s/features/auth/data/auth_service.dart';
import 'package:sportm8s/features/user/application/current_user_provider.dart';
import 'package:sportm8s/features/user/data/user_api.dart';
import 'package:sportm8s/features/user/domain/profile_display_property_type.dart';
import 'package:sportm8s/features/user/domain/user_profile.dart';

/// The signed-in user's profile, loaded once and kept until the account
/// changes. Saving goes through [UserProfileNotifier.save].
final userProfileProvider =
    AsyncNotifierProvider<UserProfileNotifier, UserProfile>(UserProfileNotifier.new);

class UserProfileNotifier extends AsyncNotifier<UserProfile> {
  /// Loads all fields with parallel requests. Fails as a whole with
  /// [CurrentUserLoadException] when any text field can't be loaded, so the
  /// form never shows (and later saves) a made-up value. A missing picture is
  /// not an error.
  @override
  Future<UserProfile> build() async {
    final firebaseUid = await ref.watch(authStateProvider.selectAsync((user) => user?.uid));
    if (firebaseUid == null) {
      throw CurrentUserLoadException.signedOut();
    }

    final userApi = ref.read(userApiProvider);
    final (name, surname, displayName, pictureUrl) = await (
      userApi.getProfileDisplayParam(ProfileDisplayPropertyType.Name),
      userApi.getProfileDisplayParam(ProfileDisplayPropertyType.Surname),
      userApi.getProfileDisplayParam(ProfileDisplayPropertyType.DisplayName),
      userApi.getUserProfileURL(),
    ).wait;

    return UserProfile(
      name: _valueOrThrow(name),
      surname: _valueOrThrow(surname),
      displayName: _valueOrThrow(displayName),
      pictureUrl: pictureUrl,
    );
  }

  /// Sends [values] (one request per field). Fields that were saved are kept
  /// in the state even when another one failed. Returns the first error, or
  /// `null` when everything was saved.
  Future<ErrorResult<bool>?> save(Map<ProfileDisplayPropertyType, String> values) async {
    final userApi = ref.read(userApiProvider);
    final saved = <ProfileDisplayPropertyType, String>{};
    ErrorResult<bool>? firstError;

    await Future.wait([
      for (final MapEntry(key: type, :value) in values.entries)
        userApi.setProfileDisplayParam(value, type).then((result) {
          if (result is ErrorResult<bool>) {
            firstError ??= result;
          } else {
            saved[type] = value;
          }
        }),
    ]);

    final profile = state.valueOrNull;
    if (profile != null) state = AsyncData(profile.withValues(saved));
    return firstError;
  }

  static String _valueOrThrow(ApiResult<String> result) => switch (result) {
        OkResult<String>(:final data) || OkResultPaginated<String>(:final data) => data,
        ErrorResult<String>() => throw CurrentUserLoadException(result),
      };
}
