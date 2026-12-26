import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:quiz_play/component/component.dart';

class PlayImageWidget extends StatelessWidget {
  /// 是否正在播放。
  final bool isPlaying;

  /// 按钮宽度。
  final double width;

  /// 按钮高度。
  final double height;

  /// 是否选中。
  final bool selected;

  /// 点击回调。
  final void Function()? onTap;

  /// 当前播放图片按钮的测试 id。
  final String? testId;

  /// 当前播放图片按钮的测试语义文案。
  final String? testLabel;

  /// 创建播放图片按钮组件。
  const PlayImageWidget({
    super.key,
    this.isPlaying = false,
    this.width = 30,
    this.height = 30,
    this.selected = false,
    this.onTap,
    this.testId,
    this.testLabel,
  });

  @override
  Widget build(BuildContext context) {
    final Widget bodyWidget = GestureDetector(
      onTap: () {
        // if (isPlaying) return;
        onTap?.call();
      },
      child: Container(
        width: width.spMin,
        height: height.spMin,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: selected ? Colors.white : const Color(0xFFFBC862),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFF8BA33),
              offset: Offset(0, 3.spMin),
            ),
          ],
        ),
        child: isPlaying
            ? buildGif('playing_white_icon', width: 15.spMin)
            : buildImage('polygon', width: 15.spMin, fit: BoxFit.cover),
      ),
    );
    if (testId == null || testId!.isEmpty) return bodyWidget;
    return TestBoxWidget(id: testId!, label: testLabel, child: bodyWidget);
  }
}
