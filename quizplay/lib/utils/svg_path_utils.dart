
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:svg_path_parser/svg_path_parser.dart';
import 'package:xml/xml.dart' as xml;

import '../handwritten_letters/svg_info_data.dart';

/// 用来解析svg
class SvgPathUtils{
  static Color? _parseSvgColor(String? value) {
    if (value == null) return null;
    final v = value.trim();
    if (v.isEmpty) return null;
    if (v == 'none') return null;
    if (v.startsWith('#')) {
      final hex = v.substring(1);
      if (hex.length == 6) {
        final parsed = int.tryParse(hex, radix: 16);
        if (parsed == null) return null;
        return Color(0xFF000000 | parsed);
      }
      if (hex.length == 8) {
        final parsed = int.tryParse(hex, radix: 16);
        if (parsed == null) return null;
        return Color(parsed);
      }
    }
    return null;
  }


  /// 获取svg的路径
  static Future<SvgInfoData?> getSvgPaths(String svgPath, {double scale = 1}) async{
    try {
      // 读取 assets 中的 SVG 文件
      String svgString = await rootBundle.loadString(svgPath);
      // 解析 SVG 文件为 XML
      xml.XmlDocument document = xml.XmlDocument.parse(svgString);
      // 提取所有 <path> 元素的 d 属性（即路径数据）
      List<xml.XmlElement> info = document.findAllElements('path').toList();


      List<SvgPathData> paths = [];

      // 将每个 <path> 的 d 属性转换为 Flutter Path 对象
      // 提取路径的 d 属性和 stroke-width
      for (var pathElement in info) {
        String pathData = pathElement.getAttribute('d') ?? '';
        String? strokeWidthString = pathElement.getAttribute('stroke-width');
        double strokeWidth = strokeWidthString != null
            ? double.tryParse(strokeWidthString) ?? 1.0
            : 1.0; // 如果没有指定，默认为 1.0

        String? strokeLinecap = pathElement.getAttribute("stroke-linecap");
        StrokeCap? strokeCap;
        if(strokeLinecap == "round"){
          strokeCap = StrokeCap.round;
        }

        paths.add(SvgPathData(
          path: parseSvgPath(pathData),
          strokeWidth: strokeWidth,
          color: _parseSvgColor(pathElement.getAttribute('fill')) ??
              _parseSvgColor(pathElement.getAttribute('stroke')),
          strokeLinecap: strokeCap,
        ));
      }

      // 提取 width 和 height 属性
      String? widthString = document.rootElement.getAttribute('width');
      String? heightString = document.rootElement.getAttribute('height');

      double widthDouble = double.parse(widthString??"0");
      double heightDouble = double.parse(heightString??"0");

      widthDouble = widthDouble * scale;
      heightDouble = heightDouble * scale;

      paths = scaleSvgPath(paths, scale);

      SvgInfoData resSvgInfoData = SvgInfoData(
        paths: paths,
        offsetPaths: convertPathToOffsets(paths),
        // width: double.tryParse(widthString??""),
        // height: double.tryParse(heightString??""),
        width: widthDouble,
        height: heightDouble,
      );

    return resSvgInfoData;
    } catch (e) {
      return null;
    }
  }

  /// 将Path转换为Offset
  static List<List<Offset>> convertPathToOffsets(List<SvgPathData> paths) {
    List<List<Offset>> offsets = [];
    
    for (var path in paths) {
      // 假设每个路径是由一系列直线和曲线段组成
      path.path.computeMetrics().forEach((pathMetric) {
        final segmentOffsets = <Offset>[];  // 存储当前路径段的 Offset

        for (var i = 0; i < pathMetric.length; i++) {
          final position = pathMetric.getTangentForOffset(i.toDouble())?.position;
          if (position != null) {
            segmentOffsets.add(position);
          }
        }

        if (segmentOffsets.isNotEmpty) {
          offsets.add(segmentOffsets);
        }
      });
    }

    return offsets;
  }



  static List<SvgPathData> scaleSvgPath(List<SvgPathData> paths, double scale) {
   // 找出所有路径的总边界
    Rect totalBounds = Rect.zero;
    for (var path in paths) {
      Rect bounds = path.path.getBounds();
      if (totalBounds == Rect.zero) {
        totalBounds = bounds;
      } else {
        totalBounds = totalBounds.expandToInclude(bounds);
      }
    }
    
    
    // 计算需要的额外偏移以确保路径从(0,0)开始
    double offsetX = -totalBounds.left * scale;
    
    // 对每个路径进行缩放
    paths = paths.map((path) {
      Matrix4 matrix = Matrix4.identity();
      matrix.setEntry(0, 0, scale);
      matrix.setEntry(1, 1, scale);
      matrix.setEntry(0, 2, offsetX);  // X轴平移
      
      Path transform = path.path.transform(matrix.storage);
      return path..path = transform;
    }).toList();
    
    return paths;
}


}
