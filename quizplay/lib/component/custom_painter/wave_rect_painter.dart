import 'dart:math';

import 'package:flutter/material.dart';

class WaveRectanglePainter extends CustomPainter {
  // 数据源
  final List<int> sampleData;
  final AnimationController readAnimationController;

  final AnimationController unReadAnimationController;

  // 未播过动画的矩形颜色
  Color unRead;

  // 播放过动画的矩形颜色
  Color read;

  final defaultH = 3;

  double? _tempValue;

  // 是否是线
  final bool withLine;

  // 是否波纹
  final bool withWave;

  double get maxValue {
    _tempValue ??= _maxValue(sampleData) + defaultH;
    return _tempValue!;
  }

  WaveRectanglePainter({
    required this.sampleData,
    required this.readAnimationController,
    required this.unReadAnimationController,
    required this.unRead,
    required this.read,
    this.withLine = false,
    this.withWave = true,
  }) {
    // debugPrint('---绘制初始化,withWave:$withWave, withLine:${withLine}---');
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width, size.height));
    // debugPrint('---绘制paint,withWave:$withWave, withLine:$withLine---');
    if (withWave) {
      // 波纹
      _drawGrayRect(canvas, size);
      _drawUnReadRect(canvas, size);
      _drawReadRect(canvas, size);
    }

    if (withLine) {
      // 线
      _drawWhiteLine(canvas, size);
    }
  }

  @override
  bool shouldRepaint(covariant WaveRectanglePainter oldDelegate) {
    // return this != oldDelegate;
    return true;
  }

  double _maxValue(List list) {
    if (list.isEmpty) return 0.0;
    List<double> data = [];
    for (var element in sampleData) {
      double e = element.toDouble();
      data.add(e);
    }
    var maxValue = data.first;
    for (int i = 0; i < data.length; i++) {
      if (maxValue < data[i]) {
        maxValue = data[i];
      }
    }
    return maxValue;
  }

  void _drawWhiteLine(
    Canvas canvas,
    Size size,
  ) {
    List<double> data = [];
    for (var element in sampleData) {
      double e = element.toDouble();
      data.add(e);
    }
    _lineDraw(data, size, canvas, unRead); //RectColor.green
  }

  void _drawGrayRect(
    Canvas canvas,
    Size size,
  ) {
    List<double> data = [];
    for (var element in sampleData) {
      double e = element.toDouble();
      data.add(e);
    }
    _drawRectWithData(data, size, canvas, unRead); //RectColor.green
  }

  void _drawUnReadRect(
    Canvas canvas,
    Size size,
  ) {
    List<double> data = [];
    int count = (unReadAnimationController.value * sampleData.length).toInt();
    for (int i = 0; i < count; i++) {
      double e = sampleData[i].toDouble();
      data.add(e);
    }
    _drawRectWithData(data, size, canvas, unRead.withOpacity(0.3)); // RectColor.lightred
  }

  void _drawReadRect(
    Canvas canvas,
    Size size,
  ) {
    List<double> data = [];
    int count = (readAnimationController.value * sampleData.length).toInt();
    for (int i = 0; i < count; i++) {
      double e = sampleData[i].toDouble();
      data.add(e);
    }
    _drawRectWithData(data, size, canvas, read);
  }

  void _drawRectWithData(List<double> data, Size size, Canvas canvas, Color color) {
    canvas.clipRRect(RRect.fromLTRBR(0, 0, size.width, size.height, const Radius.circular(4.0)));

    //final width = (size.width - 1 * 2 - (sampleData.length - 1) * space) /
    //(sampleData.length);
    final width = (size.width - 1 * 2) / (sampleData.length * 2);
    // (size.width - 1 * 2 - (sampleData.length - 1) * space) /
    //     (sampleData.length);

    final totalHeight = size.height / 2;

    final minWidth = width; ////2;//width;//1.0;

    final Paint paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = minWidth * 1.5 //>2?2:1
      ..color = color
      ..colorFilter = ColorFilter.mode(color, BlendMode.colorDodge)
      ..isAntiAlias = true;
    for (var i = 0; i < data.length; i += 2) {
      final element = data[i];

      final h = element * totalHeight * 0.7 / maxValue;

      final top = max(totalHeight - h, 0.0); // ; //totalHeight * 0.1);// - defaultH
      final top1 = max(totalHeight + h, 0.0); //totalHeight * 0.1);// - defaultH

      var left = i * (width + width) + 2;
      canvas.drawRRect(
          RRect.fromLTRBAndCorners(
            left,
            top,
            left + minWidth,
            top1,
          ),
          paint);
      /*canvas.drawRRect(
          RRect.fromLTRBAndCorners(
            left,
            top1,
            left + minWidth,
            totalHeight,
          ),
          paint);*/
    }
  }

  void addBezierPathWithPoints(Path path, List points) {
    for (int i = 0; i < points.length - 1; i++) {
      Offset current = points[i];
      Offset next = points[i + 1];
      if (i == 0) {
        path.moveTo(current.dx, current.dy);
        // 控制点
        double ctrlX = current.dx + (next.dx - current.dx) / 2;
        double ctrlY = next.dy;
        path.quadraticBezierTo(ctrlX, ctrlY, next.dx, next.dy);
      } else if (i < points.length - 2) {
        // 控制点 1
        double ctrl1X = current.dx + (next.dx - current.dx) / 2;
        double ctrl1Y = current.dy;
        // 控制点 2
        double ctrl2X = ctrl1X;
        double ctrl2Y = next.dy;
        path.cubicTo(ctrl1X, ctrl1Y, ctrl2X, ctrl2Y, next.dx, next.dy);
      } else {
        path.moveTo(current.dx, current.dy);
        // 控制点
        double ctrlX = current.dx + (next.dx - current.dx) / 2;
        double ctrlY = current.dy;
        path.quadraticBezierTo(ctrlX, ctrlY, next.dx, next.dy);
      }
    }
  }

  void _lineDraw(List<double> data, Size size, Canvas canvas, Color color) {
    if (data.length < 3) return;
    canvas.translate(0, size.height / 1.8);
    final Paint wavePainter = Paint()
      ..color = Colors.white //Color(0xFF1f58a1)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    Path path = Path()..moveTo(0, 0);
    List<Offset> points = [];
    points.add(const Offset(0, 0));
    int direction = 0;
    int previ = 0;
    bool flag = false;
    var e = 0;
    // debugPrint('---😆😆_lineDraw,data.length:${data.length}---');
    for (var i = 4; i < data.length; i += 2) {
      double d0 = data[i - 2];
      double d = data[i];
      final h0 = d0 / maxValue;
      final h = d / maxValue;
      if (h > 0.1 && !flag) {
        flag = true;
        direction = d - d0 > 0 ? 1 : -1;
        previ = i - 2;
        points.add(Offset(size.width / data.length * (previ - 4).toDouble(), 0));
      }
      if (!flag) continue;
      //if(h<0.1)continue;
      if (h > 0.1) e = i + 4;
      // debugPrint('---h:$h');
      //if(h<0.5&&h>0)continue;
      //if(h<0&&h>-0.5)continue;
      if (h - h0 > 0.04) {
        if (direction == -1) {
          points.add(Offset(size.width / data.length * (previ + i) / 2.toDouble(), -size.height / (i - previ)));
          previ = i;
          direction = 1;
        }
      } else if (h - h0 < -0.04) {
        if (direction == 1) {
          points.add(Offset(size.width / data.length * (previ + i) / 2.toDouble(), -size.height / (i - previ)));
          previ = i;
          direction = -1;
        }
      }
      //direction=h-h0>0?1:-1;
    }
    points.add(Offset((e + previ) / 2 / data.length * size.width, (e - previ).toDouble()));
    points.add(Offset(size.width, (e - previ).toDouble()));
    // debugPrint(('points:$points'));
    /*for(var i=0;i<points.length;i++) {
      path..lineTo(size.width / data.length*points[i].x, points[i].y);
    }*/
    addBezierPathWithPoints(path, points);

    /*for(var i=0;i<points.length-1;i+=2) {
      path.quadraticBezierTo(size.width / data.length * points[i].x, points[i].y,
          size.width / data.length * points[i+1].x, points[i + 1].y);
    }*/
    canvas.drawPath(path, wavePainter);
  }
}
