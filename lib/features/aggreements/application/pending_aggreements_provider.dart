import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sportm8s/core/network/api_result.dart';
import 'package:sportm8s/features/aggreements/data/aggreement_storage.dart';
import 'package:sportm8s/features/aggreements/domain/aggreement_type.dart';
import 'package:sportm8s/features/auth/data/auth_service.dart';
import 'package:sportm8s/features/user/application/current_user_provider.dart';
import 'package:sportm8s/features/user/data/user_api.dart';

/// Required agreements the signed-in account hasn't accepted yet, in display
/// order. Checked again every time the agreements screen opens.
final pendingAggreementsProvider =
    AsyncNotifierProvider.autoDispose<PendingAggreementsNotifier, List<AggreementType>>(
        PendingAggreementsNotifier.new);

class PendingAggreementsNotifier extends AutoDisposeAsyncNotifier<List<AggreementType>> {
  /// Asks the server about all agreements at once. When it can't answer, an
  /// agreement this account accepted on this device counts as accepted;
  /// otherwise the load fails with [CurrentUserLoadException].
  @override
  Future<List<AggreementType>> build() async {
    final firebaseUid = await ref.watch(authStateProvider.selectAsync((user) => user?.uid));
    if (firebaseUid == null) {
      throw CurrentUserLoadException.signedOut();
    }

    final storage = await ref.read(aggreementStorageProvider.future);
    final accepted = await Future.wait([
      for (final type in AggreementType.required) _isAccepted(storage, firebaseUid, type),
    ]);

    return [
      for (final (index, type) in AggreementType.required.indexed)
        if (!accepted[index]) type,
    ];
  }

  Future<bool> _isAccepted(AggreementStorage storage, String firebaseUid, AggreementType type) async {
    final result = await ref.read(userApiProvider).checkAgreementStatus(type.storageKey);
    switch (result) {
      case OkResult<bool>(:final data) || OkResultPaginated<bool>(:final data):
        await storage.setAccepted(firebaseUid, type, data);
        return data;
      case ErrorResult<bool>():
        if (storage.isAccepted(firebaseUid, type)) return true;
        throw CurrentUserLoadException(result);
    }
  }

  /// Records the consent on the server. Only when that worked is the agreement
  /// removed from the pending ones; otherwise the error is returned.
  Future<ErrorResult<bool>?> accept(AggreementType type) async {
    final firebaseUid = ref.read(authServiceProvider).currentUser?.uid;
    final storage = await ref.read(aggreementStorageProvider.future);

    final result = await ref.read(userApiProvider).updateAgreement(
          agreementName: type.storageKey,
          acceptedAt: DateTime.now().toUtc(),
        );
    if (result is ErrorResult<bool>) return result;

    if (firebaseUid != null) await storage.setAccepted(firebaseUid, type, true);
    state = AsyncData([
      for (final pending in state.valueOrNull ?? const <AggreementType>[])
        if (pending != type) pending,
    ]);
    return null;
  }
}
