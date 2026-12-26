
import 'dart:ui';

import 'package:flutter/material.dart';

import 'custom_painter/gradient_border_painter.dart';

class GlassEffectWidget extends StatefulWidget {
  final Widget child;
  final double width;
  final double height;
  final bool showBack;
  final double borderRadius;
  /// 背景玻璃效果
  const GlassEffectWidget({
    super.key, 
    required this.child, 
    required this.width, 
    required this.height, 
    this.showBack = false, 
    this.borderRadius = 0,
  });

  @override
  State<GlassEffectWidget> createState() => _GlassEffectWidgetState();
}

class _GlassEffectWidgetState extends State<GlassEffectWidget> {
  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: !widget.showBack ? null : GradientBorderPainter(
        strokeWidth: 1.5,
        radius: BorderRadius.circular(widget.borderRadius),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withOpacity(0.219),
            Colors.white.withOpacity(0.0979),
            Colors.white.withOpacity(0.24),
          ],
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.borderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: widget.showBack ? 1.0 : 0, sigmaY: widget.showBack ? 1.0 : 0),
          child: SizedBox(
            width: widget.width,
            height: widget.height,
            child: AnimatedContainer(
              duration: Duration(milliseconds: widget.showBack ? 200 : 0),
              alignment: Alignment.center,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(widget.borderRadius),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    widget.showBack ? Colors.white.withOpacity(0.13) : Colors.white.withOpacity(0),
                    Colors.white.withOpacity(0),
                  ],
                ),
              ),
              child: widget.child,
            ),
          ),
        ),
      ),
    );

    
  }
}