import 'package:flutter/services.dart';

class ForceEnglishInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue, 
    TextEditingValue newValue
  ) {
    return TextEditingValue(
      text: newValue.text,
      selection: newValue.selection,
      composing: TextRange.empty, // 关键：禁用预输入
    );
  }
}