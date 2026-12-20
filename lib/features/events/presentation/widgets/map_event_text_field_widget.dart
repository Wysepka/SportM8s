import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sportm8s/shared/l10n/localised_key_value.dart';

/// Text field of the Create / Edit event form. Styling comes from the theme's
/// InputDecorationTheme (filled, rounded, orange focus border).
class MapEventTextFieldWidget extends StatelessWidget{
  final FocusNode focusNode;
  final TextEditingController controller;
  final LocalisedKeyValue localisedKeyValue;
  final TextInputType textInputType;
  final int? maxCharsLength;
  final List<TextInputFormatter>? textInputFormatters;
  final void Function(String)? onFieldSumbitted;
  final IconData? prefixIcon;
  final int minLines;
  final TextAlign textAlign;

  const MapEventTextFieldWidget(
    this.maxCharsLength,
    this.textInputFormatters,
    this.onFieldSumbitted, {
    super.key,
    required this.focusNode,
    required this.controller,
    required this.localisedKeyValue,
    required this.textInputType,
    this.prefixIcon,
    this.minLines = 1,
    this.textAlign = TextAlign.start,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      focusNode: focusNode,
      textAlign: textAlign,
      controller: controller,
      minLines: minLines,
      maxLines: textInputType == TextInputType.number ? 1 : null,
      maxLength: maxCharsLength,
      textCapitalization: textInputType == TextInputType.text ? TextCapitalization.sentences : TextCapitalization.none,
      inputFormatters: [
        if(maxCharsLength != null)
          LengthLimitingTextInputFormatter(maxCharsLength),
        if(textInputFormatters != null)
          ...textInputFormatters!,
      ],
      decoration: InputDecoration(
        labelText: localisedKeyValue.getValue,
        alignLabelWithHint: minLines > 1,
        prefixIcon: prefixIcon != null ? Icon(prefixIcon) : null,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
      keyboardType: textInputType,
      onSubmitted: onFieldSumbitted,
    );
  }

}
