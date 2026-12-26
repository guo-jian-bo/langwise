import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'permissions_macos_plugin_platform_interface.dart';

/// An implementation of [PermissionsMacosPluginPlatform] that uses method channels.
class MethodChannelPermissionsMacosPlugin extends PermissionsMacosPluginPlatform {
  /// The method channel used to interact with the native platform.
  @visibleForTesting
  final methodChannel = const MethodChannel('permissions_macos_plugin');

  @override
  Future<void> openSettings() async {
    await methodChannel.invokeMethod('openSettings');
  }
  
  @override
  Future<bool> openSpecificSettings(String permission) async {
    try {
      final bool? result = await methodChannel.invokeMethod<bool>('openSpecificSettings', {
        'permission': permission,
      });
      return result ?? false;
    } catch (e) {
      return false;
    }
  }

  @override
  Future<String?> requestNotificationPermission() async {
    final String? version = await methodChannel.invokeMethod<String?>('requestNotificationPermission');
    return version;
  }

  /// 请求相机权限
  @override
  Future<String?> requestCameraPermission() async {
    try {
      final result = await methodChannel.invokeMethod<String?>('requestCameraPermission');
      return result;
    } catch (e) {
      return null;
    }
  }

  /// 请求麦克风权限
  @override
  Future<String?> requestMicrophonePermission() async {
    try {
      final result = await methodChannel.invokeMethod<String?>('requestMicrophonePermission');
      return result;
    } catch (e) {
      return null;
    }
  }

  /// 请求文件访问权限（路径可选）
  @override
  Future<bool> requestFileAccess({
    String? path,
    bool write = false,
  }) async {
    try {
      final result = await methodChannel.invokeMethod('requestFileAccess', {
        if (path != null) 'path': path,
        'write': write,
      });
      return result['granted'] == true;
    } on PlatformException catch (e) {
      print('权限请求失败: ${e.message}');
      return false;
    }
  }

  /// 检查路径访问权限
  @override
  Future<bool> checkFileAccess(String path) async {
    try {
      final result = await methodChannel.invokeMethod('checkFileAccess', {'path': path});
      return result['granted'] == true;
    } catch (e) {
      return false;
    }
  }

  /// 启动安全作用域（必须在文件操作前调用）
  @override
  Future<void> startAccessing(String path) async {
    await methodChannel.invokeMethod('startAccessing', {'path': path});
  }

  /// 释放安全作用域（操作完成后调用）
  @override
  Future<void> stopAccessing(String path) async {
    await methodChannel.invokeMethod('stopAccessing', {'path': path});
  }

  /// 请求目录访问权限
  @override
  Future<bool> requestDirectoryAccess(String path) async {
    try {
      final result = await methodChannel.invokeMethod('requestDirectoryAccess', {'path': path});
      return result['granted'] == true;
    } catch (e) {
      return false;
    }
  }

  /// 检查目录访问权限
  @override
  Future<bool> checkDirectoryAccess(String path) async {
    try {
      final result = await methodChannel.invokeMethod('checkDirectoryAccess', {'path': path});
      return result['granted'] == true;
    } catch (e) {
      return false;
    }
  }
}
