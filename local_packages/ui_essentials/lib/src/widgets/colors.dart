import 'package:flutter/material.dart';

Color hexToColor(String hexString) {
  return Color(int.parse(hexString, radix: 16)).withAlpha(255);
}

class Colours {
  static const Color white_FAFDFF = Color(0xFFFAFDFF);
  static const Color white_FFFFFF = Color(0xFFFFFFFF);
  static const Color white_F5F5F5 = Color(0xFFF5F5F5);
  static const Color yellow_FF702C = Color(0xFFFF702C);
  static const Color yellow_FF6922 = Color(0xFFFF6922);
  static const Color red_FF5F61 = Color(0xFFFF5F61);
  static const Color red_FF525D = Color(0xFFFF525D);
  static const Color red_E3FFF4 = Color(0xFFE3FFF4);
  static const Color pink_FF9394 = Color(0xFFFF9394);
  static const Color pink_B95253 = Color(0xFFB95253);
  static const Color gray_808080 = Color(0xFF808080);
  static const Color black_000000 = Color(0xFF000000);
  static const Color black_121212 = Color(0xFF121212);
  static const Color black_090C1C = Color(0xFF090C1C);
  static const Color black_0F1B23 = Color(0xFF0F1B23);
  static const Color black_262F38 = Color(0xFF262F38);
  static const Color blue_5CC9F5 = Color.fromRGBO(92, 201, 245, 1.0);
  static const Color blue_2FB2FF = Color(0xFF2FB2FF);
  static const Color blue_1AA6F3 = Color(0xFF1AA6F3);
  static const Color blue_60C6FF = Color(0xFF60C6FF);
  static const Color blue_C2E6FF = Color(0xFFC2E6FF);
  static const Color blue_016394 = Color(0xFF016394);
  static const Color blue_E5F5FF = Color(0xFFE5F5FF);
  static const Color blue_C1E8FF = Color(0xFFC1E8FF);
}
