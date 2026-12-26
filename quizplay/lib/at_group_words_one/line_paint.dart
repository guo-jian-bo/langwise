import 'package:flutter/material.dart';


class LinePainter2 extends CustomPainter {
  Offset lastP;
  Offset firstP;
  bool isRight;
  double strokeWidth;
  //List<LinePositionModel> lines;
  Color color;

  LinePainter2(
      {//required this.lines,
        required this.isRight,
        required this.strokeWidth,
      required this.lastP,
      required this.firstP,
      required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    //for (var l in lines) {
      if (!isRight) {
        Paint _paint = Paint()
          ..color = color
          ..strokeCap = StrokeCap.round
          ..strokeWidth = this.strokeWidth;
        canvas.drawLine(
            Offset(firstP.dx, firstP.dy), Offset(lastP.dx, lastP.dy), _paint);
      } else {
        Paint _paint = Paint()
          ..color = Colors.green
          ..strokeCap = StrokeCap.round
          ..strokeWidth = this.strokeWidth;
        canvas.drawLine(
            Offset(firstP.dx, firstP.dy), Offset(lastP.dx, lastP.dy), _paint);
      }
    //}
  }

  @override
  bool shouldRepaint(LinePainter2 oldDelegate) {
    return true;
  }
}

