import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:sportm8s/core/location/location_providers.dart';
import 'package:sportm8s/shared/widgets/card_container.dart';

/// Read-only card with the event's POI / street name. Without a [placeName]
/// it shows a name looked up from [position].
class EventPlaceSection extends ConsumerWidget {
  final String placeName;
  final LatLng position;

  const EventPlaceSection({super.key, required this.placeName, required this.position});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    String? name = placeName.isEmpty ? null : placeName;
    bool isLoading = false;
    if (name == null) {
      final lookup = ref.watch(placeNameProvider(position));
      name = lookup.valueOrNull;
      isLoading = lookup.isLoading;
    }

    return CardContainer(
      title: l10n?.event_Section_Place ?? 'Place',
      icon: Icons.place_rounded,
      child: Text(
        name ??
            (isLoading
                ? l10n?.event_Place_Loading ?? 'Checking the place name…'
                : l10n?.event_Place_Unknown ?? 'Unknown place'),
        style: name != null
            ? theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600)
            : theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
      ),
    );
  }
}
