import 'package:flutter/material.dart';
import 'tap_scale_widget.dart';

class ButtonWidget extends StatelessWidget {
  /// 按钮宽度。
  final double? width;

  /// 按钮高度。
  final double? height;

  /// 点击缩放比例。
  final double sclae;

  /// 圆角大小。
  final double borderRadius;

  /// 背景色。
  final Color color;

  /// 文本字号。
  final double fontSize;

  /// 文本颜色。
  final Color fontColor;

  /// 文本字重。
  final FontWeight fontWeight;

  /// 按钮文本。
  final String text;

  /// 边框配置。
  final BoxBorder? border;

  /// 内边距。
  final EdgeInsetsGeometry? padding;

  /// 点击回调。
  final void Function()? onTap;

  /// 当前按钮的测试 id。
  final String? testId;

  /// 当前按钮的测试语义文案。
  final String? testLabel;

  /// 创建通用按钮组件。
  const ButtonWidget({
    super.key, 
    this.width, 
    this.height, 
    this.sclae = 1.1, 
    this.borderRadius = 30, 
    this.color = const Color(0xff1AA6F3), 
    this.fontSize = 16, 
    this.fontColor = Colors.white, 
    this.fontWeight = FontWeight.w400, 
    required this.text, 
    this.onTap, 
    this.border, 
    this.padding,
    this.testId,
    this.testLabel,
  });

  @override
  Widget build(BuildContext context) {
    return TapScaleWidget(
      scale: sclae,
      onTap: onTap,
      testId: testId,
      testLabel: testLabel,
      child: AnimatedContainer(
        width: width,
        height: height,
        padding: padding,
        duration: const Duration(milliseconds: 200),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(borderRadius),
          border: border,
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: fontSize,
            color: fontColor,
            fontWeight: fontWeight,
          ),
        ),
      ),
    );
  }
}
