import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sportm8s/features/user/data/user_api.dart';

/// How long a loaded avatar URL is reused before it is fetched again, so a
/// changed profile picture shows up without an app restart.
const Duration _avatarUrlMaxAge = Duration(minutes: 10);

/// Avatar URL of the user with the given backend ID (empty when there is
/// none), cached per user so lists don't send one request per avatar on every
/// rebuild. An empty answer may be a failed request, so it is not kept.
final userAvatarUrlProvider = FutureProvider.autoDispose.family<String, String>((ref, userID) async {
  final url = await ref.read(userApiProvider).getOtherUserProfileURL(userID);
  if (url.isEmpty) return url;

  final link = ref.keepAlive();
  final expiry = Timer(_avatarUrlMaxAge, link.close);
  ref.onDispose(expiry.cancel);
  return url;
});
