import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:quiz_play/component/component.dart';

class PlayListenImageWidget extends StatelessWidget {
  /// 是否展示动画。
  final bool isShowAnimated;

  /// 按钮宽度。
  final double width;

  /// 按钮高度。
  final double height;

  /// 点击回调。
  final void Function()? onTap;

  /// 当前听音按钮的测试 id。
  final String? testId;

  /// 当前听音按钮的测试语义文案。
  final String? testLabel;

  /// 创建听音按钮组件。
  const PlayListenImageWidget({
    super.key,
    this.isShowAnimated = false,
    this.width = 30,
    this.height = 30,
    this.onTap,
    this.testId,
    this.testLabel,
  });

  @override
  Widget build(BuildContext context) {
    final Widget bodyWidget = GestureDetector(
      onTap: () {
        onTap?.call();
      },
      child: Container(
        width: width.spMin,
        height: height.spMin,
        alignment: Alignment.center,
        decoration: BoxDecoration(
            gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF864BCF), Color(0xFFAA6FE9)]),
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: const Color(0xFF9046DD), offset: Offset(0, 4.spMin))]),
        child: isShowAnimated
            ? BarPulseLoadingWidget(
                barWidth: 2.spMin,
                barHeight: 6.spMin,
                borderRadius: BorderRadius.circular((12.spMin)),
              )
            : buildImage('playing_listen_icon', width: 20.spMin, fit: BoxFit.cover),
      ),
    );
    if (testId == null || testId!.isEmpty) return bodyWidget;
    return TestBoxWidget(id: testId!, label: testLabel, child: bodyWidget);
  }
}
