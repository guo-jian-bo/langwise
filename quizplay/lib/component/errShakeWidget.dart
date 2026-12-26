
import 'dart:math' hide log;

import 'package:flutter/material.dart';

// ignore: must_be_immutable
class ErrShakeWidget extends StatefulWidget {
  final Widget child;
  final double shakeOffset;
  final int shakeCount;
  final Duration shakeDuration;
  bool shake;
  bool scale;
  bool showAnimation;
  final bool scaleOneTime;
  ErrShakeWidget(
      {super.key,
      required this.child,
      required this.shakeOffset,
      required this.shakeCount,
      required this.shake,
      required this.scale,
      required this.showAnimation,
        required this.scaleOneTime,
      required this.shakeDuration});

  @override
  // ignore: library_private_types_in_public_api
  _ErrShakeWidgetState createState() => _ErrShakeWidgetState(shakeDuration);
}

class _ErrShakeWidgetState extends AnimationControllerState<ErrShakeWidget> {
  _ErrShakeWidgetState(super.duration);
  late final AnimationController _animationController = animationController;
  bool hadScale = false;
  late final Animation<double> _sineAnimation =
      Tween(begin: 0.0, end: 1.0).animate(
    CurvedAnimation(
      parent: _animationController,
      curve: SineCurve(count: widget.shakeCount.toDouble()),
    ),
  );

  void shake() {
    if (widget.shake) {
      if(!_animationController.isForwardOrCompleted){
        _animationController.forward(from: 0.0);
      }
      
    } else if(widget.scale){
      if(widget.scaleOneTime){
        if(!hadScale){
          _animationController.forward(from: 0.0);
          hadScale = true;
          setState(() {});
        }
      }else{
        _animationController.forward(from: 0.0);
      }
    }else{
      _animationController.reset();
    }
  }

  @override
  void initState() {
    super.initState();
    shake();
    // _animationController.addStatusListener(_updateStatus);
  }

  @override
  void didUpdateWidget(covariant ErrShakeWidget oldWidget) {
    shake();
    super.didUpdateWidget(oldWidget);
  }

  @override
  void dispose() {
    _animationController.removeStatusListener(_updateStatus);
    super.dispose();
  }

  void _updateStatus(AnimationStatus status) {
    // 3. reset animationController when the animation is complete
    if (status == AnimationStatus.completed) {
      _animationController.reset();
    }
  }

  @override
  Widget build(BuildContext context) {
    return widget.showAnimation
        ? widget.shake
            ? AnimatedBuilder(
                animation: _sineAnimation,
                builder: (context, child) {
                  final sineValue =
                      sin(3 * 2 * pi * _animationController.value);
                  return Transform.translate(
                    offset: Offset(sineValue * widget.shakeOffset, 0),
                    child: child,
                  );
                },
                child: widget.child,
              )
            : buildRightScaleWidget()
        : widget.child;
  }

  Widget buildRightScaleWidget() {
    return widget.scale
        ? ScaleTransition(
            child: widget.child,
            scale: CurvedAnimation(
                parent: _animationController, curve: Curves.bounceInOut))
        : widget.child;
  }
}

class SineCurve extends Curve {
  SineCurve({this.count = 3});

  final double count;

  // 2. override transformInternal() method
  @override
  double transformInternal(double t) {
    return sin(count * 2 * pi * t);
  }
}

abstract class AnimationControllerState<T extends StatefulWidget>
    extends State<T> with SingleTickerProviderStateMixin {
  AnimationControllerState(this.animationDuration);

  final Duration animationDuration;
  late final animationController =
      AnimationController(vsync: this, duration: animationDuration);

  @override
  void dispose() {
    animationController.dispose();
    super.dispose();
  }
}
