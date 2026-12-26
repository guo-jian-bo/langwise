import 'package:flutter/material.dart';
import 'package:quiz_play/component/component.dart';
import 'package:quiz_play/component/custom_painter/gradient_border_painter.dart';
import 'package:ui_essentials/ui_essentials.dart';

class ErrorTipWidget extends StatefulWidget {
  /// 错误的❎
  final double borderRadius;
  final double width;
  final double height;
  final bool scale;

  const ErrorTipWidget({
    super.key,
    this.borderRadius = 30,
    this.width = 200,
    this.height = 200,
    this.scale = false,
  });

  @override
  State<ErrorTipWidget> createState() => _ErrorTipWidgetState();
}

class _ErrorTipWidgetState extends State<ErrorTipWidget> with SafeSetStateMixin {
  bool boxScale = false;
  bool checkScale = false;

  @override
  void initState() {
    super.initState();
    boxScale = widget.scale;
    checkScale = widget.scale;
  }

  @override
  void didUpdateWidget(covariant ErrorTipWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.scale != oldWidget.scale) {
      boxScale = widget.scale;
      Future.delayed(const Duration(milliseconds: 300), () {
        safeSetState(() {
          checkScale = widget.scale;
        });
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      duration: const Duration(milliseconds: 200),
      scale: boxScale ? 1 : 0,
      curve: boxScale ? Curves.bounceOut : Curves.linear,
      child: CustomPaint(
        painter: GradientBorderPainter(
          strokeWidth: Dimens.dn_2,
          radius: BorderRadius.circular(widget.borderRadius),
          // 线性渐变
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xffFF3546).withOpacity(1),
              Colors.white.withOpacity(0),
            ],
          ),
        ),
        // error_bg_gradient
        child: Container(
          width: widget.width,
          height: widget.height,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            image: DecorationImage(
              image: buildAssetImage('error_bg_gradient'), // 本地图片路径
              fit: BoxFit.cover, // 填充方式
            ),
          ),
          child: AnimatedScale(
            duration: const Duration(milliseconds: 200),
            scale: checkScale ? 1 : 0,
            curve: checkScale ? Curves.bounceOut : Curves.linear,
            child: buildImage(
              "error_pairing_check",
              width: widget.width / 2,
            ),
          ),
        ),
      ),
    );
  }
}
