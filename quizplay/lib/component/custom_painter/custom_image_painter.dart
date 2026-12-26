import 'dart:ui' as ui;

import 'package:flutter/material.dart';

class CustomImagePainter{
  /// 创建圆角下划线图片
  static Future<ui.Image> createRoundedLineImage(Color color, double width, double height, double radius) async {
    // 使用更高分辨率进行绘制，然后缩小，以获得更平滑的效果
    const scale = 3.0;
    final scaledWidth = (width * scale).toInt();
    final scaledHeight = (height * scale).toInt();
    final scaledRadius = radius * scale;
    
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true // 启用抗锯齿
      ..filterQuality = FilterQuality.high; // 使用高质量滤镜
    
    final rect = Rect.fromLTWH(0, 0, scaledWidth.toDouble(), scaledHeight.toDouble());
    final rRect = RRect.fromRectAndRadius(rect, Radius.circular(scaledRadius));
    canvas.drawRRect(rRect, paint);
    
    final picture = recorder.endRecording();
    final image = await picture.toImage(scaledWidth, scaledHeight);
    
    // 如果需要，可以在这里将高分辨率图像缩小到原始尺寸
    // 但通常不需要，因为DecorationImage会自动处理缩放
    
    return image;
  }

  /// 将图片转换为DecorationImage
  static Future<DecorationImage> getRoundedLineDecorationImage(Color color, double width, double height, double radius) async {
    final image = await createRoundedLineImage(color, width, height, radius);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    final bytes = byteData!.buffer.asUint8List();
    return DecorationImage(
      image: MemoryImage(bytes),
      fit: BoxFit.fitWidth,
      alignment: Alignment.bottomCenter,
    );
  }
}