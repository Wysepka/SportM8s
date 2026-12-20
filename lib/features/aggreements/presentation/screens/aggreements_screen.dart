import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sportm8s/core/logging/logger_service.dart';
import 'package:sportm8s/features/aggreements/application/pending_aggreements_provider.dart';
import 'package:sportm8s/features/aggreements/domain/aggreement_type.dart';
import 'package:sportm8s/features/aggreements/presentation/widgets/aggreement_widget.dart';
import 'package:sportm8s/features/auth/data/auth_service.dart';
import 'package:sportm8s/features/auth/presentation/sign_out_flow.dart';
import 'package:sportm8s/features/auth/presentation/widgets/auth_scaffold.dart';
import 'package:sportm8s/features/user/application/current_user_provider.dart';
import 'package:sportm8s/features/user/data/profile_storage.dart';
import 'package:sportm8s/shared/feedback/api_error_snackbar.dart';
import 'package:sportm8s/shared/theme/sportm8s_tokens.dart';
import 'package:sportm8s/shared/widgets/blocking_overlay.dart';

/// Shows the agreements the account still has to accept, one after another,
/// then continues to the profile or the map. With nothing to accept it only
/// shows the loading screen for a moment.
class AggreementsScreen extends StatefulWidget
{
  const AggreementsScreen({super.key});

  @override
  State<AggreementsScreen> createState() => _AggreementsScreenState();
}

class _AggreementsScreenState extends State<AggreementsScreen>{
  final LoggerService _logger = LoggerService();

  bool _isSaving = false;
  bool _isLeaving = false;

  /// How many documents this visit started with, for "Document 1 of 2".
  int _total = 0;

  Future<void> _accept(AggreementType type) async {
    if (_isSaving) return;
    final l10n = AppLocalizations.of(context);
    final container = ProviderScope.containerOf(context, listen: false);

    setState(() => _isSaving = true);
    try {
      final error = await container.read(pendingAggreementsProvider.notifier).accept(type);
      if (error != null && mounted) {
        showApiError(context, error, failedAction: l10n?.agreement_SaveFailed ?? 'Could not save your consent');
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _continue() async {
    if (!mounted) return;
    final container = ProviderScope.containerOf(context, listen: false);

    // Each account is asked for its profile only once.
    var profileConfirmed = false;
    try {
      final storage = await container.read(profileStorageProvider.future);
      final firebaseUid = container.read(authServiceProvider).currentUser?.uid;
      profileConfirmed = firebaseUid != null && storage.hasConfirmedProfile(firebaseUid);
    } catch (error, stackTrace) {
      _logger.error('Could not read the profile flag, showing the profile screen', error, stackTrace);
    }
    if (!mounted) return;

    final nextRoute = profileConfirmed ? '/map-root-screen' : '/change-profile-screen';
    _logger.info('All agreements accepted, navigating to $nextRoute');
    Navigator.pushReplacementNamed(context, nextRoute);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, _) => ref.watch(pendingAggreementsProvider).when(
        loading: () => const AuthLoadingScreen(),
        error: (error, _) => _buildError(ref, error),
        data: (pending) {
          if (pending.isNotEmpty) return _buildDocument(pending);

          if (!_isLeaving) {
            _isLeaving = true;
            WidgetsBinding.instance.addPostFrameCallback((_) => _continue());
          }
          return const AuthLoadingScreen();
        },
      ),
    );
  }

  Widget _buildError(WidgetRef ref, Object error) {
    final l10n = AppLocalizations.of(context);

    return AuthScaffold(
      header: const AuthStatusIcon(icon: Icons.cloud_off_rounded),
      title: l10n?.agreement_LoadFailed ?? 'Could not check your agreements',
      message: l10n == null ? null : apiErrorMessage(l10n, CurrentUserLoadException.from(error).result),
      children: [
        AuthPrimaryButton(
          icon: Icons.refresh_rounded,
          label: l10n?.common_Retry ?? 'Retry',
          onPressed: () => ref.invalidate(pendingAggreementsProvider),
        ),
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: () => signOutAndReturnToLogin(context, confirm: false),
          icon: const Icon(Icons.logout_rounded),
          label: Text(l10n?.auth_SignOut ?? 'Sign out'),
        ),
      ],
    );
  }

  Widget _buildDocument(List<AggreementType> pending) {
    final l10n = AppLocalizations.of(context);
    final type = pending.first;
    _total = math.max(_total, pending.length);

    return PopScope(
      canPop: !_isSaving,
      child: Scaffold(
        appBar: AppBar(
          title: Text(switch (type) {
            AggreementType.TermsOfService => l10n?.agreement_Title_TermsOfService ?? 'Terms of Service',
            _ => l10n?.agreement_Title_PrivacyPolicy ?? 'Privacy Policy',
          }),
          actions: [
            // The way out for someone who doesn't want to accept.
            IconButton(
              onPressed: _isSaving ? null : () => signOutAndReturnToLogin(context),
              icon: const Icon(Icons.logout_rounded),
              tooltip: l10n?.auth_SignOut ?? 'Sign out',
            ),
          ],
        ),
        body: Stack(
          children: [
            Positioned.fill(
              child: AnimatedSwitcher(
                duration: SportM8sMotion.medium,
                child: AggreementWidget(
                  // A new document starts unread, at the top.
                  key: ValueKey(type),
                  type: type,
                  step: _total - pending.length + 1,
                  totalSteps: _total,
                  onAccept: () => _accept(type),
                ),
              ),
            ),
            Positioned.fill(
              child: BlockingOverlay(
                visible: _isSaving,
                message: l10n?.profile_Saving ?? 'Saving…',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
