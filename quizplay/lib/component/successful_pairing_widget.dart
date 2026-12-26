import 'package:flutter/material.dart';

import 'custom_painter/gradient_border_painter.dart';

class SuccessfulPairingWidget extends StatefulWidget {
  /// 成功的对号 / 错号
  final double borderRadius;
  final double width;
  final double height;
  final bool scale;
  final bool success;
  const SuccessfulPairingWidget({
    super.key, 
    this.borderRadius = 30, 
    this.width = 200, 
    this.height = 200,
    this.scale = false, 
    this.success = true 
  });

  @override
  State<SuccessfulPairingWidget> createState() => _SuccessfulPairingWidgetState();
}

class _SuccessfulPairingWidgetState extends State<SuccessfulPairingWidget> {
  bool showBox = false;
  bool boxScale = false;
  bool checkScale = false;

  @override
  void didUpdateWidget(covariant SuccessfulPairingWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if(widget.scale != oldWidget.scale){
      showBox = widget.scale;
      if(mounted) setState(() {});
      Future.delayed(const Duration(milliseconds: 1), (){
        boxScale = widget.scale;
        if(mounted) setState(() {});
        Future.delayed(const Duration(milliseconds: 300), (){
          checkScale = widget.scale;
          if(mounted) setState(() {});
        });
      });
      
    }
  }


  @override
  Widget build(BuildContext context) {
    String image = "assets/images/successful_pairing_check.png";
    Color borderColor = const Color(0xff3CE588).withOpacity(0.4);
    List<Color> backColors = [
      const Color.fromRGBO(53, 80, 67, 1),
      const Color.fromRGBO(38, 37, 33, 1),
    ];
    if(!widget.success){
      image = "assets/images/error_pairing_check.png";
      borderColor = const Color(0xffFF3546).withOpacity(0.4);
      backColors = [
        const Color.fromRGBO(83, 42, 57, 1),
        const Color.fromRGBO(37, 32, 51, 1),
      ];
    }


    return Visibility(
      visible: showBox,
      child: AnimatedScale(
        duration: const Duration(milliseconds: 200),
        scale: boxScale ? 1 : 0,
        curve: boxScale ? Curves.bounceOut : Curves.linear,
        child: CustomPaint(
          painter: GradientBorderPainter(
            strokeWidth: 3,
            radius: BorderRadius.circular(widget.borderRadius),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                borderColor,
                Colors.white.withOpacity(0),
              ],
            ),
          ),
          child: Container(
            width: widget.width,
            height: widget.height,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.borderRadius),
              gradient: RadialGradient(
                radius: 0.6,
                colors:  backColors,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.25),
                  blurRadius: 11.7,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: AnimatedScale(
              duration: const Duration(milliseconds: 200),
              scale: checkScale ? 1 : 0,
              curve: checkScale ? Curves.bounceOut : Curves.linear,
              child: Image.asset(
                image,
                package: "quiz_play",
                width: widget.width / 2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}