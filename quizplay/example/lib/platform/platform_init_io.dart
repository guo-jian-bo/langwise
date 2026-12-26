import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:resource_cache_package/resource_cache_package.dart';
import 'package:window_manager/window_manager.dart';

/// 初始化窗口管理器（桌面端）
Future<void> initWindowManager() async {
  if (Platform.isMacOS || Platform.isWindows) {
    await windowManager.ensureInitialized();
    WindowOptions windowOptions = const WindowOptions(
      size: Size(1500, 1000),
      center: true,
      backgroundColor: Colors.transparent,
    );
    await windowManager.waitUntilReadyToShow(windowOptions, () async {
      await windowManager.show();
      await windowManager.focus();
    });
  }
}

/// 初始化缓存配置
Future<void> initCacheConfig() async {
  /// 之前的缓存目录 清理掉这个
  String oldCachePath = "libCachedImageData";
  final oldCacheDir = await getTemporaryDirectory();
  final oldCacheDirPath = '${oldCacheDir.path}${Platform.pathSeparator}$oldCachePath';
  if (Directory(oldCacheDirPath).existsSync()) {
    Directory(oldCacheDirPath).delete(recursive: true);
  }

  // 初始化缓存管理器
  final dir = await getApplicationCacheDirectory();
  print(dir);
  await ResourceCacheManager.instance.init(
    basePath: '${dir.path}/resource_cache',
  );
}

/// 判断是否为桌面平台
bool get isDesktop => Platform.isMacOS || Platform.isWindows || Platform.isLinux;
