
import 'package:flutter/material.dart';

class TapScaleWidget extends StatefulWidget {
  final Widget child;
  final double sclae;
  final int milliseconds;
  final HitTestBehavior? behavior;
  final Color? backColor;
  final double borderRadius;
  final void Function()? onTap;
  final void Function()? onLongPress;
  /// 点击放大的按钮
  const TapScaleWidget({
    super.key, 
    required this.child, 
    this.sclae = 1.2, 
    this.onTap, 
    this.milliseconds = 100, 
    this.backColor, 
    this.behavior, 
    this.onLongPress, 
    this.borderRadius = 0,
  });

  @override
  State<TapScaleWidget> createState() => _TapScaleWidgetState();
}

class _TapScaleWidgetState extends State<TapScaleWidget> {
  bool isTap = false;
  bool isHover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: widget.onTap == null ? MouseCursor.uncontrolled : SystemMouseCursors.click,
      onEnter: (e){
        isHover = true;
        if(mounted) setState(() {});
      },
      onExit: (e){
        isHover = false;
        if(mounted) setState(() {});
      },
      child: GestureDetector(
        behavior: widget.behavior,
        onTapDown: widget.onTap == null ? null : (details) {
          if(widget.onTap == null) return;
          isTap = true;
          if(mounted) setState(() {});
        },
        onTapCancel: widget.onTap == null ? null : () {
          Future.delayed(Duration(milliseconds: widget.milliseconds), (){
            isTap = false;
            if(mounted) setState(() {});
          });
        },
        onTapUp: widget.onTap == null ? null : (details) {
          Future.delayed(Duration(milliseconds: widget.milliseconds), (){
            isTap = false;
            if(mounted) setState(() {});
          });
          widget.onTap?.call();
        },
        onLongPress: widget.onLongPress,
        child: AnimatedScale(
          scale: isTap ? widget.sclae : 1,
          duration: Duration(milliseconds: widget.milliseconds),
          child: AnimatedContainer(
            duration: Duration(milliseconds: widget.milliseconds),
            decoration: BoxDecoration(
              color: widget.backColor?.withValues(alpha: isTap || isHover ? 1 : 0),
              borderRadius: BorderRadius.circular(widget.borderRadius),
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}