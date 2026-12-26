
import 'dart:math';

import 'package:flutter/material.dart';

import 'svg_info_data.dart';



class SvgPathsPainter extends CustomPainter {
  
  final List<SvgPathData>? paths;
  final Size letterSize;
  final double strokeWidth;
  final Color color;

  /// 画svg
  SvgPathsPainter(this.paths, this.letterSize, this.strokeWidth, {this.color = Colors.black});

  @override
  void paint(Canvas canvas, Size size) {
    if(paths == null) return;

    final paint = Paint()
      ..color = color
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.translate((size.width - letterSize.width) / 2, (size.height - letterSize.height) / 2);
    
    for(int i = 0; i < paths!.length; i++){
      canvas.drawPath(paths![i].path, paint);
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) {
    return true;
  }
}


/// 绘制字母背景三线格
class ThreeLineGridPainter extends CustomPainter {
  final Color color;

  ThreeLineGridPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 3.0;

    double topLineY = size.height * 0.025;
    double dashedLineY = size.height * 0.35;
    double middleLineY = size.height * 0.71;
    double bottomLineY = size.height * 0.96;

    canvas.drawLine(Offset(0, topLineY), Offset(size.width, topLineY), paint);

    _drawDashedLine(canvas, paint, dashedLineY, size);

    canvas.drawLine(Offset(0, middleLineY), Offset(size.width, middleLineY), paint);

    canvas.drawLine(Offset(0, bottomLineY), Offset(size.width, bottomLineY), paint);
  }

  // 绘制虚线
  void _drawDashedLine(Canvas canvas, Paint paint, double y, Size size) {
    final dashPath = Path();
    double dashWidth = 5.0; // 虚线的长度
    double dashSpace = 8.0; // 虚线的间距
    double startX = 0.0;

    while (startX < size.width) {
      dashPath.moveTo(startX, y);
      dashPath.lineTo(startX + dashWidth, y);
      startX += dashWidth + dashSpace;
    }

    canvas.drawPath(dashPath, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false;
  }
}



class SvgGuideDashedLinePainter extends CustomPainter {
  final SvgPathData? path;
  final Size letterSize;
  final double strokeWidth;

  /// 画引导虚线
  SvgGuideDashedLinePainter(this.path, this.letterSize, this.strokeWidth);

  @override
  void paint(Canvas canvas, Size size) {
    if (path == null) return;

    final paint = Paint()
      ..color = Colors.blue
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    double dashLength = 12; // 虚线段的长度
    double dashSpacing = 8; // 虚线段之间的间隔

    // 获取路径的度量信息
    final metrics = path!.path.computeMetrics().toList();

    if(metrics.isEmpty) return;

    canvas.translate((size.width - letterSize.width) / 2, (size.height - letterSize.height) / 2);
    
    for (final metric in metrics) {
      double distance = 0.0;
      
      // 从路径的起点到终点遍历
      while (distance + 10 < metric.length) {
        final start = distance;
        final end = start + dashLength;

        // 如果 end 超过路径的总长度，调整为路径的末尾
        if (end > metric.length) {
          canvas.drawPath(
            metric.extractPath(start, metric.length),
            paint,
          );
        } else {
          // 画出虚线段
          canvas.drawPath(
            metric.extractPath(start, end),
            paint,
          );
        }

        // 更新 distance，跳过虚线段的间隔
        distance = end + dashSpacing;
      }
    }

    if(metrics.last.length > 10){
      // 绘制终点 (实心箭头)
      final endOffset = metrics.last.getTangentForOffset(metrics.last.length - 8)?.position;
      final endOffset1 = metrics.last.getTangentForOffset(metrics.last.length - 9)?.position;
      if (endOffset != null && endOffset1 != null) {
        _drawArrow(canvas, endOffset, endOffset1);
      }
    }

    

  }

  // 绘制箭头
  void _drawArrow(Canvas canvas, Offset start, Offset end) {
    // 设置三角形的边长
    double sideLength = strokeWidth + 10;
    // 计算箭头的方向（从 start 到 end）
    double angle = atan2(end.dy - start.dy, end.dx - start.dx);

    final textPainter = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: String.fromCharCode(Icons.play_arrow_rounded.codePoint),
        style: TextStyle(
          fontSize: sideLength,
          fontFamily: Icons.play_arrow_rounded.fontFamily,
          color: Colors.blue,
        ),
      ),
    );
    textPainter.layout();
    canvas.save(); // 保存当前画布状态
    canvas.translate(start.dx, start.dy); // 移动画布到中心点
    canvas.rotate(angle += pi); // 旋转画布（以弧度为单位）
    final double iconWidth = textPainter.width;
    final double iconHeight = textPainter.height;
    textPainter.paint(canvas, Offset(-iconWidth / 2, -iconHeight / 2)); // 绘制居中的图标
    canvas.restore(); // 恢复画布状态
  }

  Offset normalized(Offset offset) {
    final distance = offset.distance;
    return Offset(offset.dx / distance, offset.dy / distance);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) {
    return true;
  }
}



class UserCompleteLinePainter extends CustomPainter{
  final List<List<Offset>> points;
  final double strokeWidth;
  /// 绘制已经完成的线
  UserCompleteLinePainter(this.points, this.strokeWidth);

  @override
  void paint(Canvas canvas, Size size) {
    
    final paint = Paint()
      ..color = Colors.black
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth;

    for (int i = 0; i < points.length; i++) {
      for(int j = 0; j < points[i].length - 1; j++){
      canvas.drawLine(points[i][j], points[i][j + 1], paint);  // 绘制路径
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return true;
  }
}

class UserHandwritingPainter extends CustomPainter {
  final List<Offset> points;
  final double strokeWidth;
  final Color color;
  UserHandwritingPainter(this.points, this.strokeWidth, {this.color = Colors.white});

  @override
  void paint(Canvas canvas, Size size) {
    
    final paint = Paint()
      ..color = color
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = strokeWidth
      ..isAntiAlias = true
      ..style = PaintingStyle.stroke;  // 确保是画笔模式

    if (points.isNotEmpty) {
      Path path = Path();
      path.moveTo(points[0].dx, points[0].dy);  // 将路径起点设置为第一个点

      for (int i = 1; i < points.length; i++) {
        path.lineTo(points[i].dx, points[i].dy);  // 画线到下一个点
      }

      canvas.drawPath(path, paint);  // 绘制路径
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return true;
  }
}

class UserHandwritingCompletePainter extends CustomPainter {
  final List<Path>? points;
  final double strokeWidth;
  final Color color;
  UserHandwritingCompletePainter(this.points, this.strokeWidth, {this.color = Colors.black});

  @override
  void paint(Canvas canvas, Size size) {
    if(points == null) return;
    final paint = Paint()
      ..color = color
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = strokeWidth
      ..isAntiAlias = true
      ..style = PaintingStyle.stroke;  // 确保是画笔模式

    for(int i = 0; i < points!.length; i++){
      canvas.drawPath(points![i], paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return true;
  }
}


