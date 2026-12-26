import 'dart:async';
import 'dart:io';

import 'package:audio_player_ex/audio_player_ex.dart';
import 'package:flutter/foundation.dart';

import 'utils.dart';

/// 用于短音效的受控单例播放器。
/// 目标是避免高频触发时不断创建新的播放器实例，并且仅保留最后一个请求。
class SingletonPlayFileOrNet {
  SingletonPlayFileOrNet._();

  /// 全局复用的底层播放器实例。
  static AudioPlayerEx? _audioPlayer;

  /// 播放完成订阅，用于结束当前等待中的请求。
  static StreamSubscription<void>? _completeSubscription;

  /// 播放状态订阅，用于兜底结束异常中断的请求。
  static StreamSubscription<PlayerState>? _stateSubscription;

  /// 当前正在等待完成的播放请求。
  static Completer<void>? _currentCompleter;

  /// 最新一次待播放请求。
  /// 该实现只保留最后一个请求，中间的旧请求会被覆盖。
  static _PendingPlayRequest? _pendingRequest;

  /// 防止 drain 循环并发进入。
  static bool _isDraining = false;

  /// 确保底层播放器已创建，并设置对应的音频上下文。
  ///
  /// - 主音频沿用默认上下文
  /// - 非主音频默认使用 `sonification + game + none focus`
  ///   避免短音效去抢占题干焦点
  static Future<void> _ensurePlayer({
    AudioContext? ctx,
    bool isMain = true,
  }) async {
    if (_audioPlayer == null) {
      _audioPlayer = AudioPlayerEx(playerId: 'singleton-play-file-or-net', businessKey: QuizAudioErrorMonitor.instance.businessKey);
      _bindPlayerStreams();
    }
    if (ctx != null) {
      await _audioPlayer!.setAudioContext(audioContext: ctx);
      return;
    }
    if (isMain) {
      await _audioPlayer!.setAudioContext();
      return;
    }
    await _audioPlayer!.setAudioContext(
      audioContext: AudioContext(
        android: AudioContextAndroid(
          isSpeakerphoneOn: false,
          stayAwake: false,
          contentType: AndroidContentType.sonification,
          usageType: AndroidUsageType.game,
          audioFocus: AndroidAudioFocus.none,
        ),
        iOS: AudioContextIOS(
          category: AVAudioSessionCategory.playback,
          options: <AVAudioSessionOptions>{AVAudioSessionOptions.mixWithOthers},
        ),
      ),
    );
  }

  /// 绑定播放器事件。
  ///
  /// `AudioPlayerEx` 可能因为正常播放完成、状态跳变或异常而结束，
  /// 这里统一把当前请求的 completer 收掉，避免 Future 长时间悬挂。
  static void _bindPlayerStreams() {
    _completeSubscription?.cancel();
    _stateSubscription?.cancel();
    _completeSubscription = _audioPlayer!.onPlayerComplete.listen((_) {
      _completeCurrentRequest();
    });
    _stateSubscription = _audioPlayer!.onPlayerStateChanged.listen((PlayerState state) {
      if (state != PlayerState.playing) _completeCurrentRequest();
    }, onError: (_) {
      _completeCurrentRequest();
    });
  }

  /// 解析实际播放源。
  ///
  /// 优先使用本地文件；本地文件不存在时回退到网络地址。
  static Future<Source?> _resolveSource({
    String? filePath,
    String? url,
  }) async {
    if (filePath != null && filePath.isNotEmpty) {
      final File file = File(filePath);
      if (await file.exists() && await file.length() > 0) {
        return DeviceFileSource(filePath);
      }
    }
    if (url != null && url.isNotEmpty) {
      return UrlSource(url);
    }
    return null;
  }

  /// 安静地停止当前播放器。
  static Future<void> _stopPlayerSilently() async {
    try {
      await _audioPlayer?.stop();
    } catch (_) {}
  }

  /// 结束当前等待中的请求。
  static void _completeCurrentRequest() {
    final Completer<void>? completer = _currentCompleter;
    if (completer != null && !completer.isCompleted) {
      completer.complete();
    }
  }

