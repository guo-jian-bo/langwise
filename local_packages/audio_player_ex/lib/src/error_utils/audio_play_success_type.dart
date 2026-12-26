/// 音频播放成功类型枚举
///
/// 对应「播放流程中的两个成功里程碑」，业务层按需消费：
///
/// - [initSuccess]  ：初始化成功 (setSource + getDuration + play() 状态切换 三步均 OK)
/// - [playComplete] ：整段音频自然播放完成 (onPlayerComplete 正常触发)
enum AudioPlaySuccessType {
  /// 播放初始化成功
  ///
  /// 含义：在 initTimeout (默认 3 秒) 内，以下三步全部顺利完成：
  ///   1. setSource 成功 (网络连接已建立、HTTP 响应头已收到、元数据已解析)
  ///   2. getDuration 拿到有效时长 (> Duration.zero)
  ///   3. play() 调用成功，播放器状态进入 [PlayerState.playing]
  ///
  /// 触发时机：成功走完以上三步后 **立刻上报 (不等待播完)**
  ///
  /// 业务用途：
  ///   - 与错误的 [AudioErrorType.initTimeout] 正好成对
  ///     "上次 initTimeout 显示了网络错误提示，这次 initSuccess 说明网络好了 → 隐藏提示"
  ///   - 埋点统计"音频加载成功率"（分母 = 总播放次数，分子 = initSuccess 次数）
  initSuccess,

  /// 整段音频自然播放完成
  ///
  /// 含义：onPlayerComplete 事件正常触发，播放没有被中途 pause / stop / dispose，
  /// 也没有触发 [AudioErrorType.completeTimeout] 等待超时。
  ///
  /// 触发时机：completer.future 正常 return 那一刻 (或 onPlayerComplete 回调内)
  ///
  /// 业务用途：
  ///   - 朗读完一句后，UI 从"朗读中"切回"可点击"态
  ///   - 埋点统计"完整播放率"（分母 = initSuccess 次数，分子 = playComplete 次数）
  playComplete,
}
