import 'package:flutter/material.dart';

class IconButtonWidget extends StatefulWidget {
  final String img;
  final double imgSize;
  final double boxSize;
  final double imgTapSize;
  final void Function()? onTap;
  const IconButtonWidget({
    super.key, 
    required this.img, 
    required this.imgSize, 
    required this.boxSize, 
    required this.imgTapSize, 
    this.onTap,
  });

  @override
  State<IconButtonWidget> createState() => _IconButtonWidgetState();
}

class _IconButtonWidgetState extends State<IconButtonWidget> {
  bool _tap = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onLongPress: (){},
        onDoubleTap: (){},
        onTapDown: (details) {
          _tap = true;
          if(mounted) setState(() {});
        },
        onTapUp: (details) {
          _tap = false;
          if(mounted) setState(() {});
          widget.onTap?.call();
        },
        onTapCancel: () {
          _tap = false;
          if(mounted) setState(() {});
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 50),
          width: widget.boxSize,
          height: widget.boxSize,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: _tap ? 0.16 : 0),
          ),
          child: AnimatedScale(
            duration: const Duration(milliseconds: 50),
            scale: _tap ? widget.imgTapSize / widget.imgSize : 1,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 100),
              child: Image.asset(
                widget.img,
                package: "video_player",
                key: ValueKey(widget.img),
                width: widget.imgSize,
                height: widget.imgSize,
              ),
            ),
          ),
        ),
      ),
    );
  }
}