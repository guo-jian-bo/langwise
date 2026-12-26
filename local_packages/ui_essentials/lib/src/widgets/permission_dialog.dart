import 'package:flutter/material.dart';
import 'package:ui_essentials/ui_essentials.dart';

class PermissionDialog extends StatelessWidget {
  final String title;
  final String des;
  final TextStyle? titleStyle;
  final TextStyle? desStyle;
  final Color? backgroundColor;
  final BorderRadiusGeometry? borderRadius;
  final double? width;
  final double? height;
  final EdgeInsetsGeometry? padding;
  final String cancelTitle;
  final String settingTitle;
  final TextStyle? cancelStyle;
  final TextStyle? settingStyle;
  final VoidCallback? onCancelTap;
  final VoidCallback? onSettingTap;

  const PermissionDialog(
      {super.key,
      required this.title,
      required this.des,
      this.titleStyle,
      this.desStyle,
      this.backgroundColor,
      this.borderRadius,
      this.width,
      this.height,
      this.padding,
      required this.cancelTitle,
      required this.settingTitle,
      this.cancelStyle,
      this.settingStyle,
      this.onCancelTap,
      this.onSettingTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        width: width ?? 640.ww,
        height: height ?? 256.wh,
        decoration: BoxDecoration(
            color: backgroundColor ?? const Color(0xff18191A),
            borderRadius: BorderRadius.all(Radius.circular(16.wMin))),
        padding: EdgeInsets.only(
            top: 40.wh, bottom: 40.wh, left: 32.wMin, right: 32.wMin),
        child: Column(
          children: [
            Text(
              title,
              style: titleStyle ??
                  TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 28.wMin,
                      height: 1.0,
                      color: const Color(0xffF9F9FA)),
            ),
            SizedBox(
              height: 18.wMin,
            ),
            Text(
              des,
              style: desStyle ??
                  TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: 20.wMin,
                      color: const Color(0xffAFB1B5)),
            ),
            const Spacer(),
            Row(
              children: [
                Expanded(
                    child: GestureDetector(
                  onTap: () {
                    onCancelTap?.call();
                  },
                  child: Container(
                    height: 56.wMin,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.08),
                        borderRadius:
                            BorderRadius.all(Radius.circular(8.wMin))),
                    child: Text(
                      cancelTitle,
                      style: cancelStyle ??
                          TextStyle(
                              fontWeight: FontWeight.w500,
                              fontSize: 20.wMin,
                              height: 1.0,
                              color: const Color(0xff0EA5E9)),
                    ),
                  ),
                )),
                SizedBox(
                  width: 18.wMin,
                ),
                Expanded(
                    child: GestureDetector(
                  onTap: () {
                    onSettingTap?.call();
                  },
                  child: Container(
                    height: 56.wMin,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.08),
                        borderRadius:
                            BorderRadius.all(Radius.circular(8.wMin))),
                    child: Text(
                      settingTitle,
                      style: settingStyle ??
                          TextStyle(
                              fontWeight: FontWeight.w500,
                              fontSize: 20.wMin,
                              height: 1.0,
                              color: const Color(0xff0EA5E9)),
                    ),
                  ),
                )),
              ],
            )
          ],
        ),
      ),
    );
  }

  /// 显示权限弹窗
  /// [context] 上下文
  /// [title] 标题
  /// [des] 描述信息
  /// [cancelTitle] 取消按钮标题
  /// [settingTitle] 设置按钮标题
  /// [onCancel] 取消回调
  /// [onSetting] 设置回调
  /// [width] 弹窗宽度
  /// [height] 弹窗高度
  /// [barrierDismissible] 是否允许点击外部关闭
  static Future<bool?> showPermissionDialog({
    required BuildContext context,
    required String title,
    required String des,
    String cancelTitle = '取消',
    String settingTitle = '设置',
    VoidCallback? onCancel,
    VoidCallback? onSetting,
    double? width,
    double? height,
    bool barrierDismissible = false,
    TextStyle? titleStyle,
    TextStyle? desStyle,
    Color? backgroundColor,
    TextStyle? cancelStyle,
    TextStyle? settingStyle,
  }) async {
    return showDialog<bool>(
      context: context,
      barrierDismissible: barrierDismissible,
      builder: (context) {
        return Center(
          child: PermissionDialog(
            title: title,
            des: des,
            cancelTitle: cancelTitle,
            settingTitle: settingTitle,
            width: width,
            height: height,
            titleStyle: titleStyle,
            desStyle: desStyle,
            backgroundColor: backgroundColor,
            cancelStyle: cancelStyle,
            settingStyle: settingStyle,
            onCancelTap: () {
              Navigator.of(context).pop(false);
              onCancel?.call();
            },
            onSettingTap: () {
              Navigator.of(context).pop(true);
              onSetting?.call();
            },
          ),
        );
      },
    );
  }

  /// 显示麦克风权限弹窗
  static Future<bool?> showMicrophonePermissionDialog({
    required BuildContext context,
    VoidCallback? onCancel,
    VoidCallback? onSetting,
  }) {
    return showPermissionDialog(
      context: context,
      title: '麦克风权限',
      des: '请启用录音和语音识别权限',
      cancelTitle: '取消',
      settingTitle: '去设置',
      onCancel: onCancel,
      onSetting: onSetting,
    );
  }

  /// 显示相机权限弹窗
  static Future<bool?> showCameraPermissionDialog({
    required BuildContext context,
    VoidCallback? onCancel,
    VoidCallback? onSetting,
  }) {
    return showPermissionDialog(
      context: context,
      title: '相机权限',
      des: '请启用相机权限',
      cancelTitle: '取消',
      settingTitle: '去设置',
      onCancel: onCancel,
      onSetting: onSetting,
    );
  }

  /// 显示相册权限弹窗
  static Future<bool?> showPhotoGalleryPermissionDialog({
    required BuildContext context,
    VoidCallback? onCancel,
    VoidCallback? onSetting,
  }) {
    return showPermissionDialog(
      context: context,
      title: '相册权限',
      des: '请启用相册访问权限',
      cancelTitle: '取消',
      settingTitle: '去设置',
      onCancel: onCancel,
      onSetting: onSetting,
    );
  }

  /// 显示通知权限弹窗
  static Future<bool?> showNotificationPermissionDialog({
    required BuildContext context,
    VoidCallback? onCancel,
    VoidCallback? onSetting,
  }) {
    return showPermissionDialog(
      context: context,
      title: '通知权限',
      des: '请启用通知权限以接收重要消息',
      cancelTitle: '取消',
      settingTitle: '去设置',
      onCancel: onCancel,
      onSetting: onSetting,
    );
  }
}
