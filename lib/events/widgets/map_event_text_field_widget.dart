import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sportm8s/core/containers/localised_key_value.dart';

class MapEventTextFieldWidget extends StatelessWidget{
  final FocusNode focusNode;
  final TextEditingController controller;
  final LocalisedKeyValue localisedKeyValue;
  final TextInputType textInputType;
  final int? maxCharsLength;
  final List<TextInputFormatter>? textInputFormatters;
  void Function(String)? onFieldSumbitted;

  MapEventTextFieldWidget(this.maxCharsLength,this.textInputFormatters,this.onFieldSumbitted,{super.key, required this.focusNode , required this.controller, required this.localisedKeyValue, required this.textInputType});

  @override
  Widget build(BuildContext context) {
    return TextField(
      focusNode: focusNode,
      textAlign: TextAlign.center,
      controller: controller,
      minLines: 1,
      maxLines: null,
      maxLength: maxCharsLength,
      inputFormatters: [
        if(maxCharsLength != null)...{
          LengthLimitingTextInputFormatter(maxCharsLength),
        },
        if(textInputFormatters != null)...{
          ...textInputFormatters!,
        }
      ],
      decoration: InputDecoration(
        label: Text(controller.text.isNotEmpty ? "" : localisedKeyValue.getValue),
        contentPadding: EdgeInsets.only(
          left: 10,
          right: 10,
          top: 5,
          bottom: 15,
        ),
        border: OutlineInputBorder(),
      ),
      keyboardType: textInputType,
      onSubmitted: onFieldSumbitted,
    );
  }

}