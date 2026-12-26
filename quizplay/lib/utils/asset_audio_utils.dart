import 'dart:async';

import 'package:audio_player_ex/audio_player_ex.dart';

import 'utils.dart';

class AssetAudioUtils {
  /// 包内音频资源的统一前缀。
  static const String _assetPrefix = 'packages/quiz_play/assets/';

  /// 共享的单例播放器。
  /// 这里只保留一个播放器实例，避免频繁创建/销毁底层原生播放器。
  static AudioPlayerEx? _sharedPlayer;

  /// 播放串行队列。
  /// 所有播放请求都会排进这个队列，避免同一个播放器被并发操作。
  static Future<void> _playQueue = Future<void>.value();

  /// 当前播放请求的代数。
  /// 新请求会递增它，旧请求进入队列后如果发现自己已过期就直接退出。
  static int _playGeneration = 0;

  /// 是否已完成音频上下文初始化。
  static bool _audioContextReady = false;

  /// 成功音效标识。
  static String assetAudiosSuccess = 'success';

  /// 失败音效标识。
  static String assetAudiosFalse = 'error';

  /// 获取共享播放器，不存在时才创建。
  static AudioPlayerEx _getPlayer() {
    _sharedPlayer ??= AudioPlayerEx(prefix: _assetPrefix, businessKey: QuizAudioErrorMonitor.instance.businessKey);
    return _sharedPlayer!;
  }

  /// 确保共享播放器只初始化一次音频上下文。
  static Future<void> _ensureAudioContext() async {
    if (_audioContextReady) return;
    await _getPlayer().setAudioContext(
      audioContext: AudioContext(
        android: AudioContextAndroid(
          isSpeakerphoneOn: false,
          stayAwake: false,
          contentType: AndroidContentType.sonification,
          usageType: AndroidUsageType.game,
          audioFocus: AndroidAudioFocus.gainTransientMayDuck,
        ),
        iOS: AudioContextIOS(
          category: AVAudioSessionCategory.playback,
          options: {AVAudioSessionOptions.mixWithOthers},
        ),
      ),
    );
    _audioContextReady = true;
  }

  /// 使用共享播放器播放资源音频。
  ///
  /// 由于这里只有一个播放器，无法真正并行播放多个音效；
  /// 因此采用“覆盖播放”策略：后一个请求会中断前一个请求。
  static Future<void> _playAsset(
    String assetPath, {
    bool isPlay = true,
    double? volume,
    double? playbackRate,
  }) async {
    if (!isPlay) return;
    final int requestId = ++_playGeneration;
    final AudioPlayerEx player = _getPlayer();

    _playQueue = _playQueue.then((_) async {
      if (requestId != _playGeneration) return;
      await _ensureAudioContext();
      if (requestId != _playGeneration) return;

      // A shared player cannot play multiple effects truly in parallel.
      // The latest request wins by stopping the previous effect first.
      try {
        await player.stop();
      } catch (_) {}

      if (requestId != _playGeneration) return;

      try {
        await player.playFromAsset(
          assetPath: assetPath,
          volume: volume,
          playbackRate: playbackRate,
        );
      } catch (_) {}
    }).catchError((_) {});

    await _playQueue;
  }

  /// 获取点击音效的完整资源路径。
  static String getTap() {
    return "packages/quiz_play/assets/audios/on_tap.wav";
  }

  /// 获取成功音效的完整资源路径。
  static String getBingo() {
    return "packages/quiz_play/assets/audios/success_audio.wav";
  }

  /// 获取错误音效的完整资源路径。
  static String getErr() {
    return "packages/quiz_play/assets/audios/error_audio_0.wav";
  }

  /// 播放“找单词”音效。
  static Future<void> playFindWord({bool isPlay = true}) async {
    await _playAsset(
      'audios/find_word.mp3',
      isPlay: isPlay,
    );
  }

  /// 兼容旧调用，内部复用 `playFindWord()`。
  static Future<void> playFindWord2({bool isPlay = true}) async {
    await playFindWord(isPlay: isPlay);
  }

  /// 兼容旧调用，内部复用 `playTap()`。
  static Future<void> playTap2({bool isPlay = true}) async {
    await playTap(isPlay: isPlay);
  }

  /// 播放点击音效。
  static Future<void> playTap({bool isPlay = true}) async {
    await _playAsset(
      'audios/on_tap.wav',
      isPlay: isPlay,
    );
  }

  /// 兼容旧调用，内部复用 `playBingo()`。
  static Future<void> playBingo2({bool isPlay = true}) async {
    await playBingo(isPlay: isPlay);
  }

  /// 播放成功音效。
  static Future<void> playBingo({bool isPlay = true}) async {
    try {
      await _playAsset(
        'audios/success_audio.wav',
        isPlay: isPlay,
        volume: 0.8,
      );
      await Future.delayed(const Duration(seconds: 1));
    } catch (_) {
      
    }
  }

  /// 兼容旧调用，内部复用 `playErr()`。
  static Future<void> playErr2({bool isPlay = true}) async {
    await playErr(isPlay: isPlay);
  }

  /// 播放错误音效。
  static Future<void> playErr({bool isPlay = true, double volume = 0.4}) async {
    try {
      await _playAsset(
        'audios/error_audio_0.wav',
        isPlay: isPlay,
        volume: volume,
      );
      await Future.delayed(const Duration(milliseconds: 600));
    } catch (_) {}
  }

  /// 释放共享播放器。
  /// 可在包整体退出时调用，确保底层资源被真正回收。
  static Future<void> dispose() async {
    _playGeneration++;
    await _playQueue.catchError((_) {});
    try {
      await _sharedPlayer?.dispose();
    } catch (_) {}
    _sharedPlayer = null;
    _audioContextReady = false;
  }
}
