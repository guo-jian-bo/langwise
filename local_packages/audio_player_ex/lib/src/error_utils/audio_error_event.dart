
import 'package:audioplayers/audioplayers.dart';

import 'audio_error_type.dart';
import 'audio_source_type.dart';

/// 单条音频错误事件的完整上下文
///
/// 当 AudioPlayerEx / SinglePlay 内部捕获到超时或异常时，
/// 会封装为 [AudioErrorEvent] 对象并通过 [AudioErrorMonitor] 的
/// broadcast Stream 分发出去。
///
/// 业务层通过 [AudioErrorMonitor.addListener] 接收此事件，
/// 可读取各字段完成：错误提示、埋点上报、问题排查。
class AudioErrorEvent {
  /// 业务标识
  ///
  /// 与 AudioPlayerEx 构造函数传入的 businessKey 完全一致。
  /// 用于 [AudioErrorMonitor.addListener] 做精准过滤：
  /// Page A 只收 key='page_a' 的错误，Page B 的错误不会串过来。
  ///
  /// 如果业务层未传 businessKey，则降级为默认占位符 '_default'，
  /// 此时 addListener('specific_key') 匹配不到，等同于"上报但没人收"。
  final String businessKey;

  /// 错误类型枚举
  ///
  /// 业务层可按类型给出差异化提示：
  /// - [AudioErrorType.initTimeout] -> 提示"网络太差加载失败"
  /// - [AudioErrorType.playException] -> 提示"播放失败: xxx"
  final AudioErrorType type;

  /// 出错时正在播放的音频资源类型枚举
  ///
  /// 强类型，对应 Source 子类：
  ///   url / deviceFile / asset / bytes
  ///
  /// 业务用途：
  ///   - 只统计"网络资源"的错误 → `if (sourceType == AudioSourceType.url)`
  ///   - 区分 Asset 资源错误（资源路径写错/pubspec 没声明）和网络错误（CDN 问题）
  ///
  /// 兜底：如果 Source 子类不可识别（audioplayers 升级新增子类），
  /// 此字段为 null，调用方判空即可。
  final AudioSourceType? sourceType;

  /// 出错时正在播放的音频资源可读描述
  ///
  /// 取值规则（经 AudioSourceHelper.describe 统一补齐，所有类型均非 null 兜底）：
  ///   - [UrlSource]        → url 原文 (https://xxx/yy.mp3)
  ///   - [DeviceFileSource] → path 原文 (/data/user/0/.../xx.mp3)
  ///   - [AssetSource]      → 'asset:assets/sounds/ding.mp3'（之前是 null，现在补齐）
  ///   - [BytesSource]      → 'bytes:128KB'（之前是 null，现在补齐，不含字节内容）
  ///   - 未知 Source        → null
  ///
  /// 用于排查：
  ///   1. 直接复制 URL 用浏览器/curl 验证资源是否可访问
  ///   2. 埋点统计某几个 CDN 域名的错误率
  ///   3. Asset 类型直接看出 assetPath 是否写错
  final String? audioSource;

  /// 原始错误对象
  ///
  /// 可能是：
  ///   - [TimeoutException] (initTimeout / completeTimeout)
  ///   - [PlatformException] (native 平台抛错)
  ///   - [StateError] / [ArgumentError] 等 Dart 层异常
  ///
  /// 业务层可直接 toString() 展示给用户，
  /// 或提取 runtimeType 做更细的分类处理。
  final Object error;

  /// 原始错误堆栈
  ///
  /// 全局埋点 / Sentry 上报时用，
  /// 方便开发同学排查具体是哪一行代码出的问题。
  /// 业务层 UI 展示一般不需此字段。
  final StackTrace? stackTrace;

  /// 错误发生时间
  ///
  /// 埋点时作为事件时间戳，
  /// 未显式传入时自动取 [DateTime.now]。
  final DateTime timestamp;

