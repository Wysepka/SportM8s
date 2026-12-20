import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sportm8s/features/events/domain/map_event_data.dart';
import 'package:sportm8s/features/user/application/user_avatar_provider.dart';

/// Overlapping participant photos; above [maxVisible] the rest is summed up
/// in a "+N" bubble.
class CalendarOverlappingAvatars extends StatelessWidget {
  final List<Participant> participants;

  static const int maxVisible = 4;
  static const double _avatarSize = 28;
  static const double _step = 18;

  const CalendarOverlappingAvatars({super.key, required this.participants});

  @override
  Widget build(BuildContext context) {
    final visible = participants.take(maxVisible).toList();
    final hiddenCount = participants.length - visible.length;
    final bubbleCount = visible.length + (hiddenCount > 0 ? 1 : 0);
    if (bubbleCount == 0) return const SizedBox.shrink();

    return SizedBox(
      width: _avatarSize + (bubbleCount - 1) * _step,
      height: _avatarSize,
      child: Stack(
        children: [
          for (int i = 0; i < visible.length; i++)
            Positioned(
              key: ValueKey(visible[i].participantID),
              left: i * _step,
              child: _UserAvatar(userID: visible[i].participantID),
            ),
          if (hiddenCount > 0)
            Positioned(
              left: visible.length * _step,
              child: _AvatarBubble(
                child: Text(
                  '+$hiddenCount',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(fontSize: 10, fontWeight: FontWeight.w700),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The user's photo; a person icon while loading or when it can't be loaded.
class _UserAvatar extends ConsumerWidget {
  final String userID;

  const _UserAvatar({required this.userID});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = ref.watch(userAvatarUrlProvider(userID)).valueOrNull;
    final hasPicture = url != null && url.startsWith('http');

    return _AvatarBubble(
      image: hasPicture ? NetworkImage(url) : null,
      child: Icon(Icons.person_rounded, size: 15, color: Theme.of(context).colorScheme.onSurfaceVariant),
    );
  }
}

class _AvatarBubble extends StatelessWidget {
  final ImageProvider? image;
  final Widget child;

  const _AvatarBubble({this.image, required this.child});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: CalendarOverlappingAvatars._avatarSize,
      height: CalendarOverlappingAvatars._avatarSize,
      padding: const EdgeInsets.all(2),
      // Ring in the card colour, so overlapping photos stay separated.
      decoration: BoxDecoration(shape: BoxShape.circle, color: colorScheme.surfaceContainerHigh),
      child: CircleAvatar(
        backgroundColor: colorScheme.outlineVariant,
        foregroundImage: image,
        // A broken URL keeps showing the icon instead of throwing.
        onForegroundImageError: image != null ? (_, __) {} : null,
        child: child,
      ),
    );
  }
}
