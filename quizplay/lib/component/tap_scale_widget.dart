
import 'package:flutter/material.dart';
import 'package:quiz_play/component/test_box_widget.dart';

class TapScaleWidget extends StatefulWidget {
  /// 子组件。
  final Widget? child;

  /// 点击缩放比例。
  final double scale;

  /// 点击回调。
  final void Function()? onTap;

  /// 当前点击区域的测试 id。
  final String? testId;

  /// 当前点击区域的测试语义文案。
  final String? testLabel;

  /// 创建点击缩放组件。
  const TapScaleWidget({super.key, this.child, this.scale = 1.05, this.onTap, this.testId, this.testLabel});

  @override
  State<TapScaleWidget> createState() => _TapScaleWidgetState();
}

class _TapScaleWidgetState extends State<TapScaleWidget> {
  /// 当前是否处于按下态。
  bool onTapFlag = false;

  @override
  Widget build(BuildContext context) {
    final Widget bodyWidget = GestureDetector(
      onTapDown: widget.onTap == null ? null : (_) {
        setState(() => onTapFlag = true);
      },
      onTapUp: widget.onTap == null ? null : (_) {
        Future.delayed(const Duration(milliseconds: 100), () {
          if (!mounted) return;
          setState(() => onTapFlag = false);
          widget.onTap?.call();
        });
      },
      onTapCancel: widget.onTap == null ? null : () {
        if (!mounted) return;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          setState(() => onTapFlag = false);
        });
      },
      child: AnimatedScale(
        duration: const Duration(milliseconds: 80),
        scale: onTapFlag ? widget.scale : 1,
        child: widget.child,
      ),
    );
    if (widget.testId == null || widget.testId!.isEmpty) return bodyWidget;
    return TestBoxWidget(id: widget.testId!, label: widget.testLabel, child: bodyWidget);
  }
}
