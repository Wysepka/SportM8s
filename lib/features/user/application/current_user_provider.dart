import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sportm8s/features/auth/data/auth_service.dart';
import 'package:sportm8s/shared/feedback/api_error_snackbar.dart';
import 'package:sportm8s/core/network/api_error.dart';
import 'package:sportm8s/core/network/api_result.dart';
import 'package:sportm8s/features/events/domain/map_event_data.dart';
import 'package:sportm8s/features/user/data/user_api.dart';

/// The signed-in user as the backend knows them.
///
/// Only the **identity** is cached here. Relations to an event (creator,
/// participant) are derived from the event every time they are asked for,
/// because they change during a session (join / leave / removed by the
/// creator / event deleted) while the identity does not.
@immutable
class CurrentUser {
  /// Backend (Cosmos) user ID. Same ID space as [MapEventData.creatorID] and
  /// the keys of [MapEventData.participantsIDs].
  final String id;

  const CurrentUser({required this.id});

  bool isCreatorOf(MapEventData event) => event.creatorID == id;

  bool isParticipantOf(MapEventData event) => event.participantsIDs.containsKey(id);
}

/// Thrown by [currentUserProvider] when the user ID cannot be loaded.
/// Carries an [ErrorResult] so the UI can show it with [showApiError].
class CurrentUserLoadException implements Exception {
  final ErrorResult<Object?> result;

  const CurrentUserLoadException(this.result);

  factory CurrentUserLoadException.signedOut() => CurrentUserLoadException(ErrorResult(
        error: ApiError(errorCode: ApiErrorCodes.noAuthenticatedUser, errorMessage: 'No signed-in user'),
        statusCode: 0,
      ));

  /// Wraps any error coming out of the provider.
  factory CurrentUserLoadException.from(Object error) => error is CurrentUserLoadException
      ? error
      : CurrentUserLoadException(ErrorResult(
          error: ApiError(errorCode: ApiErrorCodes.unknown, errorMessage: 'Could not load the current user: $error'),
          statusCode: 0,
        ));

  @override
  String toString() => 'CurrentUserLoadException(${result.statusCode}/${result.error.errorCode}: ${result.error.errorMessage})';
}

/// Loads the backend user ID once per signed-in Firebase account.
///
/// It re-runs only when the Firebase account changes (sign-out, account
/// switch), not on token refreshes. A failed load stays failed until
/// `ref.invalidate(currentUserProvider)`, so every consumer offers a retry
/// (see [readCurrentUserOrShowError]).
final currentUserProvider = FutureProvider<CurrentUser>((ref) async {
  final firebaseUid = await ref.watch(authStateProvider.selectAsync((user) => user?.uid));
  if (firebaseUid == null) {
    throw CurrentUserLoadException.signedOut();
  }

  final result = await ref.read(userApiProvider).getUserID();
  return switch (result) {
    OkResult<String>(:final data) => CurrentUser(id: data),
    OkResultPaginated<String>(:final data) => CurrentUser(id: data),
    ErrorResult<String>() => throw CurrentUserLoadException(result),
  };
});

/// For tap handlers in plain `State`s (no `WidgetRef` needed): returns the
/// current user, loading it if needed.
///
/// On failure it shows the error, invalidates [currentUserProvider] so the
/// next attempt retries, and returns `null`.
Future<CurrentUser?> readCurrentUserOrShowError(BuildContext context, {String? failedAction}) async {
  final container = ProviderScope.containerOf(context, listen: false);
  try {
    return await container.read(currentUserProvider.future);
  } catch (error) {
    container.invalidate(currentUserProvider);
    if (context.mounted) {
      showApiError(context, CurrentUserLoadException.from(error).result, failedAction: failedAction);
    }
    return null;
  }
}
