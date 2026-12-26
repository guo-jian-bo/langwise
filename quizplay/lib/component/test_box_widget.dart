
import 'package:flutter/material.dart';

/// 测试组件封装。
class TestBoxWidget extends StatelessWidget {
  /// 被包装的子组件。
  final Widget child;

  /// 测试唯一标识。
  final String id;

  /// 组件语义文案。
  final String? label;

  /// 创建测试组件封装。
  const TestBoxWidget({super.key, required this.child, required this.id, this.label});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: id,
      label: label,
      child: KeyedSubtree(
        key: ValueKey<String>(id),
        child: child,
      ),
    );
  }
}
