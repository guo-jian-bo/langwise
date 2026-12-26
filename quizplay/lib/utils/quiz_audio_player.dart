import 'dart:async';
import 'dart:io';

import 'package:audio_player_ex/audio_player_ex.dart' as apx;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

import 'utils.dart';

abstract class QuizAudioSource {
  const QuizAudioSource();
}

class DeviceFileSource extends QuizAudioSource {
  final String path;
  const DeviceFileSource(this.path);
}

class UrlSource extends QuizAudioSource {
  final String url;
  const UrlSource(this.url);
}

class QuizPlayAudioPlayer {
  static bool enableDebugLogs = false;

  final bool forceMediaKit;
  QuizPlayAudioPlayer({this.forceMediaKit = false});
  static Player? _sfxPlayer;
  static Future<void> _sfxQueue = Future<void>.value();
  static int _sfxGeneration = 0;
  static int _windowsInvalidation = 0;

  apx.AudioPlayerEx? _fallback;
  Player? _windowsPlayer;
  Future<void> _opQueue = Future<void>.value();
  int _generation = 0;
  int _seenWindowsInvalidation = _windowsInvalidation;
  Completer<void>? _activeCompleter;
  StreamSubscription? _activeCompleteSub;
  StreamSubscription<bool>? _activePlayingSub;
  StreamSubscription<Duration>? _activePositionWatchSub;
  StreamSubscription<Duration>? _positionSub;
  final StreamController<Duration> _positionController =
  StreamController<Duration>.broadcast();
  Timer? _segmentTimer;

  static void _debugMediaKitAudio(String message) {
    if (!kDebugMode || !enableDebugLogs) return;
    debugPrint('[QuizPlayAudioPlayer][MediaKitAudio] $message');
  }

  static void _debugWindowsSfx(String message) {
    if (!kDebugMode || !enableDebugLogs) return;
    debugPrint('[QuizPlayAudioPlayer][WindowsSfx] $message');
  }

  bool get _useMediaKitPlatform => !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;
  bool get _useMediaKitEffective => forceMediaKit || _useMediaKitPlatform;

