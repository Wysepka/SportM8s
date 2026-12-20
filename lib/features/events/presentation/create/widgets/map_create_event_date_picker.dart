
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:sportm8s/core/extensions/date_time_formatting.dart';
import 'package:sportm8s/shared/l10n/relative_day_label.dart';
import 'package:sportm8s/shared/theme/sportm8s_tokens.dart';
import 'package:sportm8s/shared/widgets/card_container.dart';
import 'package:sportm8s/shared/theme/sportm8s_theme.dart';

/// "When" card of the event form: a Date tile and a Time tile side by side,
/// each opening the themed picker.
class MapCreateEventDatePicker extends StatefulWidget{
  final Function(DateTime) dateTimeSelectedFunction;
  final DateTime? defaultEventDate;
  final Function(TimeOfDay) timeOfDaySelectedFunction;
  final TimeOfDay? defaultEventTime;

  const MapCreateEventDatePicker(this.dateTimeSelectedFunction, this.defaultEventDate , this.timeOfDaySelectedFunction, this.defaultEventTime, {super.key});

  @override
  State<StatefulWidget> createState() => _MapCreateEventDatePicker();
}

class _MapCreateEventDatePicker extends State<MapCreateEventDatePicker>{

  DateTime? selectedEventDate;
  TimeOfDay? selectedEventTime;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    if(widget.defaultEventDate != null && selectedEventDate == null){
      selectedEventDate = widget.defaultEventDate;
    }

    if(widget.defaultEventTime != null && selectedEventTime == null){
      selectedEventTime = widget.defaultEventTime;
    }

    return CardContainer(
      title: l10n?.event_Section_When ?? "When",
      icon: Icons.event_available_rounded,
      child: Row(
        children: [
          Expanded(
            child: _PickerTile(
              icon: Icons.event_rounded,
              label: l10n?.event_Field_Date ?? "Date",
              value: selectedEventDate != null ? relativeDayLabel(context, selectedEventDate!) : null,
              placeholder: l10n?.event_Field_Select ?? "Select",
              onTap: _showDatePicker,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _PickerTile(
              icon: Icons.schedule_rounded,
              label: l10n?.event_Field_Time ?? "Time",
              value: selectedEventTime?.to24h(),
              placeholder: l10n?.event_Field_Select ?? "Select",
              onTap: _showTimePicker,
            ),
          ),
        ],
      ),
    );
  }

  void _showDatePicker() async {
    final firstDate = DateUtils.dateOnly(DateTime.now());
    final current = selectedEventDate;
    final date = await showDatePicker(
      context: context,
      // The picker asserts initialDate >= firstDate.
      initialDate: current != null && !current.isBefore(firstDate) ? current : null,
      firstDate: firstDate,
      lastDate: firstDate.add(const Duration(days: 365)),
      builder: (context , child){
        return SportM8sTheme.datePickerTheme(child, context);
      }
    );

    if(date != null) {
      setState(() {
        selectedEventDate = date;
        widget.dateTimeSelectedFunction(selectedEventDate!);
      });
    }
  }

  void _showTimePicker() async {
    final time = await showTimePicker(
        context: context,
        initialTime: selectedEventTime ?? TimeOfDay.now(),
        builder: (context, child) {
          return SportM8sTheme.timePickerTheme(child, context);
        }
    );

    if(time != null) {
      setState(() {
        selectedEventTime = time;
        widget.timeOfDaySelectedFunction(selectedEventTime!);
      });
    }
  }

}

/// Tappable tile: small icon + label on top, the chosen value (or a muted
/// placeholder) below. The border turns orange once a value is set.
class _PickerTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? value;
  final String placeholder;
  final VoidCallback onTap;

  const _PickerTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.placeholder,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasValue = value != null;

    return Material(
      color: colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: SportM8sRadius.mdAll,
        side: BorderSide(
          color: hasValue ? colorScheme.primary.withValues(alpha: 0.6) : colorScheme.outlineVariant,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 18, color: colorScheme.primary),
                  const SizedBox(width: 6),
                  Text(label, style: theme.textTheme.labelMedium),
                ],
              ),
              const SizedBox(height: 6),
              AnimatedSwitcher(
                duration: SportM8sMotion.fast,
                child: Text(
                  value ?? placeholder,
                  key: ValueKey(value),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: hasValue ? colorScheme.onSurface : colorScheme.onSurfaceVariant,
                    fontWeight: hasValue ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
