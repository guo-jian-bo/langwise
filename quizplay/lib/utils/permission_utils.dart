import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lib_common/common.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:permissions_macos_plugin/permissions_macos_plugin.dart';
import 'package:quiz_play/utils/config.dart';

import 'ask_dialog.dart';

class QuizPermissionUtils {
  /// 麦克风权限状态存储键名。
  static const String _microphonePermissionKey = 'microphone_permission_status';
  /// 麦克风权限弹窗取消按钮测试 id。
  static final String _microphoneDialogCancelTestId = 'permission_dialog_cancel_button';
  /// 麦克风权限弹窗确认按钮测试 id。
  static final String _microphoneDialogDefineTestId = 'permission_dialog_action_button';

  /// 打开应用权限设置页。
  static Future<void> _openAppPermissionSettings(String permission) async {
    if (Platform.isMacOS) {
      await PermissionsMacosPlugin.openSpecificSettings(permission);
    } else {
      await openAppSettings();
    }
  }

 /// 检查麦克风权限
  /// 拉取苹果系统权限，用户不允许，之后每次都弹出自定义权限弹框
  static Future<bool> microphone(BuildContext context) async {
    if(Platform.isWindows || Platform.isLinux) return true; // 直接返回true，不请求权限

    final int? permissionState = StorageUtil().getInt(_microphonePermissionKey);
    if(permissionState == null && Platform.isAndroid){// 代表没有请求过权限 弹窗提醒 
      bool ask = await AskDialog.showUserAsk( 
        context: context,
        title: "请求麦克风权限",
        content: "用于语音评测、口语练习和音频录制",
        define: "去授权",
        config: QuizPlayConfig.of(context),
        cancelTestId: _microphoneDialogCancelTestId,
        defineTestId: _microphoneDialogDefineTestId,
      );
      if(!ask) return false;
    }
    await StorageUtil().setInt(_microphonePermissionKey, 1);
    if (Platform.isMacOS) {
      try {
        final macStatus = await PermissionsMacosPlugin.requestMicrophone();
        final bool granted =
            macStatus == PermissionsMacosPluginStatus.granted;
        if (granted) return true;
      } on MissingPluginException {
        return false;
      } catch (_) {
        return false;
      }

      if (permissionState != null) {
        try {
          final bool ask = await AskDialog.showUserAsk(
            // ignore: use_build_context_synchronously
            context: context,
            title: "请求麦克风权限",
            content: "用于语音评测、口语练习和音频录制",
            define: "下一步",
            config: QuizPlayConfig.of(context),
            cancelTestId: _microphoneDialogCancelTestId,
            defineTestId: _microphoneDialogDefineTestId,
          );
          if(!ask) return false;
          _openAppPermissionSettings("microphone");
          return false;
        } catch (_) {
          return false;
        }
      }
      return false;
    }

    PermissionStatus status = PermissionStatus.restricted;
    try {
      status = await Permission.microphone.status; //这里是检查状态 但是ios在首次调用权限api的时候会请求权限
      if(status.isGranted) return true;
      status = await Permission.microphone.request();
      if(status.isGranted) return true;
    } on MissingPluginException {
      return false;
    } catch (_) {
      return false;
    }

    if(permissionState != null){// 说明不是第一次请求 提示
      try {
        bool ask = await AskDialog.showUserAsk(
          // ignore: use_build_context_synchronously
          context: context,
          title: "请求麦克风权限",
          content: "用于语音评测、口语练习和音频录制",
          define: "下一步",
          config: QuizPlayConfig.of(context),
          cancelTestId: _microphoneDialogCancelTestId,
          defineTestId: _microphoneDialogDefineTestId,
        );
        if(!ask) return false;
        _openAppPermissionSettings("microphone");
        return false;
      } catch (e) {
        return false;
      }
    }
    return false;
  }

}
