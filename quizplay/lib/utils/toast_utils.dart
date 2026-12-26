import 'package:flutter/material.dart';
import 'package:lib_common/utils/wise_toast_utils.dart';
import 'package:ui_essentials/ui_essentials.dart';

class ToastUtils {
  static void showToast(String msg) {
    WiseToastUtils.instance;
    WiseToastUtils.showToast(
      msg,
      contentColor: Colors.red.withValues(alpha: 0.2),
      borderRadius: BorderRadius.circular(8.wMin),
      textStyle: TextStyle(
        fontSize: 28.wMin,
        color: Colors.white,
        fontWeight: FontWeight.w400,
      ),
    );
  }
}