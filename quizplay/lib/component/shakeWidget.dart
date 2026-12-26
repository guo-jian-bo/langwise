

import 'dart:math';

import 'package:flutter/material.dart';

class ShakeWidget extends StatefulWidget {
  final Duration duration;
  final Widget child;
  final bool repeat;
  final bool isRight;
  final bool isShake;
  final double? start;

  const ShakeWidget({
    super.key,
    this.duration = const Duration(milliseconds: 500),
    required this.child,
    required this.repeat,
    required this.isRight,
    required this.isShake,
    this.start = 0.0,
  });

  @override
  State<ShakeWidget> createState() => ShakeWidgetState();
}

class ShakeWidgetState extends State<ShakeWidget>
    with TickerProviderStateMixin {
  double shake(double animation) => sin(animation * pi * 4);

  @override
  void didUpdateWidget(covariant ShakeWidget oldWidget) {
    if (oldWidget.repeat != widget.repeat) {
      if (widget.repeat) {
        _controller.forward();
        _controller.reverse();
        //repeat(reverse: true);
      } else {
        _controller.forward(from: 1.0);
      }
    }
    super.didUpdateWidget(oldWidget);
  }

  late AnimationController _controller;
  final Tween<double> _tween = Tween(begin: 0, end: 1);

  @override
  void initState() {
    _controller = AnimationController(duration: widget.duration, vsync: this);
    _controller.forward(from: widget.start);
    _controller.addListener(() {
      if (_controller.status == AnimationStatus.completed) {
        debugPrint("stop------");
        _controller.stop();
      }
    });
    super.initState();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget get vibrate => AnimatedBuilder(
        animation: _controller,
        child: widget.child,
        builder: (context, child) {
          final sineValue = sin(3 * 2 * pi * _controller.value);
          return Transform.translate(
            offset: Offset(sineValue * 10, 0),
            child: child,
          );
        },
      );
  Widget get getshake => TweenAnimationBuilder<double>(
        tween: _tween,
        duration: widget.duration,
        builder: (context, animation, child) => ScaleTransition(
            scale: _tween.animate(CurvedAnimation(
              parent: _controller,
              curve: widget.isRight
                  ? Curves.elasticOut
                  : Curves.fastLinearToSlowEaseIn,
              //elasticOut
            )),
            child: child),
        child: widget.child,
      );
  @override
  Widget build(BuildContext context) {
    return widget.isShake ? getshake : vibrate;
  }
}
