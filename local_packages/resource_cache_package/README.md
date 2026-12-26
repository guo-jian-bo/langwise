# Resource Cache Package

一个用于 Flutter 的资源缓存包，支持图片、音频、视频等资源的本地缓存管理。

## 特性

- 支持多种资源类型（图片、音频、视频、其他）
- 基于 LRU 策略的缓存淘汰
- 支持缓存过期时间配置
- 支持下载进度回调和失败重试
- 提供 `CachedImage` Widget 便捷显示缓存图片
- 支持并发下载控制
- 可配置的日志系统
- 支持 macOS、Windows、iOS、Android

## 安装

在 `pubspec.yaml` 中添加依赖：

```yaml
dependencies:
  resource_cache_package:
    path: ../resource_cache_package  # 或使用 git/pub 地址
```

## 快速开始

### 1. 初始化

在应用启动时初始化缓存管理器：

```dart
import 'package:resource_cache_package/resource_cache_package.dart';
import 'package:path_provider/path_provider.dart';

Future<void> initCache() async {
  final directory = await getApplicationDocumentsDirectory();
  final cachePath = '${directory.path}/resource_cache';

  await ResourceCacheManager.instance.init(
    ResourceCacheConfig(
      basePath: cachePath,
      imageMaxSizeMB: 100,      // 图片最大缓存 100MB
      audioMaxSizeMB: 200,      // 音频最大缓存 200MB
      videoMaxSizeMB: 500,      // 视频最大缓存 500MB
      otherMaxSizeMB: 100,      // 其他文件最大缓存 100MB
      imageExpireSeconds: 7 * 24 * 3600,   // 图片 7 天过期
      audioExpireSeconds: 30 * 24 * 3600,  // 音频 30 天过期
      videoExpireSeconds: 30 * 24 * 3600,  // 视频 30 天过期
      otherExpireSeconds: 7 * 24 * 3600,   // 其他 7 天过期
      enableLog: true,          // 启用日志
      logLevel: LogLevel.info,  // 日志级别
    ),
  );
}
```

### 2. 使用 CachedImage Widget

最简单的方式是使用 `CachedImage` Widget 显示网络图片：

```dart
CachedImage(
  url: 'https://example.com/image.png',
  width: 200,
  height: 200,
  fit: BoxFit.cover,
  placeholder: CircularProgressIndicator(),
  errorWidget: Icon(Icons.error),
)
```

带下载进度的占位符：

```dart
CachedImage(
  url: 'https://example.com/image.png',
  placeholderBuilder: (context, progress) {
    return Center(
      child: CircularProgressIndicator(
        value: progress,
      ),
    );
  },
)
```

### 3. 手动管理缓存

#### 下载并缓存资源

```dart
final manager = ResourceCacheManager.instance;

// 下载并缓存图片
final file = await manager.getOrDownload(
  'https://example.com/image.png',
  ResourceType.image,
  onProgress: (received, total) {
    print('下载进度: ${(received / total * 100).toStringAsFixed(1)}%');
  },
);
```

#### 检查缓存

```dart
// 通过 URL 检查
final isCached = await manager.isCachedByUrl(
  'https://example.com/image.png',
  ResourceType.image,
);

// 通过 key 检查
final isCachedByKey = await manager.isCached('image', ResourceType.image);
```

#### 获取缓存文件

```dart
// 通过 URL 获取（不存在返回 null）
final file = await manager.getByUrl(
  'https://example.com/image.png',
  ResourceType.image,
);

// 通过 key 获取
final fileByKey = await manager.get('image', ResourceType.image);
```

#### 删除缓存

```dart
// 删除单个资源
await manager.deleteByUrl('https://example.com/image.png', ResourceType.image);

// 清理过期资源
await manager.clearExpired();

// 清理指定类型的所有缓存
await manager.clearByType(ResourceType.image);

// 清理所有缓存
await manager.clearAll();
```

