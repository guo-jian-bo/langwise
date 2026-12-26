/// Web 端的平台初始化 stub 实现
/// 由于 resource_cache_package、path_provider、window_manager 等不支持 Web

/// 初始化窗口管理器（Web 端无需处理）
Future<void> initWindowManager() async {
  // Web 端不需要窗口管理
}

/// 初始化缓存配置（Web 端无需处理）
Future<void> initCacheConfig() async {
  // Web 端不需要文件缓存，使用浏览器缓存
}

/// 判断是否为桌面平台
bool get isDesktop => false;
