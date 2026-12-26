import 'package:audioplayers/audioplayers.dart';

/// 音频资源类型枚举
///
/// 对应 audioplayers 的 4 种常用 Source 子类，在错误/成功事件中作为
/// 独立字段返回，业务层无需通过"audioSource 是否 http 开头"这种间接
/// 方式判断类型，语义明确、无歧义。
///
/// ============================================================
/// 与 Source 子类的映射关系
/// ============================================================
/// +---------------------------+-----------------------------+
/// | audioplayers Source 子类  | AudioSourceType 枚举值       |
/// +---------------------------+-----------------------------+
/// | UrlSource(url)            | AudioSourceType.url         |
/// | DeviceFileSource(path)    | AudioSourceType.deviceFile  |
/// | AssetSource(assetPath)    | AudioSourceType.asset       |
/// | BytesSource(bytes)        | AudioSourceType.bytes       |
/// +---------------------------+-----------------------------+
enum AudioSourceType {
  /// UrlSource：网络 URL 资源 (http / https)
  ///
  /// 业务用途：
  ///   - initTimeout / 播放错误 最常见的来源
  ///   - initSuccess 发生在 url 类型时 = 网络恢复了，可以隐藏网络错误提示
  url,

  /// DeviceFileSource：本地文件资源
  ///
  /// 典型来源：
  ///   - 录制语音保存到沙盒目录
  ///   - 先下载后播放的缓存文件
  ///   - 用户通过文件选择器选择的本地音频
  deviceFile,

  /// AssetSource：Flutter Asset 资源
  ///
  /// 在 pubspec.yaml 中声明的 assets/xxx.mp3，随 App 打包安装，
  /// 不涉及网络 IO，因此：
  ///   - 它的 initSuccess 绝不能用来"证明网络恢复了"
  ///   - 它的播放失败一般是资源名写错 / pubspec 没声明
  asset,

  /// BytesSource：内存字节直接播放 (Uint8List)
  ///
  /// 典型来源：
  ///   - 从 HTTP 接口下载到内存后直接播放，不落盘
  ///   - 录音过程中产生的临时字节缓冲
  ///   - 自定义解密后得到的明文音频字节
  ///
  /// 同样不经过"建立网络连接"阶段，initSuccess 不作为网络恢复依据。
  bytes,
}

/// Source 工具类：从 audioplayers Source 对象中提取类型/描述信息
///
/// 所有 reportError / reportSuccess 调用点统一使用本工具类获取：
///   - sourceType ：AudioSourceType 枚举
///   - sourceDesc ：给人看的可读描述字符串（存入 audioSource 字段，用于日志/调试）
///
/// 避免在各播放方法中重复写 if/else 判断 Source 子类，保证一致性。
class AudioSourceHelper {
  /// 从 Source 对象中提取资源类型枚举
  ///
  /// 传 null（极少数异常兜底分支）时返回 null，调用方自行处理
  /// (一般降级为不填 sourceType 或填默认占位)。
  static AudioSourceType? fromSource(Source? source) {
    if (source == null) return null;
    if (source is UrlSource) return AudioSourceType.url;
    if (source is DeviceFileSource) return AudioSourceType.deviceFile;
    if (source is AssetSource) return AudioSourceType.asset;
    if (source is BytesSource) return AudioSourceType.bytes;
    // 兜底：audioplayers 后续可能新增 Source 子类，保守返回 null，
    // 不强行归类，调用方只需要判断 sourceType==null 即可。
    return null;
  }

  /// 从 Source 对象中提取**可读描述字符串**
  ///
  /// 用于填入 AudioErrorEvent / AudioPlaySuccessEvent 的 `audioSource` 字段，
  /// 保证所有 Source 子类都能拿到**非 null** 的可读描述（之前 AssetSource /
  /// BytesSource 是 null，现在统一补齐）：
  ///
  /// - UrlSource         → url 原文 (https://xxx/yy.mp3)
  /// - DeviceFileSource  → path 原文 (/data/user/0/.../xxx.mp3)
  /// - AssetSource       → 'asset:assets/sounds/ding.mp3' （前缀 asset: 一眼识别）
  /// - BytesSource       → 'bytes:128KB' （长度友好格式化，不暴露字节内容）
  /// - 其他未知 Source   → null
  static String? describe(Source? source) {
    if (source == null) return null;
    if (source is UrlSource) return source.url;
    if (source is DeviceFileSource) return source.path;
    if (source is AssetSource) return 'asset:${source.path}';
    if (source is BytesSource) {
      final int totalBytes = source.bytes.lengthInBytes;
      return _formatBytes(totalBytes);
    }
    return null;
  }

  /// 字节数 → 人类友好格式
  ///
  ///   128 字节 → 'bytes:128B'
  ///  1536 字节 → 'bytes:1.5KB'
  ///   2 MB     → 'bytes:2.0MB'
  ///
  /// 用于 BytesSource 的调试描述，不会把真实字节内容打到 log 里（安全）。
  static String _formatBytes(int bytes) {
    if (bytes < 1024) return 'bytes:${bytes}B';
    if (bytes < 1024 * 1024) {
      final double kb = bytes / 1024.0;
      return 'bytes:${kb.toStringAsFixed(kb >= 10 ? 0 : 1)}KB';
    }
    final double mb = bytes / (1024.0 * 1024.0);
    return 'bytes:${mb.toStringAsFixed(mb >= 10 ? 0 : 1)}MB';
  }
}
