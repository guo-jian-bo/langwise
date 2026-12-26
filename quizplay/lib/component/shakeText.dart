import 'package:flutter/material.dart';

@immutable
class ShakeTxt extends StatefulWidget {
  final Duration duration;
  final Widget child;
  final bool repeat;

  const ShakeTxt({
    super.key,
    this.duration = const Duration(milliseconds: 500),
    required this.child,
    required this.repeat,
  });

  @override
  State<ShakeTxt> createState() => ShakeTxtState();
}

class ShakeTxtState extends State<ShakeTxt> with TickerProviderStateMixin {
  @override
  void didUpdateWidget(covariant ShakeTxt oldWidget) {
    if (oldWidget.repeat != widget.repeat) {
      if (widget.repeat) {
        repeatOnce();
      }
    }
    super.didUpdateWidget(oldWidget);
  }

  void repeatOnce() async {
    await _animationController.forward();
    await _animationController.reverse();
  }

  late Animation<double> _angleAnimation;
  final double _shakeRange = 0.5;
  late AnimationController _animationController;

  @override
  void initState() {
    _animationController = AnimationController(
        duration: const Duration(milliseconds: 200), vsync: this);

    _angleAnimation = TweenSequence<double>([
      ///TweenSequenceItem来组合其他的Tween
      TweenSequenceItem<double>(
          tween: Tween(begin: 0, end: _shakeRange), weight: 1),
      TweenSequenceItem<double>(
          tween: Tween(begin: _shakeRange, end: 0), weight: 2),
      TweenSequenceItem<double>(
          tween: Tween(begin: 0, end: -_shakeRange), weight: 3),
      TweenSequenceItem<double>(
          tween: Tween(begin: -_shakeRange, end: 0), weight: 4),
    ]).animate(_animationController);
    super.initState();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _angleAnimation,
      builder: (BuildContext context, Widget? child) {
        return Transform(

            ///构建Matrix4
            transform: Matrix4.rotationZ(_angleAnimation.value),

            ///中心对齐
            alignment: Alignment.center,
            child: widget.child);
      },
    );
  }
}
