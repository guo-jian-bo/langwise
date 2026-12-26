import 'package:flutter/material.dart';

class EaseInAnimationWidget extends StatefulWidget {
  final Widget child;
  final Duration duration;
  final Duration delay;

  // 动画控制器回调给外部, 外部有需要可以控制动画
  final Function(AnimationController)? controller;
  final double from;

  const EaseInAnimationWidget(
      {super.key,
      required this.child,
      this.duration = const Duration(milliseconds: 500),
      this.delay = const Duration(milliseconds: 0),
      this.controller,
      this.from = 0.0});

  @override
  State<EaseInAnimationWidget> createState() => _EaseInAnimationWidgetState();
}

class _EaseInAnimationWidgetState extends State<EaseInAnimationWidget> with SingleTickerProviderStateMixin {
  late AnimationController controller;
  bool disposed = false;
  late Animation<double> fade;
  late Animation<double> opacity;

  final bool manualTrigger = false;
  final bool animate = true;

  final Duration delay = const Duration(milliseconds: 0);

  @override
  void initState() {
    super.initState();

    controller = AnimationController(duration: const Duration(milliseconds: 300), vsync: this);
    // controller.addStatusListener((AnimationStatus status) {
    //   print('---动画状态status:$status---');
    // });

    fade = Tween(begin: 0.0, end: 1.0).animate(CurvedAnimation(curve: Curves.easeOut, parent: controller));

    opacity = Tween<double>(begin: 0.0, end: 1)
        .animate(CurvedAnimation(parent: controller, curve: const Interval(0, 0.65)));

    Future.delayed(delay, () {
      if (!disposed) {
        controller.forward();
      }
    });

    if (widget.controller != null) {
      widget.controller!(controller);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
        animation: fade,
        builder: (BuildContext context, Widget? child) {
          return Transform.scale(
            scale: fade.value,
            child: Opacity(
              opacity: opacity.value,
              child: widget.child,
            ),
          );
        });
  }

  @override
  void dispose() {
    disposed = true;
    controller.dispose();
    super.dispose();
  }
}
