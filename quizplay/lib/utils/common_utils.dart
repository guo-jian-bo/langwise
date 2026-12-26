import 'package:flutter/material.dart';

class CommonUtils {
  // 获取组件的位置/尺寸
  static ({Size size, Offset globalPosition, Offset localPosition}) getSizeAndPosition(GlobalKey globalKey) {
    // 使用 RenderBox 获取尺寸和位置
    final RenderBox? renderBox = globalKey.currentContext?.findRenderObject() as RenderBox?;
    Size size = Size.zero;
    Offset childGlobalPosition = Offset.zero, localPosition = Offset.zero;
    if (renderBox != null) {
      size = renderBox.size;
      // 全局坐标
      childGlobalPosition = renderBox.localToGlobal(Offset.zero);
      //  获取父容器的全局坐标
      final RenderBox parentRenderBox = globalKey.currentContext!.findRenderObject()!.parent as RenderBox;
      final Offset parentGlobalPosition = parentRenderBox.localToGlobal(Offset.zero);
      // 计算相对于父容器的局部坐标
      localPosition = childGlobalPosition - parentGlobalPosition;
      // print(
      //     '---😆😆CommonUtils,获取组件的位置/尺寸, 子组件childGlobalPosition:$childGlobalPosition, parentGlobalPosition:$parentGlobalPosition😆😆---');
    }

    return (size: size, globalPosition: childGlobalPosition, localPosition: localPosition);
  }
}
