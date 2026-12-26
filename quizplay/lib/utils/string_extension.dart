import 'package:flutter/material.dart';

extension StringExtension on String {
  // 获取文本尺寸
  Size calcTextSize(TextStyle style) {
    final TextPainter textPainter = TextPainter(
      text: TextSpan(text: this, style: style),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    return textPainter.size;
  }

  /// 判断是否为中文
  bool isChinese() {
    return RegExp(r'[\u4e00-\u9fa5]').hasMatch(this);
  }

  /// 判断是否为英文
  bool isEnglish() {
    return RegExp(r'[a-zA-Z]').hasMatch(this);
  }

  /// 判断单个字符是否为中文
  bool isChineseCharacter() {
    int codeUnit = codeUnitAt(0);
    return (codeUnit >= 0x4e00 && codeUnit <= 0x9fa5);
  }

  /// 判断字符是否为字母
  bool isLetter() {
    int codeUnit = codeUnitAt(0);
    return ((codeUnit >= 0x0041 && codeUnit <= 0x005A) || (codeUnit >= 0x0061 && codeUnit <= 0x007A));
  }

  // 提取大括号内的数字
  List<int> extractNumbers() {
    final regex = RegExp(r'\{(\d+)\}');
    final Iterable<RegExpMatch> matches = regex.allMatches(this);
    // 使用 int.parse 将每个匹配到的字符串转换为整数
    return matches.map((match) => int.parse(match.group(1)!)).toList();
  }
}
