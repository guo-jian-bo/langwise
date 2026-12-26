import 'package:flutter/material.dart';

class ShakeAnimationWidget extends StatefulWidget {
  final Widget child;
  final Duration duration;
  final double shakeOffset; // 抖动偏移量
  final void Function(AnimationController)? onControllerCreated; // 回调动画控制器

  const ShakeAnimationWidget({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 500),
    this.shakeOffset = 10.0,
    this.onControllerCreated,
  });

  @override
  State<ShakeAnimationWidget> createState() => _ShakeAnimationWidgetState();
}

class _ShakeAnimationWidgetState extends State<ShakeAnimationWidget> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _shakeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );

    // 定义左右抖动的 TweenSequence
    _shakeAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.0, end: widget.shakeOffset).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 1.0,
      ),
      TweenSequenceItem(
        tween:
            Tween(begin: widget.shakeOffset, end: -widget.shakeOffset).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 2.0,
      ),
      TweenSequenceItem(
        tween: Tween(begin: -widget.shakeOffset, end: 0.0).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 1.0,
      ),
    ]).animate(_controller);

    // 回调控制器给外部组件
    if (widget.onControllerCreated != null) {
      widget.onControllerCreated!(_controller);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _shakeAnimation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(_shakeAnimation.value, 0), // 只改变水平偏移
          child: child,
        );
      },
      child: widget.child,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}
