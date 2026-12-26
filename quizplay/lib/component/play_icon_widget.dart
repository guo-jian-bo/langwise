import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:quiz_play/component/test_box_widget.dart';

class PlayIconWidget extends StatefulWidget {
  /// 是否正在播放。
  final bool isPlay;

  /// 外层宽度。
  final double width;

  /// 外层高度。
  final double height;

  /// 图标大小。
  final double iconSize;

  /// 是否选中。
  final bool selected;

  /// 点击回调。
  final void Function()? onTap;

  /// 当前播放按钮的测试 id。
  final String? testId;

  /// 当前播放按钮的测试语义文案。
  final String? testLabel;

  /// 创建播放图标组件。
  const PlayIconWidget({
    super.key, 
    this.isPlay = false, 
    this.width = 30, 
    this.height = 30,
    this.iconSize = 20,
    this.selected = false, 
    this.onTap,
    this.testId,
    this.testLabel,
  });

  @override
  State<PlayIconWidget> createState() => _PlayIconWidgetState();
}

class _PlayIconWidgetState extends State<PlayIconWidget> {
  @override
  Widget build(BuildContext context) {
    final Widget bodyWidget = GestureDetector(
      onTap: () {
        if(widget.isPlay) return;
        widget.onTap?.call();
      },
      child: Container(
        width: widget.width,
        height: widget.height,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: widget.selected ? Colors.white : const Color(0xFFFBC862),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFF8BA33),
              offset: Offset(0, 3.spMin),
            ),
          ],
        ),
        child: Icon(
          widget.isPlay ? Icons.stop : Icons.play_arrow,
          color: widget.selected ? const Color(0xFFF8BA33) : Colors.white,
          size: widget.iconSize,
        ),
      ),
    );
    if (widget.testId == null || widget.testId!.isEmpty) return bodyWidget;
    return TestBoxWidget(id: widget.testId!, label: widget.testLabel, child: bodyWidget);
  }
}
