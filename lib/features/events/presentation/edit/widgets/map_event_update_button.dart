import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

/// "Save changes" — the primary action of the Edit event screen.
class MapEventUpdateButton extends StatelessWidget{
  final VoidCallback onUpdateButtonClicked;

  const MapEventUpdateButton(this.onUpdateButtonClicked, {super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return SizedBox(
      height: 52,
      child: FilledButton.icon(
        onPressed: onUpdateButtonClicked,
        icon: const Icon(Icons.check_rounded),
        label: Text(l10n?.event_Button_SaveChanges ?? "Save changes"),
      ),
    );
  }
}
