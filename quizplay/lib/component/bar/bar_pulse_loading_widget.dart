import 'package:flutter/material.dart';
import 'dart:math' as math;

import 'package:quiz_play/component/bar/bar.dart';

class BarPulseLoadingWidget extends StatefulWidget {
  final double barWidth;
  final double barHeight;
  final Color barColor;
  final BorderRadiusGeometry borderRadius;
  final Duration duration;
  final Curve curve;

  const BarPulseLoadingWidget(
      {super.key,
      this.barWidth = 2.0,
      this.barHeight = 15.0,
      this.barColor = Colors.white,
      this.borderRadius = const BorderRadius.only(topLeft: Radius.circular(3), topRight: Radius.circular(3)),
      this.duration = const Duration(milliseconds: 700),
      this.curve = Curves.linear});

  @override
  State<BarPulseLoadingWidget> createState() => _BarPulseLoadingWidgetState();
}

class _BarPulseLoadingWidgetState extends State<BarPulseLoadingWidget> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    _controller = AnimationController(vsync: this, duration: widget.duration)..repeat();
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: List.generate(3, (index) {
        return ScaleTransition(
          scale: DelayTween(begin: 1.5, end: 2.5, delay: index * 0.2)
              .animate(CurvedAnimation(parent: _controller, curve: widget.curve)),
          child: Bar(
            color: widget.barColor,
            width: widget.barWidth,
            borderRadius: widget.borderRadius,
            height: widget.barHeight,
          ),
        );
      }),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}

class DelayTween extends Tween<double> {
  final double delay;

  DelayTween({required double begin, required double end, required this.delay}) : super(begin: begin, end: end);

  @override
  double lerp(double t) {
    return super.lerp((math.sin((t - delay) * 2 * math.pi) + 1) / 2);
  }

  @override
  double evaluate(Animation<double> animation) => lerp(animation.value);
}
