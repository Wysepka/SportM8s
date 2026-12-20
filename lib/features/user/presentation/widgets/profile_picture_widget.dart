import 'package:flutter/material.dart';

/// Round user photo. Shows the first letter of [name] while the photo loads
/// and when there is none (or its URL is broken).
class ProfilePictureWidget extends StatelessWidget
{
  final String name;
  final String? pictureUrl;
  final double pictureRadius;

  const ProfilePictureWidget({
    super.key,
    required this.name,
    required this.pictureUrl,
    this.pictureRadius = 30,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final trimmedName = name.trim();
    final initial = trimmedName.isEmpty ? '?' : trimmedName.characters.first.toUpperCase();
    final url = pictureUrl;
    final hasPicture = url != null && url.startsWith('http');

    return CircleAvatar(
      radius: pictureRadius,
      backgroundColor: colorScheme.primary.withValues(alpha: 0.18),
      foregroundImage: hasPicture ? NetworkImage(url) : null,
      // A broken URL keeps showing the initial instead of throwing.
      onForegroundImageError: hasPicture ? (_, __) {} : null,
      child: Text(
        initial,
        style: TextStyle(
          color: colorScheme.primary,
          fontWeight: FontWeight.w800,
          fontSize: pictureRadius * 0.85,
        ),
      ),
    );
  }
}
