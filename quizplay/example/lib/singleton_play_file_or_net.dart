import 'dart:async';
import 'dart:io';

import 'package:audio_player_ex/audio_player_ex.dart';
import 'package:flutter/foundation.dart';
import 'package:quiz_play/utils/utils.dart';

/// 用于实验的单例短音播放器。
/// 目标是验证“复用单个播放器实例”是否能明显缓解长时间运行后的失声问题。
class SingletonPlayFileOrNet {
  SingletonPlayFileOrNet._();

  static AudioPlayerEx? _audioPlayer;
  static StreamSubscription<void>? _completeSubscription;
  static StreamSubscription<PlayerState>? _stateSubscription;
  static Completer<void>? _currentCompleter;
  static _PendingPlayRequest? _pendingRequest;
  static bool _isDraining = false;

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
    ));
  }

  static void _bindPlayerStreams() {
    _completeSubscription?.cancel();
    _stateSubscription?.cancel();
    _completeSubscription = _audioPlayer!.onPlayerComplete.listen((_) {
      final Completer<void>? completer = _currentCompleter;
      if (completer != null && !completer.isCompleted) {
        completer.complete();
      }
    });
    _stateSubscription =
        _audioPlayer!.onPlayerStateChanged.listen((PlayerState state) {
      final Completer<void>? completer = _currentCompleter;
      if (state != PlayerState.playing &&
          completer != null &&
          !completer.isCompleted) {
        completer.complete();
      }
    }, onError: (_) {
      final Completer<void>? completer = _currentCompleter;
      if (completer != null && !completer.isCompleted) {
        completer.complete();
      }
    });
  }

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
      try {
        await _audioPlayer?.stop();
      } catch (_) {}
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

  static Future<void> _playLatestRequest(_PendingPlayRequest request) async {
    final Source? source =
        await _resolveSource(filePath: request.filePath, url: request.url);
    if (source == null) return;
    try {
      await _ensurePlayer(ctx: request.ctx, isMain: request.isMain);
      final AudioPlayerEx player = _audioPlayer!;
      _currentCompleter = Completer<void>();
      try {
        await player.stop();
      } catch (_) {}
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

  static Future<void> stop() async {
    _pendingRequest = null;
    final Completer<void>? completer = _currentCompleter;
    if (completer != null && !completer.isCompleted) {
      completer.complete();
    }
    _currentCompleter = null;
    try {
      await _audioPlayer?.stop();
    } catch (_) {}
  }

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
