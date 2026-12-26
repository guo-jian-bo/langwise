import 'package:flutter/material.dart';

class SlideAnimationWidget extends StatefulWidget {
  final Widget child;
  final bool isOpen;
  final ValueChanged<AnimationController>? onController;

  const SlideAnimationWidget({super.key, required this.child, required this.isOpen, this.onController});

  @override
  State createState() => _SlideAnimationWidgetState();
}

class _SlideAnimationWidgetState extends State<SlideAnimationWidget> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _animation;

  @override
  void initState() {
    _controller = AnimationController(vsync: this, duration: Duration(milliseconds: 500));
    _animation = Tween<Offset>(begin: Offset(1, 0), end: Offset(0, 0))
        .animate(CurvedAnimation(parent: _controller, curve: Curves.ease));
    // _controller.forward();
    if (widget.onController != null) {
      widget.onController!.call(_controller);
    }
    super.initState();
  }

  @override
  void didUpdateWidget(covariant SlideAnimationWidget oldWidget) {
    if (!widget.isOpen) {
      _controller.reverse();
    }
    super.didUpdateWidget(oldWidget);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // return AnimatedBuilder(animation: animation, builder: (BuildContext context, Widget? child) {
    //   return Matrix4.translation(x, y, z)
    // });
    // 平移动画
    return SlideTransition(
      position: _animation,
      transformHitTests: true,
      child: widget.child,
    );
  }
}
