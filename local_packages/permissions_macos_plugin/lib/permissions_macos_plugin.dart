import 'permissions_macos_plugin_platform_interface.dart';

enum PermissionsMacosPluginStatus {
  /// 表示用户授权成功
  granted,

  /// 表示用户拒绝
  denied,

  /// 表示用户还没有做出选择，系统尚未询问过用户
  notDetermined,

  /// 表示用户授权了临时权限，但这并不意味着完全的授权，功能会受到一些限制
  provisional,

  /// 发生错误
  error,
}


class PermissionsMacosPlugin {

  static Future<void> openSettings() async {
    await PermissionsMacosPluginPlatform.instance.openSettings();
  }
  
  /// 打开特定权限的系统设置页面
  /// 
  /// 支持以下权限类型:
  /// - "camera": 相机权限设置
  /// - "microphone": 麦克风权限设置
  /// - "notification": 通知权限设置
  /// - "photos": 照片权限设置
  /// - "location": 位置权限设置
  /// - "contacts": 联系人权限设置
  /// - "calendar": 日历权限设置
  /// - "reminders": 提醒事项权限设置
  /// - "files": 文件和文件夹权限设置
  /// - "accessibility": 辅助功能权限设置
  /// - "screenRecording": 屏幕录制权限设置
  static Future<bool> openSpecificSettings(String permission) async {
    return await PermissionsMacosPluginPlatform.instance.openSpecificSettings(permission);
  }

  static Future<PermissionsMacosPluginStatus> requestNotification() async {
    String? request = await PermissionsMacosPluginPlatform.instance.requestNotificationPermission();
    if (request == null) return PermissionsMacosPluginStatus.error;
    if (request == "granted") {
      return PermissionsMacosPluginStatus.granted;
    } else if (request == "denied") {
      return PermissionsMacosPluginStatus.denied;
    } else if (request == "notDetermined") {
      return PermissionsMacosPluginStatus.notDetermined;
    } else if (request == "provisional") {
      return PermissionsMacosPluginStatus.provisional;
    } else if (request == "error") {
      return PermissionsMacosPluginStatus.error;
    }
    return PermissionsMacosPluginStatus.error;
  }

  /// 检查相机权限
  static Future<PermissionsMacosPluginStatus> requestCamera() async {
    String? request = await PermissionsMacosPluginPlatform.instance.requestCameraPermission();
    if (request == null) return PermissionsMacosPluginStatus.error;
    if (request == "granted") {
      return PermissionsMacosPluginStatus.granted;
    } else if (request == "denied") {
      return PermissionsMacosPluginStatus.denied;
    } else if (request == "notDetermined") {
      return PermissionsMacosPluginStatus.notDetermined;
    } else if (request == "provisional") {
      return PermissionsMacosPluginStatus.provisional;
    } else if (request == "error") {
      return PermissionsMacosPluginStatus.error;
    }
    return PermissionsMacosPluginStatus.error;
  }

  /// 检查麦克风权限
  static Future<PermissionsMacosPluginStatus> requestMicrophone() async {
    String? request = await PermissionsMacosPluginPlatform.instance.requestMicrophonePermission();
    if (request == null) return PermissionsMacosPluginStatus.error;
    if (request == "granted") {
      return PermissionsMacosPluginStatus.granted;
    } else if (request == "denied") {
      return PermissionsMacosPluginStatus.denied;
    } else if (request == "notDetermined") {
      return PermissionsMacosPluginStatus.notDetermined;
    } else if (request == "provisional") {
      return PermissionsMacosPluginStatus.provisional;
    } else if (request == "error") {
      return PermissionsMacosPluginStatus.error;
    }
    return PermissionsMacosPluginStatus.error;
  }

  // 请求检查文件读写权限
  static Future<bool> requestFileAccess({
    String? path,
    bool write = false,
  }) async {
    return await PermissionsMacosPluginPlatform.instance.requestFileAccess(path: path,
        write: write);
  }

  /// 检查路径访问权限
  static Future<bool> checkFileAccess(String path) async {
    return await PermissionsMacosPluginPlatform.instance.checkFileAccess(path);
  }

  /// 启动安全作用域（必须在文件操作前调用）
  static Future<void> startAccessing(String path) async {
    await PermissionsMacosPluginPlatform.instance.startAccessing(path);
  }

  /// 释放安全作用域（操作完成后调用）
  static Future<void> stopAccessing(String path) async {
    await PermissionsMacosPluginPlatform.instance.stopAccessing(path);
  }

  // 请求检查文件读写权限
  static Future<bool> requestDirectoryAccess(String path) async {
    return await PermissionsMacosPluginPlatform.instance.requestDirectoryAccess(path);
  }

  /// 检查路径访问权限
  static Future<bool> checkDirectoryAccess(String path) async {
    return await PermissionsMacosPluginPlatform.instance.checkDirectoryAccess(path);
  }
}

// 参考链接: https://stackoverflow.com/questions/58330598/is-there-a-way-to-send-the-user-to-the-apps-privacy-settings-under-macos-like-w