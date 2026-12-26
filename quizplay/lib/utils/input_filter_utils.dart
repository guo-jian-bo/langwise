import 'package:flutter/services.dart';

class InputFilterUtils{

  /// 只能输入英文和数字还有符号
  static FilteringTextInputFormatter getEnglishNumberAndSymbol(){
    // return FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9\s!@#$%^&*()_+\-=\[\]{}|;:,.<>?/~`"\\]'));

    // 使用否定前瞻断言排除中文字符范围
    return FilteringTextInputFormatter.deny(RegExp(r'[\u4e00-\u9fa5]'));
  
  }

}