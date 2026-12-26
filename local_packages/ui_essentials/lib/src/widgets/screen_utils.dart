import 'dart:math';
import 'package:flutter/material.dart';

class ScreenUtils {
  // 单例实例
  static final ScreenUtils _instance = ScreenUtils._internal();

  static const Size _defaultDesignSize = Size(1920, 1080);

  // 当前设计尺寸（默认值为 1920x1080）
  Size _designSize = _defaultDesignSize;

  // 缓存屏幕适配比例，避免每次都计算
  double _minScale = 1.0, _maxScale = 1.0, _scaleWidth = 1.0, _scaleHeight = 1.0;

  // 私有构造函数，防止外部实例化
  ScreenUtils._internal();

  // 获取单例实例
  factory ScreenUtils({Size? designSize}) {
    if (designSize != null) {
      // 如果传入了 designSize，则使用传入的值，否则使用默认的设计尺寸
      _instance._designSize = designSize;
    }
    return _instance;
  }

  // 初始化方法，用于设置适配比例
  void initialize(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    double screenHeight = MediaQuery.of(context).size.height;

    double scaleWidth = screenWidth / _designSize.width;
    double scaleHeight = screenHeight / _designSize.height;

    _scaleWidth = scaleWidth;
    _scaleHeight = scaleHeight;
    // 缓存计算出的适配比例，取较小的比例，确保内容不会被拉伸
    _minScale = min(scaleWidth, scaleHeight);
    _maxScale = max(scaleWidth, scaleHeight);
  }

  // 获取当前适配最小比例
  double get minScale => _minScale;

  // 获取当前适配最大比例
  double get maxScale => _maxScale;

  // 获取适配后的尺寸（最小宽度）
  double getMinScaledWidth(num originalWidth) => originalWidth * _minScale;

  // 获取适配后的尺寸（最大宽度）
  double getMaxScaledWidth(num originalWidth) => originalWidth * _maxScale;

  // 获取适配后的尺寸（最小宽度）
  double getScaledWidth(num originalWidth) => originalWidth * _scaleWidth;

  // 获取适配后的尺寸（高度）
  double getScaledHeight(num originalHeight) => originalHeight * _scaleHeight;

  // 检查当前屏幕方向（横屏或竖屏）
  bool isLandscape(BuildContext context) {
    return MediaQuery.of(context).orientation == Orientation.landscape;
  }

  // 获取设备的像素密度
  double getDevicePixelRatio(BuildContext context) {
    return MediaQuery.of(context).devicePixelRatio;
  }
}