#### 获取缓存大小

```dart
// 获取指定类型的缓存大小
final imageSize = await manager.getCacheSizeBytes(ResourceType.image);
print('图片缓存: ${(imageSize / 1024 / 1024).toStringAsFixed(2)} MB');

// 获取所有缓存大小
final totalSize = await manager.getAllCacheSizeBytes();
print('总缓存: ${(totalSize / 1024 / 1024).toStringAsFixed(2)} MB');
```

## 配置说明

| 参数 | 类型 | 默认值 | 说明 |
|------|------|--------|------|
| `basePath` | `String` | 必填 | 资源缓存根目录 |
| `dbPath` | `String?` | `null` | 数据库路径，默认 `basePath/cache.db` |
| `imageMaxSizeMB` | `int` | `100` | 图片最大缓存 (MB) |
| `audioMaxSizeMB` | `int` | `200` | 音频最大缓存 (MB) |
| `videoMaxSizeMB` | `int` | `500` | 视频最大缓存 (MB) |
| `otherMaxSizeMB` | `int` | `100` | 其他文件最大缓存 (MB) |
| `imageExpireSeconds` | `int` | `604800` | 图片过期时长 (7天) |
| `audioExpireSeconds` | `int` | `2592000` | 音频过期时长 (30天) |
| `videoExpireSeconds` | `int` | `2592000` | 视频过期时长 (30天) |
| `otherExpireSeconds` | `int` | `604800` | 其他文件过期时长 (7天) |
| `keyKeepExtension` | `bool` | `false` | key 是否保留扩展名 |
| `retryDelays` | `List<int>` | `[200, 500, 1000]` | 重试延迟 (毫秒) |
| `connectTimeoutSeconds` | `int` | `30` | HTTP 连接超时 (秒) |
| `readTimeoutSeconds` | `int` | `30` | HTTP 读取超时 (秒) |
| `enableLog` | `bool` | `false` | 是否启用日志 |
| `logLevel` | `LogLevel` | `debug` | 最小日志级别 |
| `logCallback` | `LogCallback?` | `null` | 自定义日志回调 |

## 文件存储结构

```
basePath/
├── cache.db              # SQLite 数据库
├── images/               # 图片缓存目录
│   ├── 17/               # 按 key 前两位分片
│   │   └── 17A3D6...webp
│   └── ab/
│       └── abc123...png
├── audios/               # 音频缓存目录
├── videos/               # 视频缓存目录
└── others/               # 其他文件缓存目录
```

## 日志配置

### 使用默认日志（print 输出）

```dart
ResourceCacheConfig(
  basePath: cachePath,
  enableLog: true,
  logLevel: LogLevel.info,  // debug, info, warning, error
)
```

### 自定义日志回调

```dart
ResourceCacheConfig(
  basePath: cachePath,
  enableLog: true,
  logLevel: LogLevel.debug,
  logCallback: (level, tag, message) {
    // 集成到你的日志系统
    myLogger.log(level.name, '[$tag] $message');
  },
)
```

## 资源类型

| 类型 | 枚举值 | 目录名 |
|------|--------|--------|
| 图片 | `ResourceType.image` | `images` |
| 音频 | `ResourceType.audio` | `audios` |
| 视频 | `ResourceType.video` | `videos` |
| 其他 | `ResourceType.other` | `others` |

## 注意事项

1. **初始化时机**：确保在使用任何缓存功能前调用 `init()` 方法
2. **路径权限**：package 不处理文件权限，请确保 `basePath` 有读写权限
3. **并发控制**：同一资源的并发下载请求会自动合并，避免重复下载
4. **缓存淘汰**：当缓存超过限制时，会自动按 LRU 策略淘汰最久未访问的资源

## 平台支持

| 平台 | 支持 |
|------|------|
| iOS | ✅ |
| Android | ✅ |
| macOS | ✅ |
| Windows | ✅ |

## License

MIT License
