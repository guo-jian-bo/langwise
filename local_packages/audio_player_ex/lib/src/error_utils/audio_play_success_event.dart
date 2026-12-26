import 'package:audioplayers/audioplayers.dart';

import 'audio_play_success_type.dart';
import 'audio_source_type.dart';

/// 单条播放成功事件的完整上下文
///
/// 当播放器内部完成某个成功里程碑时，封装为 [AudioPlaySuccessEvent]
/// 通过 [AudioErrorMonitor] 的 broadcast Stream 分发。
///
/// ============================================================
/// 字段对齐原则：与 [AudioErrorEvent] 一一对应，对称好记
/// ============================================================
/// +-----------------------------+----------------------------------+
/// | AudioErrorEvent 字段        | AudioPlaySuccessEvent 对应字段   |
/// +-----------------------------+----------------------------------+
/// | businessKey                 | businessKey (同)                 |
/// | type (AudioErrorType)       | type (AudioPlaySuccessType)      |
/// | sourceType (新增)           | sourceType (新增，同)             |
/// | audioSource                 | audioSource (同，补齐asset/bytes)|
/// | error                       | 无 —— 成功无错误对象             |
/// | stackTrace                  | 无 —— 成功无堆栈                 |
/// | timestamp                   | timestamp (同)                   |
/// | playerId                    | playerId (同)                   |
/// | initTimeoutUsed             | duration (总时长，成功侧特有)    |
/// +-----------------------------+----------------------------------+
class AudioPlaySuccessEvent {
  /// 业务标识
  ///
  /// 与 AudioPlayerEx 构造函数传入的 businessKey 完全一致。
  /// 用于 [AudioErrorMonitor.addSuccessListener(key)] 精准过滤：
  /// Page A 只收 key='page_a' 的成功事件，Page B 的成功事件不会串过来。
  ///
  /// 若业务层未传 businessKey，则降级为默认占位符 '_default'。
  final String businessKey;

  /// 成功里程碑类型
  ///
  /// - [AudioPlaySuccessType.initSuccess]  : 初始化阶段成功 (对应错误的 initTimeout)
  /// - [AudioPlaySuccessType.playComplete] : 完整播完 (对应错误的 completeTimeout)
  final AudioPlaySuccessType type;

  /// 资源类型枚举 (url / deviceFile / asset / bytes)
  ///
  /// 与 AudioErrorEvent.sourceType 完全对齐，强类型，无需业务层自己根据
  /// audioSource 字符串前缀猜类型。
  final AudioSourceType? sourceType;

  /// 本次播放的音频资源可读描述
  ///
  /// 取值规则（经 AudioSourceHelper.describe 统一补齐，AssetSource/BytesSource
  /// 之前是 null，现在都有值）：
  ///   - [UrlSource]         → url 原文 (https://xxx/yy.mp3)
  ///   - [DeviceFileSource]  → path 原文 (/data/user/0/.../xx.mp3)
  ///   - [AssetSource]       → 'asset:assets/sounds/ding.mp3'
  ///   - [BytesSource]       → 'bytes:128KB'（不含字节内容，只给长度，安全）
  ///   - 未知 Source         → null
  ///
  /// 业务用途：
  ///   - 埋点按域名 / 路径维度统计成功率
  ///   - 日志里一眼看出"这个 initSuccess 是 Asset 还是 URL"
  final String? audioSource;

  /// 播放器 playerId
  ///
  /// 排查多实例并发、实例泄漏等问题时使用。
  /// 普通业务 UI 展示一般不用此字段。
  final String? playerId;

  /// 音频总时长（initSuccess / playComplete 有值，其他情况 null）
  ///
  /// 取值来源：getDuration() 返回值（在 initSuccess 那一刻已经拿到）
  ///
  /// 业务用途：
  ///   - UI 展示：initSuccess 触发时更新底部进度条总长度
  ///   - 埋点：统计"长/短音频各自的加载成功率差异"
  final Duration? duration;

  /// 实际使用的倍速 (playbackRate)
  ///
  /// 业务用途：与 [duration] 配合计算「真实播放耗时 ≈ duration / rate」，
  /// 埋点时用来区分"倍速 2x 的完整播放率是否比 1x 差"。
  final double? playbackRate;

  /// 成功事件发生时间
  ///
  /// 未显式传入时自动取 [DateTime.now]。
  final DateTime timestamp;

  /// 构造一条播放成功事件
  ///
  /// 必填参数：
  ///   - [businessKey] : 业务标识（强烈建议必传，不传则降级 '_default'）
  ///   - [type]        : 成功里程碑类型（initSuccess / playComplete）
  ///
  /// 可选参数（强烈建议尽量填，便于排错 & 埋点）：
  ///   - [sourceType]    : 资源类型枚举（强烈推荐填）
  ///   - [audioSource]   : URL / 路径 / asset:xxx / bytes:xxKB 可读描述
  ///   - [playerId]      : 播放器实例 ID
  ///   - [duration]      : 音频总时长
  ///   - [playbackRate]  : 使用的倍速
  ///   - [timestamp]     : 发生时间，默认取 DateTime.now()
  AudioPlaySuccessEvent({
    required this.businessKey,
    required this.type,
    this.sourceType,
    this.audioSource,
    this.playerId,
    this.duration,
    this.playbackRate,
    DateTime? timestamp,

    /// 未传 timestamp 取当前系统时间
  }) : timestamp = timestamp ?? DateTime.now();

  // ============================================================
  // 语义化 getter —— 与 AudioErrorEvent 对称
  // ============================================================

  /// 是否为网络资源相关的成功 (UrlSource)
  ///
  /// 业务层做"隐藏错误 UI"判断时的核心依据：
  ///   true  → 说明这次成功经过了网络建立阶段，可以证明"网络已恢复"
  ///           → 此时可以隐藏"网络差"的错误提示
  ///   false → AssetSource / BytesSource / DeviceFileSource 等本地/内存资源，
  ///           成功不足以证明网络恢复
  ///
  /// 注意：不再用"audioSource.startsWith(http)"这种间接判断，
  /// 直接读强类型的 sourceType 枚举，零歧义。
  bool get isNetworkSource => sourceType == AudioSourceType.url;

  /// 是否为 Asset 资源的成功 (AssetSource)
  bool get isAssetSource => sourceType == AudioSourceType.asset;

  /// 是否为本地文件的成功 (DeviceFileSource)
  bool get isLocalFileSource => sourceType == AudioSourceType.deviceFile;

  /// 是否为内存字节的成功 (BytesSource)
  bool get isBytesSource => sourceType == AudioSourceType.bytes;

  /// 便捷 toString —— 调试 / 日志 / 简单埋点上报用
  ///
  /// 格式：
  /// [AudioSuccess][$businessKey][$type] sourceType=url, source=..., network=true,
  /// duration=xxxms, rate=..., playerId=..., time=ISO8601
  @override
  String toString() {
    return '[AudioSuccess][$businessKey][$type] '
        'sourceType=${sourceType?.name}, '
        'source=$audioSource, '
        'network=$isNetworkSource, '
        'duration=${duration?.inMilliseconds}ms, '
        'rate=$playbackRate, '
        'playerId=$playerId, '
        'time=${timestamp.toIso8601String()}';
  }
}
