import 'dart:math';

import 'package:flutter/material.dart';

class CustomPoint<T> {
  final T x;
  final T y;

  CustomPoint(this.x, this.y);
}

class Polygon {
  final CustomPoint<num> nw;
  final CustomPoint<num> ne;
  final CustomPoint<num> se;
  final CustomPoint<num> sw;

  Polygon(this.nw, this.ne, this.se, this.sw);

  List<CustomPoint<num>> get points => [nw, ne, se, sw];
}

// 获取旋转后的四个顶点
List<CustomPoint<double>> getRotatedVertices(Rect rect, double angle) {
  /*
    因为Transform.rotate通过围绕中心的旋转来转换其子项。
    所以获取获取矩形的中心点
    */
  double centerX = (rect.left + rect.right) / 2;
  double centerY = (rect.top + rect.bottom) / 2;

  // 获取矩形四个角
  List<CustomPoint<double>> originalVertices = [
    CustomPoint(rect.left, rect.top), // 左上角
    CustomPoint(rect.right, rect.top), // 右上角
    CustomPoint(rect.right, rect.bottom), // 右下角
    CustomPoint(rect.left, rect.bottom), // 左下角
  ];

  // 计算旋转后的顶点
  List<CustomPoint<double>> rotatedVertices = [];
  for (var vertex in originalVertices) {
    // 使用矩阵旋转公式计算旋转后的坐标
    rotatedVertices.add(_rotatePoint(vertex, CustomPoint(centerX, centerY), angle));
  }

  return rotatedVertices;
}

// 计算一个点绕中心点旋转后的新坐标
CustomPoint<double> _rotatePoint(CustomPoint<double> point, CustomPoint<double> center, double angle) {
  final double cosAngle = cos(angle);
  final double sinAngle = sin(angle);

  // 将点移到原点
  double dx = point.x - center.x;
  double dy = point.y - center.y;

  // 旋转公式
  double newX = cosAngle * dx - sinAngle * dy + center.x;
  double newY = sinAngle * dx + cosAngle * dy + center.y;

  return CustomPoint(newX, newY);
}

bool overlap(Polygon a, Polygon b) {
  // 遍历两个多边形（矩形）的每一条边
  for (int x = 0; x < 2; x++) {
    final Polygon polygon = (x == 0) ? a : b;

    for (int i1 = 0; i1 < polygon.points.length; i1++) {
      final int i2 = (i1 + 1) % polygon.points.length;
      final CustomPoint<num> p1 = polygon.points[i1];
      final CustomPoint<num> p2 = polygon.points[i2];

      // 计算边的法线：垂直于该边的方向
      final CustomPoint<num> normal = CustomPoint<num>(p2.y - p1.y, p1.x - p2.x);

      double minA = double.infinity;
      double maxA = double.negativeInfinity;

      // 计算多边形 A 在该法线上的投影
      for (CustomPoint<num> p in a.points) {
        final num projected = normal.x * p.x + normal.y * p.y;

        if (projected < minA) minA = projected.toDouble();
        if (projected > maxA) maxA = projected.toDouble();
      }

      double minB = double.infinity;
      double maxB = double.negativeInfinity;

      // 计算多边形 B 在该法线上的投影
      for (CustomPoint<num> p in b.points) {
        final num projected = normal.x * p.x + normal.y * p.y;

        if (projected < minB) minB = projected.toDouble();
        if (projected > maxB) maxB = projected.toDouble();
      }

      // 如果在某条法线上，两个矩形的投影没有重叠，则返回 false
      if (maxA < minB || maxB < minA) return false;
    }
  }

  return true;
}

/*
https://stackoverflow.com/questions/10962379/how-to-check-intersection-between-2-rotated-rectangles
 */
