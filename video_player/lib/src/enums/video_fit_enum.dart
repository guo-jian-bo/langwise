import 'package:flutter/material.dart';

enum VideoFitEnum{

  /// 适配视频
  contain("contain", BoxFit.contain, "适配"),
  /// 拉伸视频
  fill("fill", BoxFit.fill, "拉伸"),
  /// 填充视频
  cover("cover", BoxFit.cover, "填充"),
  // 宽度适配
  fitWidth("fitWidth", BoxFit.fitWidth, "宽度适配"),
  /// 高度适配
  fitHeight("fitHeight", BoxFit.fitHeight, "高度适配");

  const VideoFitEnum(this.value, this.boxFit, this.name);

  final String value;
  final BoxFit boxFit;
  final String name;

  factory VideoFitEnum.fromValue(String value) {
    for (VideoFitEnum fit in VideoFitEnum.values) {
      if (fit.value == value) {
        return fit;
      }
    }
    return VideoFitEnum.contain;
  }

}