  /// 播放器 playerId
  ///
  /// 与 [AudioPlayer.playerId] 一致，
  /// 排查多实例并发播放、资源冲突、实例泄漏等问题时使用。
  /// 普通业务展示一般不用此字段。
  final String? playerId;

  /// 本次使用的初始化超时阈值 (单位：Duration)
  ///
  /// 仅在 type == [AudioErrorType.initTimeout] / [completeTimeout] 时有值，
  /// 其余类型为 null。
  ///
  /// 用途：
  ///   1. 业务代码可动态调整超时阈值，观察错误率变化
  ///   2. 埋点分析"3秒超时错误率" vs "5秒超时错误率"
  ///
  /// 注意：目前默认值为 3 秒，后续如支持每调用自定义，
  /// 此字段记录的是实际生效值而非固定默认值。
  final Duration? initTimeoutUsed;

  /// 构造一条音频错误事件
  ///
  /// 必填参数：
  ///   - [businessKey] : 业务标识，推荐必传，不传则降级 '_default'
  ///   - [type]        : 错误类型枚举
  ///   - [error]       : 原始错误对象
  ///
  /// 可选参数 (强烈建议尽量填，便于排错)：
  ///   - [sourceType]       : 资源类型枚举 (url/deviceFile/asset/bytes)，强烈推荐填
  ///   - [audioSource]      : URL / 路径 / asset:xxx / bytes:xxKB 可读描述
  ///   - [stackTrace]       : catch 时的 stackTrace
  ///   - [playerId]         : 播放器实例 ID
  ///   - [initTimeoutUsed]  : 当时的超时阈值
  ///   - [timestamp]        : 发生时间，默认取 DateTime.now()
  AudioErrorEvent({
    required this.businessKey,
    required this.type,
    required this.error,
    this.sourceType,
    this.audioSource,
    this.stackTrace,
    this.playerId,
    this.initTimeoutUsed,
    DateTime? timestamp,

    /// 若调用方未显式传 timestamp，则取当前系统时间作为发生时间
  }) : timestamp = timestamp ?? DateTime.now();

  // ============================================================
  // 语义化 getter —— 让业务层不用写 if(sourceType == xx)
  // ============================================================

  /// 是否为网络资源错误 (UrlSource)
  ///
  /// 业务层做"网络错误提示差异化"的核心判断：
  ///   true  → 弹"网络太差请稍后重试"
  ///   false → 弹"播放失败"或排查 Asset/Bytes 本身问题
  bool get isNetworkSource => sourceType == AudioSourceType.url;

  /// 是否为 Asset 资源错误 (AssetSource)
  ///
  /// 一般意味着：资源路径写错 / pubspec 没声明 / Asset 文件损坏
  bool get isAssetSource => sourceType == AudioSourceType.asset;

  /// 是否为本地文件错误 (DeviceFileSource)
  ///
  /// 一般意味着：文件不存在 / 文件为空 / 文件损坏 / 外部存储权限被拒
  bool get isLocalFileSource => sourceType == AudioSourceType.deviceFile;

  /// 是否为内存字节错误 (BytesSource)
  ///
  /// 一般意味着：字节长度为 0 / 字节不是合法音频格式 / 自定义解密失败
  bool get isBytesSource => sourceType == AudioSourceType.bytes;

  /// 便捷 toString，用于调试打印 / 日志 / 简单埋点上报
  ///
  /// 格式:
  /// [AudioError][$businessKey][$type] sourceType=url, source=..., error=...,
  /// initTimeout=xxxms, playerId=..., time=ISO8601
  @override
  String toString() {
    return '[AudioError][$businessKey][$type] '
        'sourceType=${sourceType?.name}, '
        'source=$audioSource, '
        'error=$error, '
        'initTimeout=${initTimeoutUsed?.inMilliseconds}ms, '
        'playerId=$playerId, '
        'time=${timestamp.toIso8601String()}';
  }
}