  static Future<void> invalidateWindowsAudio() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.windows) return;
    _windowsInvalidation++;
    final player = _sfxPlayer;
    _sfxPlayer = null;
    try {
      await player?.dispose();
    } catch (_) {}
  }

  Future<void> _ensureWindowsPlayerValid() async {
    if (!_useMediaKitEffective) return;
    if (_seenWindowsInvalidation == _windowsInvalidation) return;
    _seenWindowsInvalidation = _windowsInvalidation;
    try {
      await _windowsPlayer?.dispose();
    } catch (_) {}
    _windowsPlayer = null;
    try {
      await _positionSub?.cancel();
    } catch (_) {}
    _positionSub = null;
  }

  Stream<Duration> get onPositionChanged {
    if (_useMediaKitEffective) {
      return _positionController.stream;
    }
    _fallback ??= apx.AudioPlayerEx(businessKey: QuizAudioErrorMonitor.instance.businessKey);
    return _fallback!.onPositionChanged;
  }

  bool get isPlaying {
    if (_useMediaKitEffective) {
      return _windowsPlayer?.state.playing ?? false;
    }
    return _fallback?.isPlaying ?? false;
  }

  Future<void> setAudioContext() async {
    if (_useMediaKitEffective) return;
    _fallback ??= apx.AudioPlayerEx(businessKey: QuizAudioErrorMonitor.instance.businessKey);
    await _fallback!.setAudioContext();
  }

  Future<void> setSource(QuizAudioSource source) async {
    _generation++;
    await _runExclusive(() async {
      await _stopInternal();
      if (_useMediaKitEffective) {
        await _ensureWindowsPlayerValid();
        MediaKit.ensureInitialized();
        _windowsPlayer ??= Player();
        _bindWindowsPositionStream();
        final String mediaSource = _toMediaSource(_sourceToString(source));
        await _windowsPlayer!.open(Media(mediaSource), play: false);
        return;
      }

      _fallback ??= apx.AudioPlayerEx(businessKey: QuizAudioErrorMonitor.instance.businessKey);
      try {
        if (source is DeviceFileSource) {
          await _fallback!.setSource(apx.DeviceFileSource(source.path));
          return;
        }
        if (source is UrlSource) {
          await _fallback!.setSource(apx.UrlSource(source.url));
          return;
        }
      } catch (_) {}
    });
  }

  Future<void> setPlaybackRate(double rate) async {
    _generation++;
    await _runExclusive(() async {
      if (_useMediaKitEffective) {
        await _ensureWindowsPlayerValid();
        try {
          await _windowsPlayer?.setRate(rate);
        } catch (_) {}
        return;
      }
      try {
        await _fallback?.setPlaybackRate(rate);
      } catch (_) {}
    });
  }

  Future<void> playFromUrl({
    required String url,
    double? playbackRate,
  }) async {
    final int requestId = ++_generation;
    await _runExclusive(() async {
      if (requestId != _generation) return;
      await _stopInternal();
      if (requestId != _generation) return;

      if (_useMediaKitEffective) {
        await _ensureWindowsPlayerValid();
        MediaKit.ensureInitialized();
        _windowsPlayer ??= Player();
        _bindWindowsPositionStream();
        await _windowsPlayer!.open(Media(_toMediaSource(url)), play: false);
        if (playbackRate != null) {
          try {
            await _windowsPlayer!.setRate(playbackRate);
          } catch (_) {}
        }
        await _windowsPlayer!.setVolume(100.0);
        await _windowsPlayer!.play();
        return;
      }

      _fallback ??= apx.AudioPlayerEx(businessKey: QuizAudioErrorMonitor.instance.businessKey);
      try {
        await _fallback!.playFromUrl(url: url, playbackRate: playbackRate);
      } catch (_) {}
    });
  }

  Future<void> playFromFile({
    required String filePath,
    double? playbackRate,
  }) async {
    final int requestId = ++_generation;
    await _runExclusive(() async {
      if (requestId != _generation) return;
      await _stopInternal();
      if (requestId != _generation) return;

      if (_useMediaKitEffective) {
        await _ensureWindowsPlayerValid();
        MediaKit.ensureInitialized();
        _windowsPlayer ??= Player();
        _bindWindowsPositionStream();
        await _windowsPlayer!
            .open(Media(_toMediaSource(filePath)), play: false);
        if (playbackRate != null) {
          try {
            await _windowsPlayer!.setRate(playbackRate);
          } catch (_) {}
        }
        await _windowsPlayer!.setVolume(100.0);
        await _windowsPlayer!.play();
        return;
      }

      _fallback ??= apx.AudioPlayerEx(businessKey: QuizAudioErrorMonitor.instance.businessKey);
      try {
        await _fallback!.playFromFile(
          filePath: filePath, playbackRate: playbackRate);
      } catch (_) {}
    });
  }

  Future<void> playSegment({
    required QuizAudioSource source,
    required Duration startTime,
    required Duration endTime,
    double? playbackRate,
  }) async {
    _generation++;
    await _runExclusive(() async {
      await _stopInternal();

      if (_useMediaKitEffective) {
        await _ensureWindowsPlayerValid();
        MediaKit.ensureInitialized();
        _windowsPlayer ??= Player();
        _bindWindowsPositionStream();
        final String mediaSource = _toMediaSource(_sourceToString(source));
        await _windowsPlayer!.open(Media(mediaSource), play: false);
        if (playbackRate != null) {
          try {
            await _windowsPlayer!.setRate(playbackRate);
          } catch (_) {}
        }
        await _windowsPlayer!.setVolume(100.0);
        try {
          await _windowsPlayer!.seek(startTime);
        } catch (_) {}
        await _windowsPlayer!.play();

        final Duration playDuration = endTime - startTime;
        if (playDuration > Duration.zero) {
          _segmentTimer?.cancel();
          _segmentTimer = Timer(playDuration, () {
            stop();
          });
        }
        return;
      }

      try {
        _fallback ??= apx.AudioPlayerEx(businessKey: QuizAudioErrorMonitor.instance.businessKey);
        if (source is DeviceFileSource) {
          await _fallback!.playSegment(
            source: apx.DeviceFileSource(source.path),
            startTime: startTime,
            endTime: endTime,
            playbackRate: playbackRate,
          );
          return;
        }
        if (source is UrlSource) {
          await _fallback!.playSegment(
            source: apx.UrlSource(source.url),
            startTime: startTime,
            endTime: endTime,
            playbackRate: playbackRate,
          );
          return;
        }
      } catch (_) {}
    });
  }

  Future<void> stop() async {
    if (_useMediaKitEffective) {
      _debugMediaKitAudio('stop() called generation=${_generation + 1}');
    }
    _generation++;
    await _stopInternal();
  }

  Future<void> _stopInternal() async {
    _segmentTimer?.cancel();
    _segmentTimer = null;
    if (_activeCompleter != null && !(_activeCompleter?.isCompleted ?? true)) {
      _activeCompleter?.complete();
    }
    _activeCompleter = null;
    await _activeCompleteSub?.cancel();
    _activeCompleteSub = null;
    await _activePlayingSub?.cancel();
    _activePlayingSub = null;
    await _activePositionWatchSub?.cancel();
    _activePositionWatchSub = null;

    if (_useMediaKitEffective) {
      try {
        await _windowsPlayer?.stop();
      } catch (_) {}
      return;
    }
    try {
      await _fallback?.stop();
    } catch (_) {}
  }

  Future<void> dispose() async {
    await _runExclusive(() async {
      _generation++;
      await _stopInternal();

      if (_useMediaKitEffective) {
        try {
          await _windowsPlayer?.dispose();
        } catch (_) {}
        _windowsPlayer = null;
        await _positionSub?.cancel();
        _positionSub = null;
        return;
      }
      try {
        await _fallback?.dispose();
      } catch (_) {}
      _fallback = null;
    });
  }

  Future<void> playFileOrNetSync({
    String? filePath,
    String? url,
    double? playbackRate,
    double volume = 1.0,
    Duration timeout = const Duration(seconds: 30),
  }) {
    final int requestId = ++_generation;
    return _runExclusive(() async {
      if (filePath == null && url == null) return;
      if (requestId != _generation) return;
      await _stopInternal();
      if (requestId != _generation) return;

      if (_useMediaKitEffective) {
        await _ensureWindowsPlayerValid();
        MediaKit.ensureInitialized();
        _windowsPlayer ??= Player();
        _bindWindowsPositionStream();

        final String source = (filePath != null && filePath.trim().isNotEmpty)
            ? filePath.trim()
            : url!.trim();
        final String mediaSource = _toMediaSource(source);

        await _windowsPlayer!.open(Media(mediaSource), play: false);
        if (requestId != _generation) return;
        if (playbackRate != null) {
          try {
            await _windowsPlayer!.setRate(playbackRate);
          } catch (_) {}
        }
        if (requestId != _generation) return;
        await _windowsPlayer!
            .setVolume((volume * 100).round().clamp(0, 100).toDouble());
        _debugMediaKitAudio('playFileOrNetSync request#$requestId opened volume=$volume rate=${playbackRate ?? 1.0} source=$mediaSource');

        final completer = Completer<void>();
        _activeCompleter = completer;
        bool playbackStarted = false;
        DateTime? playInvokedAt;
        _activePlayingSub = _windowsPlayer!.stream.playing.listen((playing) {
          if (requestId != _generation) return;
          if (playing) {
            playbackStarted = true;
            return;
          }
          if (playInvokedAt != null && playbackStarted && !completer.isCompleted) {
            _debugMediaKitAudio('playFileOrNetSync request#$requestId completed accepted (playing=false fallback)');
            completer.complete();
          }
        });
        _activePositionWatchSub = _windowsPlayer!.stream.position.listen((pos) {
          if (requestId != _generation) return;
          if (pos > Duration.zero) {
            playbackStarted = true;
          }
        });
        _activeCompleteSub = _windowsPlayer!.stream.completed.listen((completed) {
          if (requestId != _generation) return;
          if (!completed) return;
          if (playInvokedAt == null) {
            _debugMediaKitAudio('playFileOrNetSync request#$requestId completed ignored (before play invoked)');
            return;
          }
          if (!playbackStarted &&
              DateTime.now().difference(playInvokedAt) < const Duration(milliseconds: 120)) {
            _debugMediaKitAudio('playFileOrNetSync request#$requestId completed ignored (not started)');
            return;
          }
          if (!completer.isCompleted) {
            _debugMediaKitAudio('playFileOrNetSync request#$requestId completed accepted');
            completer.complete();
          }
        });

        try {
          await _windowsPlayer!.play();
          playInvokedAt = DateTime.now();
          _debugMediaKitAudio('playFileOrNetSync request#$requestId play invoked source=$mediaSource');
        } catch (_) {
          await _activeCompleteSub?.cancel();
          _activeCompleteSub = null;
          await _activePlayingSub?.cancel();
          _activePlayingSub = null;
          await _activePositionWatchSub?.cancel();
          _activePositionWatchSub = null;
          _activeCompleter = null;
          return;
        }

        bool timedOut = false;
        try {
          await completer.future.timeout(timeout);
        } catch (_) {
          timedOut = true;
          _debugMediaKitAudio('playFileOrNetSync request#$requestId wait timeout=$timeout');
        }

        if (timedOut && requestId == _generation) {
          try {
            await _windowsPlayer!.stop();
          } catch (_) {}
          _debugMediaKitAudio('playFileOrNetSync request#$requestId stopped due to timeout');
        }
        await _activeCompleteSub?.cancel();
        _activeCompleteSub = null;
        await _activePlayingSub?.cancel();
        _activePlayingSub = null;
        await _activePositionWatchSub?.cancel();
        _activePositionWatchSub = null;
        if (identical(_activeCompleter, completer)) {
          _activeCompleter = null;
        }
        return;
      }

      _fallback ??= apx.AudioPlayerEx(businessKey: QuizAudioErrorMonitor.instance.businessKey);
      if (requestId != _generation) return;
      try {
        await _fallback!.playFileOrNetSync(
          filePath: filePath,
          url: url,
          playbackRate: playbackRate,
        );
      } catch (_) {}
    });
  }

  static Future<void> playAssetOnce({
    required String assetPath,
    required String prefix,
    double volume = 1.0,
    double? playbackRate,
  }) async {
    if (!(Platform.isWindows || Platform.isIOS || Platform.isMacOS)) {
      await apx.SinglePlay.playAsset(
        assetPath: assetPath,
        prefix: prefix,
        isMain: false,
        volume: volume,
        playbackRate: playbackRate,
      );
      return;
    }

    MediaKit.ensureInitialized();
    final int requestId = ++_sfxGeneration;
    _sfxQueue = _sfxQueue.then((_) async {
      _sfxPlayer ??= Player();
      final player = _sfxPlayer!;
      StreamSubscription? sub;
      StreamSubscription<bool>? playingSub;
      try {
        final key = '$prefix$assetPath';
        _debugWindowsSfx('request#$requestId start asset=$key');
        try {
          await player.stop();
          _debugWindowsSfx('request#$requestId previous player stopped');
        } catch (e) {
          _debugWindowsSfx('request#$requestId stop previous failed: $e');
        }
        final filePath = await _materializeAssetToFile(key);
        try {
          final file = File(filePath);
          final exists = await file.exists();
          final length = exists ? await file.length() : -1;
          _debugWindowsSfx(
            'request#$requestId asset materialized path=$filePath exists=$exists length=$length',
          );
        } catch (e) {
          _debugWindowsSfx('request#$requestId inspect file failed: $e');
        }
        await player.open(Media(_toMediaSource(filePath)), play: false);
        _debugWindowsSfx('request#$requestId player opened');
        await player.setVolume(
            (volume * 100).round().clamp(0, 100).toDouble());
        _debugWindowsSfx('request#$requestId volume=${(volume * 100).round().clamp(0, 100)}');
        if (playbackRate != null) {
          try {
            await player.setRate(playbackRate);
            _debugWindowsSfx('request#$requestId playbackRate=$playbackRate');
          } catch (e) {
            _debugWindowsSfx('request#$requestId setRate failed: $e');
          }
        }

        final completer = Completer<void>();
        bool playbackStarted = false;
        playingSub = player.stream.playing.listen((playing) {
          _debugWindowsSfx('request#$requestId playing=$playing');
          if (playing) {
            playbackStarted = true;
          }
        });
        sub = player.stream.completed.listen((completed) {
          _debugWindowsSfx(
            'request#$requestId completed=$completed playbackStarted=$playbackStarted',
          );
          if (playbackStarted && completed && !completer.isCompleted) {
            completer.complete();
          }
        });
        await player.play();
        _debugWindowsSfx('request#$requestId play invoked');
        try {
          await completer.future.timeout(const Duration(seconds: 4));
          _debugWindowsSfx('request#$requestId completed normally');
        } catch (e) {
          _debugWindowsSfx('request#$requestId completion wait timeout/error: $e');
          await Future.delayed(const Duration(milliseconds: 200));
        }
        try {
          await player.stop();
          _debugWindowsSfx('request#$requestId player stopped');
        } catch (e) {
          _debugWindowsSfx('request#$requestId stop failed: $e');
        }
      } catch (e, st) {
        _debugWindowsSfx('request#$requestId failed: $e');
        _debugWindowsSfx('$st');
      } finally {
        try {
          await sub?.cancel();
        } catch (e) {
          _debugWindowsSfx('request#$requestId cancel completed sub failed: $e');
        }
        try {
          await playingSub?.cancel();
        } catch (e) {
          _debugWindowsSfx('request#$requestId cancel playing sub failed: $e');
        }
      }
    }).catchError((_) {});
    await _sfxQueue;
  }

  Future<void> _runExclusive(Future<void> Function() action) {
    _opQueue = _opQueue.then((_) => action()).catchError((_) {});
    return _opQueue;
  }

  static Future<String> _materializeAssetToFile(String assetKey) async {
    final Directory dir = await getTemporaryDirectory();
    final Directory outDir = Directory('${dir.path}/quizplay_audio_assets');
    if (!await outDir.exists()) {
      await outDir.create(recursive: true);
    }

    final safeName = assetKey
        .replaceAll('packages/quiz_play/', '')
        .replaceAll(RegExp(r'[^a-zA-Z0-9._-]+'), '_');
    final File outFile = File('${outDir.path}/$safeName');
    if (await outFile.exists() && await outFile.length() > 0) {
      return outFile.path;
    }

    ByteData data;
    try {
      data = await rootBundle.load(assetKey);
    } catch (_) {
      final String alt = assetKey.startsWith('packages/quiz_play/')
          ? assetKey.substring('packages/quiz_play/'.length)
          : 'packages/quiz_play/$assetKey';
      data = await rootBundle.load(alt);
    }
    final Uint8List bytes = data.buffer.asUint8List();
    await outFile.writeAsBytes(bytes, flush: true);
    return outFile.path;
  }

  static Future<String> materializeAssetToFile({
    required String assetPath,
    required String prefix,
  }) async {
    return _materializeAssetToFile('$prefix$assetPath');
  }

  static String _toMediaSource(String source) {
    final String s = source.trim();
    if (s.startsWith('http://') || s.startsWith('https://')) {
      return s;
    }
    if (s.startsWith('file://')) {
      return s;
    }
    try {
      if (File(s).existsSync()) {
        return Uri.file(s).toString();
      }
    } catch (_) {}
    return s;
  }

  void _bindWindowsPositionStream() {
    _positionSub ??= _windowsPlayer?.stream.position.listen((pos) {
      _positionController.add(pos);
    });
  }

  static String _sourceToString(QuizAudioSource source) {
    if (source is DeviceFileSource) return source.path;
    if (source is UrlSource) return source.url;
    return '';
  }
}