  /// 播放本地文件或网络音频。
  ///
  /// 该方法不会为每次调用都创建新的播放器实例，而是：
  /// - 复用同一个 `AudioPlayerEx`
  /// - 只保留最后一个待播放请求
  /// - 当前正在播放时，新的请求会覆盖旧的待播请求
  static Future<void> playFileOrNet({
    String? filePath,
    String? url,
    double? volume,
    double? balance,
    double? playbackRate,
    Duration? position,
    AudioContext? ctx,
    PlayerMode? mode,
    bool isMain = true,
    bool isRethrow = false,
    Duration timeout = const Duration(seconds: 3),
  }) async {
    _pendingRequest = _PendingPlayRequest(
      filePath: filePath,
      url: url,
      volume: volume,
      balance: balance,
      playbackRate: playbackRate,
      position: position,
      ctx: ctx,
      mode: mode,
      isMain: isMain,
      isRethrow: isRethrow,
      timeout: timeout,
    );
    final Completer<void>? completer = _currentCompleter;
    if (completer != null && !completer.isCompleted) {
      await _stopPlayerSilently();
    }
    if (_isDraining) return;
    _isDraining = true;
    try {
      while (_pendingRequest != null) {
        final _PendingPlayRequest request = _pendingRequest!;
        _pendingRequest = null;
        await _playLatestRequest(request);
      }
    } finally {
      _isDraining = false;
    }
  }

  /// 顺序消费当前最新请求。
  ///
  /// 这里会：
  /// - 解析音源
  /// - 停止当前播放
  /// - 重新设置 source 并启动
  /// - 等待完成事件或超时
  static Future<void> _playLatestRequest(_PendingPlayRequest request) async {
    final Source? source = await _resolveSource(filePath: request.filePath, url: request.url);
    if (source == null) return;
    try {
      await _ensurePlayer(ctx: request.ctx, isMain: request.isMain);
      final AudioPlayerEx player = _audioPlayer!;
      _currentCompleter = Completer<void>();
      await _stopPlayerSilently();
      await player.setSource(source);
      final Duration? baseDuration = await player.getDuration();
      await player.play(
        source: source,
        volume: request.volume,
        balance: request.balance,
        playbackRate: request.playbackRate,
        position: request.position,
        ctx: request.ctx,
        mode: request.mode,
      );
      Duration timeoutDuration = request.timeout;
      if (baseDuration != null && baseDuration > Duration.zero) {
        timeoutDuration = baseDuration + const Duration(seconds: 1);
      }
      try {
        await _currentCompleter!.future.timeout(timeoutDuration);
      } on TimeoutException catch (e) {
        debugPrint('SingletonPlayFileOrNet timeout: $e');
      }
    } catch (e) {
      debugPrint('SingletonPlayFileOrNet error: $e');
      if (request.isRethrow) rethrow;
    } finally {
      _currentCompleter = null;
    }
  }

  /// 停止当前播放，并清空所有待处理请求。
  static Future<void> stop() async {
    _pendingRequest = null;
    _completeCurrentRequest();
    _currentCompleter = null;
    await _stopPlayerSilently();
  }

  /// 释放底层播放器与事件订阅。
  ///
  /// 该方法用于 `quiz_play` 的统一资源释放出口，
  /// 正常做题过程中不应频繁调用。
  static Future<void> disposePlayer() async {
    await stop();
    await _completeSubscription?.cancel();
    await _stateSubscription?.cancel();
    _completeSubscription = null;
    _stateSubscription = null;
    try {
      await _audioPlayer?.dispose();
    } catch (_) {}
    _audioPlayer = null;
  }
}

class _PendingPlayRequest {
  const _PendingPlayRequest({
    required this.filePath,
    required this.url,
    required this.volume,
    required this.balance,
    required this.playbackRate,
    required this.position,
    required this.ctx,
    required this.mode,
    required this.isMain,
    required this.isRethrow,
    required this.timeout,
  });

  final String? filePath;
  final String? url;
  final double? volume;
  final double? balance;
  final double? playbackRate;
  final Duration? position;
  final AudioContext? ctx;
  final PlayerMode? mode;
  final bool isMain;
  final bool isRethrow;
  final Duration timeout;
}
