import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sportm8s/features/events/presentation/widgets/map_event_text_field_widget.dart';
import 'package:sportm8s/shared/l10n/localised_key_value.dart';
import 'package:sportm8s/shared/theme/sportm8s_tokens.dart';

/// Number field with − / + steppers for the participant limit.
/// Stepping never goes below [minValue] or above [maxValue]; typing is
/// limited by [textInputFormatters].
class MaxParticipantsField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final LocalisedKeyValue label;
  final int minValue;
  final int maxValue;
  final List<TextInputFormatter> textInputFormatters;
  final void Function(String)? onSubmitted;

  const MaxParticipantsField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.label,
    required this.minValue,
    this.maxValue = 999,
    this.textInputFormatters = const [],
    this.onSubmitted,
  });

  void _step(int delta) {
    final current = int.tryParse(controller.text) ?? (minValue - delta);
    final next = (current + delta).clamp(minValue, maxValue);
    controller.value = TextEditingValue(
      text: '$next',
      selection: TextSelection.collapsed(offset: '$next'.length),
    );
    onSubmitted?.call('$next');
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _StepButton(icon: Icons.remove_rounded, onPressed: () => _step(-1)),
        const SizedBox(width: 10),
        Expanded(
          child: MapEventTextFieldWidget(
            null, // no character counter under a number field
            [LengthLimitingTextInputFormatter(3), ...textInputFormatters],
            onSubmitted,
            focusNode: focusNode,
            controller: controller,
            localisedKeyValue: label,
            textInputType: TextInputType.number,
            prefixIcon: Icons.group_rounded,
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(width: 10),
        _StepButton(icon: Icons.add_rounded, onPressed: () => _step(1)),
      ],
    );
  }
}

class _StepButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;

  const _StepButton({required this.icon, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return IconButton(
      onPressed: onPressed,
      icon: Icon(icon),
      style: IconButton.styleFrom(
        fixedSize: const Size(48, 48),
        backgroundColor: colorScheme.primary.withValues(alpha: 0.14),
        foregroundColor: colorScheme.primary,
        shape: const RoundedRectangleBorder(borderRadius: SportM8sRadius.mdAll),
      ),
    );
  }
}
