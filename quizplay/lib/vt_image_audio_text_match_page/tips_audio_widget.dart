
import 'package:flutter/material.dart';
import 'package:quiz_play/component/component.dart';
import 'package:ui_essentials/ui_essentials.dart';

class TipsAudioWidget extends StatefulWidget {
  final String title;
  final double width;
  final double height;
  final double borderRadius;
  final double fontSize;
  final double padding;

  /// 是否高斯模糊
  final bool isBlur;

  const TipsAudioWidget({
    super.key,
    required this.title,
    this.width = double.infinity,
    this.height = double.infinity,
    this.borderRadius = 10,
    this.fontSize = 16,
    this.padding = 0,
    this.isBlur = false,
  });

  @override
  State<TipsAudioWidget> createState() => _TipsAudioWidgetState();
}

class _TipsAudioWidgetState extends State<TipsAudioWidget> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    ); // 动画循环

  }

  @override
  Widget build(BuildContext context) {
    Widget child = Center(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.borderRadius),
        child: TrumpetWidget(
          width: widget.width,
          height: widget.height,
          playing: widget.isBlur,
          borderRadius: widget.borderRadius,
        ),
      ),
    );

    // if (widget.isBlur) {
    //   child = ClipRRect(
    //     borderRadius: BorderRadius.circular(widget.borderRadius),
    //     child: Stack(
    //       alignment: Alignment.center,
    //       children: [

    //         Positioned.fill(child: ClipRRect(
    //           borderRadius: BorderRadius.circular(widget.borderRadius),
    //           child: TrumpetWidget(
    //             width: widget.width,
    //             height: widget.height,
    //             playing: widget.isBlur,
    //           ),
    //         )),

    //         // 模糊效果
    //         AnimatedBuilder(
    //           animation: _blurAnimation,
    //           builder: (context, _) {
    //             return Positioned(
    //               child: BackdropFilter(
    //                 filter: ImageFilter.blur(
    //                   sigmaX: Dimens.dn_40.wMin,
    //                   sigmaY: Dimens.dn_50.wMin,
    //                 ),
    //                 child: Container(
    //                   color: Colors.black.withOpacity(_blurAnimation.value), // 半透明遮罩层
    //                 ),
    //               ),
    //             );
    //           },
    //         ),

    //         Center(
    //           child: ClipRRect(
    //             borderRadius: BorderRadius.circular(widget.borderRadius),
    //             child: TrumpetWidget(
    //               width: widget.width,
    //               height: widget.height,
    //               playing: widget.isBlur,
    //             ),
    //           ),
    //         )
    //       ],
    //     ),
    //   );
    // }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: widget.width,
      height: widget.height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(widget.borderRadius),
        color: Colors.transparent,
        border: Border.all(
          color: Colours.yellow_FF702C.withValues(alpha:  widget.isBlur ? 1 : 0.5),
          width: widget.isBlur ? Dimens.dn_5 : 1,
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
            color: Colours.yellow_FF6922,
            offset: const Offset(0, 0),
            blurRadius: widget.isBlur ? Dimens.dn_8 : Dimens.dn_7_5,
            spreadRadius: 0,
            blurStyle: BlurStyle.outer,
          ),
        ],
      ),
      child: child,
    );
  }

  void _handleAddStatusListener(AnimationStatus status) {
    // print('---😆😆播放状态status:$status😆😆---');
    if (status == AnimationStatus.completed) {
      _animationController.reverse();
    } else if (status == AnimationStatus.dismissed) {
      _animationController.forward();
    }
  }

  @override
  void didUpdateWidget(covariant TipsAudioWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isBlur != widget.isBlur) {
      if (widget.isBlur) {
        _animationController.addStatusListener(_handleAddStatusListener);
        _animationController.forward();
      } else {
        _animationController.removeStatusListener(_handleAddStatusListener);
        _animationController.reset();
      }
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }
}
