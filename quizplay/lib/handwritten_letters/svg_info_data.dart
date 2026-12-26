import 'package:flutter/material.dart';

class SvgInfoData{
  List<SvgPathData>? paths;
  List<List<Offset>>? offsetPaths;
  double? width;
  double? height;
  
  SvgInfoData({
    this.paths,
    this.offsetPaths,
    this.width,
    this.height,
  });
}

class SvgPathData{
  Path path;
  double? strokeWidth;
  StrokeCap? strokeLinecap;
  Color? color;
  SvgPathData({
    required this.path,
    this.strokeWidth,
    this.color,
    this.strokeLinecap,
  });
}