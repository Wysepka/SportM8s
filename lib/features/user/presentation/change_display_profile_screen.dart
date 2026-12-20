import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sportm8s/core/logging/logger_service.dart';
import 'package:sportm8s/core/network/api_result.dart';
import 'package:sportm8s/features/auth/data/auth_service.dart';
import 'package:sportm8s/features/user/application/current_user_provider.dart';
import 'package:sportm8s/features/user/application/user_profile_provider.dart';
import 'package:sportm8s/features/user/data/profile_storage.dart';
import 'package:sportm8s/features/user/domain/user_profile.dart';
import 'package:sportm8s/features/user/presentation/widgets/profile_picture_widget.dart';
import 'package:sportm8s/features/user/domain/profile_display_property_type.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:sportm8s/shared/animations/fade_slide_in.dart';
import 'package:sportm8s/shared/feedback/api_error_snackbar.dart';
import 'package:sportm8s/shared/theme/sportm8s_tokens.dart';
import 'package:sportm8s/shared/widgets/blocking_overlay.dart';
import 'package:sportm8s/shared/widgets/card_container.dart';
import 'package:sportm8s/shared/widgets/empty_state.dart';

/// Name, surname and display name of the signed-in user.
class ChangeDisplayProfileScreen extends StatelessWidget
{
  /// True when shown as the Profile tab of HomeScreen: no own AppBar, and
  /// saving stays on the tab (snackbar) instead of navigating to Home.
  /// False right after signing in, when the profile is confirmed once.
  final bool embedded;

  const ChangeDisplayProfileScreen({super.key, this.embedded = false});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: embedded ? null : AppBar(title: Text(l10n?.profile_Onboarding_Title ?? 'Set up your profile')),
      body: SafeArea(
        child: Consumer(
          builder: (context, ref, _) => ref.watch(userProfileProvider).when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => EmptyState(
              icon: Icons.cloud_off_rounded,
              title: l10n?.profile_LoadFailed ?? 'Could not load your profile',
              message: l10n == null ? null : apiErrorMessage(l10n, CurrentUserLoadException.from(error).result),
              action: FilledButton.icon(
                onPressed: () => ref.invalidate(userProfileProvider),
                icon: const Icon(Icons.refresh_rounded),
                label: Text(l10n?.common_Retry ?? 'Retry'),
              ),
            ),
            data: (profile) => _ProfileForm(profile: profile, embedded: embedded),
          ),
        ),
      ),
    );
  }
}

class _ProfileForm extends StatefulWidget {
  final UserProfile profile;
  final bool embedded;

  const _ProfileForm({required this.profile, required this.embedded});

