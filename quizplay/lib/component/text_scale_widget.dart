import 'package:flutter/material.dart';

class TextScaleWidget extends StatefulWidget {
  final Widget? child;
  final bool isScale;
  final ValueChanged<AnimationController>? onControllerCallback;

  const TextScaleWidget({super.key, this.child, this.isScale = false, this.onControllerCallback});

  @override
  State<TextScaleWidget> createState() => _TextScaleWidgetState();
}

class _TextScaleWidgetState extends State<TextScaleWidget> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;

  // 缩放动画对象
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _initAnimation();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (BuildContext context, Widget? child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: child,
          );
        },
        child: widget.child);
  }

  void _initAnimation() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    // 交错动画
    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween:
            Tween(begin: 1.0, end: 1.2).chain(CurveTween(curve: const Interval(0.0, 0.5, curve: Curves.easeInOut))),
        weight: 5,
      ),
      TweenSequenceItem(
        tween:
            Tween(begin: 1.2, end: 1.0).chain(CurveTween(curve: const Interval(0.5, 1.0, curve: Curves.easeInOut))),
        weight: 5,
      ),
    ]).animate(_animationController);

    if (widget.onControllerCallback != null) {
      widget.onControllerCallback!.call(_animationController);
    }
  }

  @override
  void didUpdateWidget(covariant TextScaleWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isScale != oldWidget.isScale) {
      if (widget.isScale) {
        _animationController.forward();
      } else {
        _animationController.reset();
      }
    }
  }

  @override
  void dispose() {
    super.dispose();
    _animationController.dispose();
  }
}
