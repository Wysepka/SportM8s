import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sportm8s/features/user/data/profile_storage.dart';
import 'package:sportm8s/shared/feedback/confirm_dialog.dart';
import 'package:sportm8s/shared/theme/sportm8s_tokens.dart';
import 'package:sportm8s/shared/widgets/info_chip.dart';

/// One participant row: avatar, display name, "Organizer" chip for the
/// creator, and (in the creator's view) a remove button with confirmation.
class MapEventParticipantWidget extends ConsumerStatefulWidget{

  final String displayName;
  final double profileAvatarRadius;
  final String participantID;
  final int participantIndex;
  final bool creatorView;
  final bool isUserCreator;

  final void Function(MapEventParticipantWidget participantWidget)? deleteParticipantCallback;

  const MapEventParticipantWidget(this.displayName , this.profileAvatarRadius , this.participantID , this.participantIndex, this.creatorView, this.isUserCreator, this.deleteParticipantCallback, {super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _MapEventParticipantWidget();

}

class _MapEventParticipantWidget extends ConsumerState<MapEventParticipantWidget>{

  /// Created once per participant, not on every build.
  Future<String>? _pictureFuture;
  String? _pictureFutureForID;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final storage = ref.watch(profileStorageProvider).valueOrNull;
    if (storage != null && _pictureFutureForID != widget.participantID) {
      _pictureFutureForID = widget.participantID;
      _pictureFuture = storage.getOtherUserPictureURL(ref, widget.participantID);
    }

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: SportM8sRadius.mdAll,
        border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Row(
        children: [
          FutureBuilder<String>(
            future: _pictureFuture,
            builder: (context, snapshot) => _ParticipantAvatar(
              name: widget.displayName,
              radius: widget.profileAvatarRadius,
              pictureUrl: snapshot.data,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              widget.displayName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          if (widget.isUserCreator) ...[
            const SizedBox(width: 8),
            InfoChip(
              icon: Icons.star_rounded,
              label: l10n?.event_Organizer ?? 'Organizer',
              color: colorScheme.primary,
              dense: true,
            ),
          ],
          if (widget.creatorView && !widget.isUserCreator) ...[
            const SizedBox(width: 4),
            IconButton(
              tooltip: l10n?.common_Remove ?? 'Remove',
              onPressed: _confirmAndDeleteParticipant,
              style: IconButton.styleFrom(
                backgroundColor: colorScheme.error.withValues(alpha: 0.12),
                foregroundColor: colorScheme.error,
              ),
              icon: const Icon(Icons.person_remove_rounded, size: 20),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _confirmAndDeleteParticipant() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showConfirmDialog(
      context,
      title: l10n?.event_RemoveParticipant_ConfirmTitle ?? 'Remove participant?',
      message: l10n?.event_RemoveParticipant_ConfirmBody(widget.displayName) ??
          '${widget.displayName} will be removed from this event.',
      confirmLabel: l10n?.common_Remove ?? 'Remove',
      destructive: true,
      icon: Icons.person_remove_rounded,
    );
    if (!confirmed || !mounted) return;
    widget.deleteParticipantCallback?.call(widget);
  }
}

/// Photo when available; the first letter of the name meanwhile / otherwise.
class _ParticipantAvatar extends StatelessWidget {
  final String name;
  final double radius;
  final String? pictureUrl;

  const _ParticipantAvatar({required this.name, required this.radius, required this.pictureUrl});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final initial = name.trim().isEmpty ? '?' : name.trim().characters.first.toUpperCase();
    final hasPicture = pictureUrl != null && pictureUrl!.startsWith('http');

    return CircleAvatar(
      radius: radius,
      backgroundColor: colorScheme.primary.withValues(alpha: 0.18),
      foregroundImage: hasPicture ? NetworkImage(pictureUrl!) : null,
      // A broken URL keeps showing the initial instead of throwing.
      onForegroundImageError: hasPicture ? (_, __) {} : null,
      child: Text(
        initial,
        style: TextStyle(
          color: colorScheme.primary,
          fontWeight: FontWeight.w800,
          fontSize: radius * 0.85,
        ),
      ),
    );
  }
}