  @override
  State<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<_ProfileForm> {
  final LoggerService _logger = LoggerService();
  final _formKey = GlobalKey<FormState>();

  /// Filled once; `widget.profile` is what the server has and follows saves.
  late final Map<ProfileDisplayPropertyType, TextEditingController> _controllers = {
    for (final type in ProfileDisplayPropertyType.values)
      type: TextEditingController(text: widget.profile.valueOf(type)),
  };

  bool _isSaving = false;

  String _valueOf(ProfileDisplayPropertyType type) => _controllers[type]!.text.trim();

  List<ProfileDisplayPropertyType> get _changedTypes => [
        for (final type in ProfileDisplayPropertyType.values)
          if (_valueOf(type) != widget.profile.valueOf(type)) type,
      ];

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final l10n = AppLocalizations.of(context);
    final container = ProviderScope.containerOf(context, listen: false);
    // Confirming after signing in sends everything, so the server also knows
    // about values it only prefilled.
    final types = widget.embedded ? _changedTypes : ProfileDisplayPropertyType.values;
    if (types.isEmpty) return;

    setState(() => _isSaving = true);
    final ErrorResult<bool>? error;
    try {
      error = await container
          .read(userProfileProvider.notifier)
          .save({for (final type in types) type: _valueOf(type)});
      if (error == null) await _markConfirmed(container);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
    if (!mounted) return;

    if (error != null) {
      showApiError(context, error, failedAction: l10n?.profile_SaveFailed ?? 'Could not save your profile');
      return;
    }

    if (widget.embedded) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n?.profile_SavedSuccess ?? 'Profile saved')));
    } else {
      Navigator.pushReplacementNamed(context, '/map-root-screen');
    }
  }

  Future<void> _markConfirmed(ProviderContainer container) async {
    try {
      final uid = container.read(authServiceProvider).currentUser?.uid;
      if (uid == null) return;
      final storage = await container.read(profileStorageProvider.future);
      await storage.markProfileConfirmed(uid);
    } catch (error, stackTrace) {
      // Not fatal: the user is only asked again next time.
      _logger.error('Could not remember the confirmed profile', error, stackTrace);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Stack(
      children: [
        Positioned.fill(
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FadeSlideIn.staggered(index: 0, child: _buildHeader()),
                      FadeSlideIn.staggered(index: 1, child: _buildFields(l10n)),
                      FadeSlideIn.staggered(index: 2, child: _buildButton(l10n)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: BlockingOverlay(visible: _isSaving, message: l10n?.profile_Saving ?? 'Saving…'),
        ),
      ],
    );
  }

  /// Preview of how others see the user; follows the display name as it's typed.
  Widget _buildHeader() {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 8, 20, 10),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: SportM8sRadius.lgAll,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(colorScheme.primary.withValues(alpha: 0.22), colorScheme.surfaceContainerHigh),
            colorScheme.surfaceContainerHigh,
          ],
        ),
        border: Border.all(color: colorScheme.primary.withValues(alpha: 0.35)),
      ),
      child: ValueListenableBuilder(
        valueListenable: _controllers[ProfileDisplayPropertyType.DisplayName]!,
        builder: (context, value, _) {
          final displayName = value.text.trim();
          return Column(
            children: [
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: colorScheme.primary, width: 2),
                ),
                child: ProfilePictureWidget(
                  name: displayName,
                  pictureUrl: widget.profile.pictureUrl,
                  pictureRadius: 46,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                displayName.isEmpty ? '…' : displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge,
              ),
              Consumer(
                builder: (context, ref, _) {
                  final email = ref.watch(authStateProvider).valueOrNull?.email;
                  if (email == null) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(color: colorScheme.onSurfaceVariant),
                    ),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildFields(AppLocalizations? l10n) {
    final theme = Theme.of(context);

    return CardContainer(
      icon: Icons.badge_outlined,
      title: l10n?.profile_Subtitle_PublicInfo ?? 'Public Info',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n?.profile_Subtitle_UpdatePublicData ??
                'Set your name, surname and the display name other users will see',
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          _buildField(
            ProfileDisplayPropertyType.Name,
            label: l10n?.profile_Name ?? 'Name',
            hint: l10n?.profile_NameExample ?? 'e.g. John',
            icon: Icons.person_outline,
            maxLength: 15,
            autofillHint: AutofillHints.givenName,
          ),
          const SizedBox(height: 14),
          _buildField(
            ProfileDisplayPropertyType.Surname,
            label: l10n?.profile_Surname ?? 'Surname',
            hint: l10n?.profile_SurnameExample ?? 'e.g. Smith',
            icon: Icons.person_outline,
            maxLength: 20,
            autofillHint: AutofillHints.familyName,
          ),
          const SizedBox(height: 14),
          _buildField(
            ProfileDisplayPropertyType.DisplayName,
            label: l10n?.profile_DisplayNameLabel ?? 'Display Name',
            hint: l10n?.profile_DisplayNameHint ?? 'What other users will see',
            helper: l10n?.profile_DisplayNameHelper ??
                'What other users will see when displaying your participation in event',
            icon: Icons.alternate_email,
            maxLength: 15,
            autofillHint: AutofillHints.nickname,
            isLast: true,
          ),
        ],
      ),
    );
  }

  Widget _buildField(
    ProfileDisplayPropertyType type, {
    required String label,
    required String hint,
    required IconData icon,
    required int maxLength,
    required String autofillHint,
    String? helper,
    bool isLast = false,
  }) {
    return TextFormField(
      controller: _controllers[type],
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        helperText: helper,
        helperMaxLines: 2,
        prefixIcon: Icon(icon),
      ),
      textCapitalization: isLast ? TextCapitalization.none : TextCapitalization.words,
      textInputAction: isLast ? TextInputAction.done : TextInputAction.next,
      autofillHints: [autofillHint],
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: (value) => _validate(value, maxLength, label),
      onFieldSubmitted: isLast ? (_) => _save() : null,
    );
  }

  String? _validate(String? value, int maxLength, String label) {
    final l10n = AppLocalizations.of(context);
    final text = value?.trim() ?? '';
    if (text.isEmpty) return '$label ${l10n?.profile_CannotBeEmpty ?? "cannot be empty"}';
    if (text.length > maxLength) return '$label ${l10n?.profile_IsTooLong ?? "is too long"}';
    return null;
  }

  Widget _buildButton(AppLocalizations? l10n) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
      child: ListenableBuilder(
        listenable: Listenable.merge(_controllers.values),
        builder: (context, _) => FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          // On the Profile tab there is nothing to save until something changes.
          onPressed: widget.embedded && _changedTypes.isEmpty ? null : _save,
          icon: Icon(widget.embedded ? Icons.check_rounded : Icons.arrow_forward_rounded),
          label: Text(
            widget.embedded ? (l10n?.profile_Button_Save ?? 'Save') : (l10n?.profile_Button_Continue ?? 'Continue'),
          ),
        ),
      ),
    );
  }
}
