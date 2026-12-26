import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:ui_essentials/ui_essentials.dart';

class TipsTextWidget extends StatelessWidget {
  final String title;
  final double width;
  final double height;
  final double borderRadius;
  final double fontSize;
  final double padding;

  /// 边缘亮起
  final bool borderLight;
  final TextStyle? textStyle;

  const TipsTextWidget(
      {super.key,
      required this.title,
      this.width = double.infinity,
      this.height = double.infinity,
      this.borderRadius = 10,
      this.fontSize = 16,
      this.padding = 0,
      this.borderLight = false,
      this.textStyle});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: width,
      height: height,
      alignment: Alignment.center,
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        color: Colors.transparent,
        border: Border.all(
          color: Colours.yellow_FF702C.withValues(alpha: borderLight ? 1 : 0.1),
          width: 5.wMin,
        ),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colours.yellow_FF702C.withOpacity(0.3),
            Colours.yellow_FF702C.withOpacity(0.3),
            Colours.yellow_FF702C.withOpacity(0.3),
          ],
        ),
        boxShadow: [
          BoxShadow(
              // 阴影颜色
              color: Colours.yellow_FF6922,
              // 无偏移
              offset: const Offset(0, 0),
              // 模糊半径,值越大，阴影越模糊，看起来越柔和。
              blurRadius: borderLight ? Dimens.dn_8 : Dimens.dn_7_5,
              // 扩展半径
              spreadRadius: 0,
              blurStyle: BlurStyle.outer),
        ],
      ),
      child: AutoSizeText(
        title,
        style: textStyle,
        maxLines: 10,
        minFontSize: 10,
        textAlign: TextAlign.center,
        overflow: TextOverflow.ellipsis,
        wrapWords: false,
      ),
    );
  }
}
