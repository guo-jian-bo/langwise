import 'dart:ui';

extension OffsetExtension on Offset {
  /// 归一化向量，返回单位向量
  Offset normalize() {
    double length = distance; // 向量的长度
    if (length == 0) return Offset.zero; // 避免除以零
    return this / length; // 使用 Offset 的除法运算符
  }
}