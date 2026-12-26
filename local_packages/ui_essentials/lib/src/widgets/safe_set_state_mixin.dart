import 'package:flutter/material.dart';

// 定义一个 SafeSetStateMixin，用于安全地调用 setState
mixin SafeSetStateMixin<T extends StatefulWidget> on State<T> {
  // 安全的 setState
  void safeSetState(VoidCallback fn) {
    // 只有在组件挂载的情况下，才调用 setState
    if (mounted) {
      setState(fn);
    } else {
      // 如果组件已销毁，避免调用 setState
      print('Widget is unmounted, skipped setState.');
    }
  }
}