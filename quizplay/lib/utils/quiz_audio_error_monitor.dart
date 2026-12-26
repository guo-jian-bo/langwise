import 'dart:async';

import 'package:audio_player_ex/audio_player_ex.dart' as apx;

/// 直接复用 `audio_player_ex` 插件里的音频错误/成功事件分发能力，
/// 在 `quiz_play` 内提供一个稳定的单例监听入口。
///
/// 设计目标：
/// 1. `quiz_play` 侧统一从这里监听，不直接散落依赖插件内部实现
/// 2. 固定使用 `quiz_play` 业务 key 创建监听
/// 3. 仅暴露当前业务真正需要的监听入口，避免依赖插件内部未公开 API
///
/// 使用示例：
/// ```dart
/// StreamSubscription<AudioErrorEvent>? _errSub;
/// StreamSubscription<AudioPlaySuccessEvent>? _successSub;
///
/// _errSub = QuizAudioErrorMonitor.instance.addListener(
///   (event) {
///     print('收到错误事件: $event');
///   },
/// );
///
/// _successSub = QuizAudioErrorMonitor.instance.addSuccessListener(
///   (event) {
///     print('收到成功事件: $event');
///   },
/// );
///
/// await _errSub?.cancel();
/// await _successSub?.cancel();
/// ```
typedef AudioErrorEvent = apx.AudioErrorEvent;
typedef AudioPlaySuccessEvent = apx.AudioPlaySuccessEvent;
typedef AudioErrorType = apx.AudioErrorType;
typedef AudioPlaySuccessType = apx.AudioPlaySuccessType;
typedef AudioSourceType = apx.AudioSourceType;

class QuizAudioErrorMonitor {
  QuizAudioErrorMonitor._internal();

  static final QuizAudioErrorMonitor _instance = QuizAudioErrorMonitor._internal();

  factory QuizAudioErrorMonitor() => _instance;

  static QuizAudioErrorMonitor get instance => _instance;

  apx.AudioErrorMonitor get _delegate => apx.AudioErrorMonitor.instance;

  /// 最近一次错误事件。
  AudioErrorEvent? get lastError => _delegate.lastError;

  /// 最近一次成功事件。
  AudioPlaySuccessEvent? get lastSuccess => _delegate.lastSuccess;

  final String businessKey = 'quiz_play';

  /// 监听指定业务 key 的错误事件。
  StreamSubscription<AudioErrorEvent> addListener(
    void Function(AudioErrorEvent event) onError,
  ) {
    return _delegate.addListener(businessKey, onError);
  }

  /// 监听指定业务 key 的成功事件。
  StreamSubscription<AudioPlaySuccessEvent> addSuccessListener(
    void Function(AudioPlaySuccessEvent event) onSuccess,
  ) {
    return _delegate.addSuccessListener(businessKey, onSuccess);
  }
}
