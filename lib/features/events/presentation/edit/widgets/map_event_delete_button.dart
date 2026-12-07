import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:sportm8s/shared/feedback/confirm_dialog.dart';

/// Red outlined "Delete event" button; asks for confirmation first.
class MapEventDeleteButton extends StatelessWidget{
  final void Function() onDeleteButtonCallback;

  const MapEventDeleteButton(this.onDeleteButtonCallback, {super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    return SizedBox(
      height: 52,
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: colorScheme.error,
          side: BorderSide(color: colorScheme.error.withValues(alpha: 0.6)),
        ),
        onPressed: () => _confirmAndDelete(context),
        label: Text(l10n?.map_Event_Button_Delete ?? "Delete Event"),
        icon: const Icon(Icons.delete_outline_rounded),
      ),
    );
  }

  Future<void> _confirmAndDelete(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showConfirmDialog(
      context,
      title: l10n?.event_Delete_ConfirmTitle ?? "Delete event?",
      message: l10n?.event_Delete_ConfirmBody ?? "The event will be removed for all participants. This can't be undone.",
      confirmLabel: l10n?.common_Delete ?? "Delete",
      destructive: true,
    );
    if (confirmed) {
      onDeleteButtonCallback();
    }
  }

}
