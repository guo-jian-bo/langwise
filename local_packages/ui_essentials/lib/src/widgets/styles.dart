import 'package:flutter/material.dart';
import 'package:ui_essentials/src/widgets/num_extension.dart';

import 'colors.dart';
import 'dimens.dart';

class TextStyles {
  static TextStyle ts_20_w400_white_FAFDFF = TextStyle(
    color: Colours.white_FAFDFF,
    fontSize: Dimens.font_sp20.wMin,
    fontWeight: FontWeight.w400,
    height: 1.0, // 行高设置为1，去掉上下额外间距
  );

  static TextStyle ts_28_w400_white37_FFFFFF = TextStyle(
    color: Colours.white_FFFFFF.withOpacity(0.37),
    fontSize: Dimens.font_sp28.wMin,
    fontWeight: FontWeight.w400,
    height: 1.0, // 行高设置为1，去掉上下额外间距
  );

  static TextStyle ts_28_w400_white_FFFFFF = TextStyle(
    color: Colours.white_FFFFFF,
    fontSize: Dimens.font_sp28.wMin,
    fontWeight: FontWeight.w400,
    height: 1.0, // 行高设置为1，去掉上下额外间距
  );

  static TextStyle ts_32_w500_white_FAFDFF = TextStyle(
    color: Colours.white_FAFDFF,
    fontSize: Dimens.font_sp32.wMin,
    fontWeight: FontWeight.w500,
    height: 1.0, // 行高设置为1，去掉上下额外间距
  );

  static TextStyle ts_36_w700_white_FFFFFF = TextStyle(
    color: Colours.white_FFFFFF,
    fontSize: Dimens.font_sp36.wMin,
    fontWeight: FontWeight.w700,
    height: 1.0, // 行高设置为1，去掉上下额外间距
  );

  static TextStyle ts_36_w700_white8_FFFFFF = TextStyle(
    color: Colours.white_FFFFFF.withOpacity(0.8),
    fontSize: Dimens.font_sp36.wMin,
    fontWeight: FontWeight.w700,
    height: 1.0, // 行高设置为1，去掉上下额外间距
  );

  static TextStyle ts_46_w700_white_FFFFFF = TextStyle(
    color: Colours.white_FFFFFF,
    fontSize: Dimens.font_sp46.wMin,
    fontWeight: FontWeight.w700,
    height: 1.0, // 行高设置为1，去掉上下额外间距
  );

  static TextStyle ts_58_w700_white_FFFFFF = TextStyle(
    color: Colours.white_FFFFFF,
    fontSize: Dimens.font_sp58.wMin,
    fontWeight: FontWeight.w700,
    height: 1.0, // 行高设置为1，去掉上下额外间距
  );

  static TextStyle ts_64_w700_white_FFFFFF = TextStyle(
    color: Colours.white_FFFFFF,
    fontSize: Dimens.font_sp64.wMin,
    fontWeight: FontWeight.w700,
    height: 1.0, // 行高设置为1，去掉上下额外间距
  );

  static TextStyle ts_86_w700_white_FFFFFF = TextStyle(
    color: Colours.white_FFFFFF,
    fontSize: Dimens.font_sp86.wMin,
    fontWeight: FontWeight.w700,
    height: 1.0, // 行高设置为1，去掉上下额外间距
  );

  static TextStyle ts_96_w700_white_FFFFFF = TextStyle(
    color: Colours.white_FFFFFF,
    fontSize: Dimens.font_sp96.wMin,
    fontWeight: FontWeight.w700,
    height: 1.0, // 行高设置为1，去掉上下额外间距
  );
}

class Decorations {
  static BorderRadius brcx(double radius) {
    return BorderRadius.circular(radius);
  }

  static BoxDecoration bdb_2(Color color, double radius) {
    return BoxDecoration(color: color, borderRadius: brcx(radius));
  }

  static InputDecoration idn_14_spacing_9D9D9D(String hintText) {
    return InputDecoration(
      isDense: true,
      //重要 用于编辑框对齐
      border: InputBorder.none,
      hintText: hintText,
      contentPadding: EdgeInsets.zero,
      hintStyle: TextStyles.ts_46_w700_white_FFFFFF,
    );
  }

  static InputDecoration idn_12_spacing_white_FFFFFF_45(String hintText) {
    return InputDecoration(
      isDense: true,
      //重要 用于编辑框对齐
      border: InputBorder.none,
      hintText: hintText,
      contentPadding: EdgeInsets.zero,
      hintStyle: TextStyles.ts_46_w700_white_FFFFFF,
    );
  }

  static RoundedRectangleBorder rrb(double radius) =>
      RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(radius)));
}

class Dividers {
  static Divider iec_i_1_5CC9F5(double indent, double endIndent) =>
      Divider(indent: indent, endIndent: endIndent, height: Dimens.dn_1, color: Colours.blue_5CC9F5);

  static const Divider iec_0_5_EBEBEB = const Divider(color: Colours.yellow_FF702C, height: Dimens.dn_0_5);

  static const Divider iec_5_F1F1F1 = const Divider(color: Colours.yellow_FF702C, height: Dimens.dn_0_5);

  static const Divider iec_1_EFEFEF = const Divider(color: Colours.yellow_FF702C, height: Dimens.dn_1);
}
