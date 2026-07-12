import 'package:flutter/services.dart';

class GreaterThanFormatter extends TextInputFormatter{
  final int greaterThanNum;

  GreaterThanFormatter(this.greaterThanNum);

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    if (newValue.text.isEmpty) {
      return newValue;
    }

    final value = int.tryParse(newValue.text);

    // reject non-numeric input
    if (value == null) {
      return oldValue;
    }

    // allow only values greater than minValue
    if (value > greaterThanNum) {
      return newValue;
    }

    return oldValue;
  }

}