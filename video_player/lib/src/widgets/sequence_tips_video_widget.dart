import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:ui_essentials/ui_essentials.dart';
import 'package:video_player/src/control_widgets/tap_scale_widget.dart';

typedef SequenceTipsVideoExpandHandler =
    FutureOr<void> Function(
      BuildContext context,
      SequenceTipsVideoWidget widget,
    );

enum SequenceTipsVideoFinishReason {
  completed,
  stopped,
  sourceChanged,
}

class SequenceTipsVideoWidgetController {
  _SequenceTipsVideoWidgetState? _state;
  Completer<void>? _attachCompleter;
  double? _volume;

  bool get isPlaying => _state?._isPlaying ?? false;
  bool get isPlayingEffective => _state?._isPlayingEffective ?? false;
  double get playbackRate => _state?._effectivePlaybackRate ?? 1.0;
  String? get currentVideoPath => _state?.widget.videoPath;
  VideoController? get videoRenderController => _state?._videoController;
  double? get volume => _volume;
  bool get isReadyForExternalRender =>
      (_state?._isPreloaded ?? false) &&
      (_state?._isFirstFrameReady ?? false) &&
      _state?._videoController != null;

  Future<void> _waitUntilAttached() async {
    if (_state != null) return;
    _attachCompleter ??= Completer<void>();
    await _attachCompleter?.future;
  }

  Future<void> preload() async {
    await _waitUntilAttached();
    await _state?._preloadMedia();
  }

  Future<bool> waitUntilReadyForExternalRender({
    Duration timeout = const Duration(seconds: 5),
  }) async {
    await _waitUntilAttached();
    final DateTime deadline = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(deadline)) {
      if (isReadyForExternalRender) return true;
      await WidgetsBinding.instance.endOfFrame;
      await Future<void>.delayed(const Duration(milliseconds: 16));
    }
    return isReadyForExternalRender;
  }

  Future<void> playOnce({bool? muted}) async {
    await _waitUntilAttached();
    await _state?._playOnce(muted: muted);
  }

  Future<void> setPlaybackRate(double rate) async {
    if (_state == null) return;
    await _state?._setPlaybackRate(rate);
  }

  Future<void> setVolume(double volume) async {
    _volume = volume.clamp(0.0, 100.0);
    await _state?._setVolume(_volume!);
  }

  Future<bool> waitUntilBoundToVideo(
    String videoPath, {
    Duration timeout = const Duration(seconds: 2),
  }) async {
    final DateTime deadline = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(deadline)) {
      if (_state != null && _state?.widget.videoPath == videoPath) {
        return true;
      }
      await WidgetsBinding.instance.endOfFrame;
      await Future<void>.delayed(const Duration(milliseconds: 16));
    }
    return _state != null && _state?.widget.videoPath == videoPath;
  }

  Future<bool> playOnceWithAutoReload({
    bool? muted,
    int autoReloadTimes = 0,
  }) async {
    await _waitUntilAttached();
    return await _state?._playOnceWithAutoReload(
          muted: muted,
          autoReloadTimes: autoReloadTimes,
        ) ??
        false;
  }

  Future<void> stopAndReset() async {
    if (_state == null) return;
    await _state?._stopAndReset(
      finishReason: SequenceTipsVideoFinishReason.stopped,
    );
  }

  Future<void> release() async {
    if (_state == null) return;
    await _state?._releasePlayer();
  }
}

class SequenceTipsVideoWidget extends StatefulWidget {
  static SequenceTipsVideoExpandHandler? expandHandler;

  final Color backColor;
  final BoxBorder? border;
  final String posterPath;
  final String? posterFallbackPath;
  final String videoPath;
  final double width;
  final double height;
  final double? borderRadius;
  final bool showLight;
  final bool lightEffect;
  final bool borderLight;
  final bool showExpandButton;
  final bool autoPlayOnce;
  final bool autoPlayMuted;
  final double? startSeconds;
  final double? endSeconds;
  final List<String?>? lines;
  final String? ass;
  final String? translateAss;
  final Object? glossList;
  final FutureOr<void> Function()? onWillPlay;
  final FutureOr<bool> Function()? onBeforeExpand;
  final FutureOr<void> Function()? onExpand;
  final FutureOr<void> Function()? onCompleted;
  final ValueChanged<bool>? onPlayingChanged;
  final ValueChanged<bool>? onFirstFrameReadyChanged;
  final ValueChanged<Duration>? onPositionChanged;
  final ValueChanged<SequenceTipsVideoFinishReason>? onFinished;
  final SequenceTipsVideoWidgetController? controller;
  final bool isDemo;
  final bool enableInternalTapToPlay;
  final bool hideCenterPlayButtonUntilFirstPlay;
  final bool showCenterPlayButton;
  final double playbackRate;

  const SequenceTipsVideoWidget({
    super.key,
    required this.posterPath,
    this.posterFallbackPath,
    required this.videoPath,
    this.width = double.infinity,
    this.height = double.infinity,
    this.backColor = Colors.transparent,
    this.border,
    this.borderRadius,
    this.showLight = true,
    this.lightEffect = false,
    this.borderLight = false,
    this.showExpandButton = true,
    this.autoPlayOnce = false,
    this.autoPlayMuted = false,
    this.startSeconds,
    this.endSeconds,
    this.lines,
    this.ass,
    this.translateAss,
    this.glossList,
    this.onWillPlay,
    this.onBeforeExpand,
    this.onExpand,
    this.onCompleted,
    this.onPlayingChanged,
    this.onFirstFrameReadyChanged,
    this.onPositionChanged,
    this.onFinished,
    this.controller,
    this.isDemo = false,
    this.enableInternalTapToPlay = true,
    this.hideCenterPlayButtonUntilFirstPlay = false,
    this.showCenterPlayButton = true,
    this.playbackRate = 1.0,
  });

  @override
  State<SequenceTipsVideoWidget> createState() =>
      _SequenceTipsVideoWidgetState();
}

class _SequenceTipsVideoWidgetState extends State<SequenceTipsVideoWidget> {
  static bool _mediaKitInitialized = false;
  static const Duration _progressSnapTolerance = Duration(milliseconds: 50);
  static const Duration _playbackFinishedTolerance =
      Duration(milliseconds: 250);
  static const Duration _playbackWatchdogPadding =
      Duration(milliseconds: 1200);
  static const Duration _playbackWatchdogMinTimeout = Duration(seconds: 3);
  static const int _maxVideoLoadRetries = 3;
  static const Duration _videoOpenTimeout = Duration(seconds: 5);
  static const Duration _firstFrameTimeout = Duration(seconds: 5);

  Player? _player;
  VideoController? _videoController;
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration>? _durationSub;
  StreamSubscription<bool>? _completedSub;
  StreamSubscription<bool>? _playingSub;
  Completer<void>? _playCompleter;
  Future<void>? _initFuture;
  Future<void>? _preloadFuture;
  Future<void> _playerLifecycleTask = Future<void>.value();
  Timer? _playbackWatchdogTimer;

  final ValueNotifier<Duration> _positionNotifier =
      ValueNotifier(Duration.zero);
  final ValueNotifier<bool> _fullscreenPlayingNotifier =
      ValueNotifier(false);

  bool _isStopping = false;
  bool _isPlaying = false;
  bool _isPreloaded = false;
  bool _isFirstFrameReady = false;
  bool _hasPlayedOnce = false;
  bool _didTryInitPlayer = false;
  double? _volume;

  Duration _lastKnownPosition = Duration.zero;
  Duration _mediaDuration = Duration.zero;

  bool get _isPlayingEffective => _isPlaying || (_player?.state.playing ?? false);
  double get _effectivePlaybackRate => widget.playbackRate > 0 ? widget.playbackRate : 1.0;
  bool get _hasVideo => widget.videoPath.trim().isNotEmpty;
  double get _effectiveBorderRadius => widget.borderRadius ?? 30.wMin;

  Duration get _clipStart {
    final double value = widget.startSeconds ?? 0;
    return Duration(milliseconds: (value * 1000).round());
  }

  Duration? get _clipEnd {
    final double? value = widget.endSeconds;
    if (value == null || value <= 0) return null;
    return Duration(milliseconds: (value * 1000).round());
  }

  Duration? get _effectiveClipEnd {
    final Duration? explicitEnd = _clipEnd;
    if (explicitEnd != null) return explicitEnd;
    if (_mediaDuration <= _clipStart) return null;
    return _mediaDuration;
  }

  Duration get _clipDuration {
    final Duration? end = _effectiveClipEnd;
    if (end == null) return Duration.zero;
    final Duration duration = end - _clipStart;
    return duration.isNegative ? Duration.zero : duration;
  }

  void _updateFirstFrameReady(bool value) {
    if (_isFirstFrameReady == value) return;
    _isFirstFrameReady = value;
    widget.onFirstFrameReadyChanged?.call(value);
  }

  @override
  void initState() {
    super.initState();
    widget.controller?._state = this;
    _volume = widget.controller?._volume;
    if (!(widget.controller?._attachCompleter?.isCompleted ?? true)) {
      widget.controller?._attachCompleter?.complete();
    }
    if (widget.autoPlayOnce && _hasVideo && !widget.isDemo) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        await _playOnce(muted: widget.autoPlayMuted);
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    unawaited(_syncPlayerInitState());
  }

  @override
  void didUpdateWidget(covariant SequenceTipsVideoWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      if (oldWidget.controller?._state == this) {
        oldWidget.controller?._state = null;
      }
      widget.controller?._state = this;
      _volume = widget.controller?._volume;
      if (_volume != null) {
        unawaited(_setVolume(_volume!));
      }
      if (!(widget.controller?._attachCompleter?.isCompleted ?? true)) {
        widget.controller?._attachCompleter?.complete();
      }
    }

    final bool didVideoSourceChange =
        oldWidget.videoPath != widget.videoPath ||
        oldWidget.startSeconds != widget.startSeconds ||
        oldWidget.endSeconds != widget.endSeconds;
    if (didVideoSourceChange) {
      final bool wasPlaying = _isPlayingEffective;
      _hasPlayedOnce = false;
      _isPlaying = false;
      _isPreloaded = false;
      _updateFirstFrameReady(false);
      _didTryInitPlayer = false;
      _lastKnownPosition = Duration.zero;
      _mediaDuration = Duration.zero;
      _positionNotifier.value = Duration.zero;
      _fullscreenPlayingNotifier.value = false;
      if (_player != null || _videoController != null) {
        unawaited(
          _releasePlayer(
            finishReason: wasPlaying
                ? SequenceTipsVideoFinishReason.sourceChanged
                : null,
          ),
        );
      }
    }

    if (oldWidget.playbackRate != widget.playbackRate) {
      unawaited(_setPlaybackRate(widget.playbackRate));
    }
    unawaited(_syncPlayerInitState());
  }

  Future<T> _enqueuePlayerLifecycle<T>(Future<T> Function() action) {
    final Completer<T> completer = Completer<T>();
    _playerLifecycleTask = _playerLifecycleTask.catchError((_) {}).then((_) async {
      try {
        completer.complete(await action());
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  Future<void> _syncPlayerInitState() async {
    if (widget.isDemo || !_hasVideo) {
      _didTryInitPlayer = false;
      if (_player != null || _videoController != null) {
        await _releasePlayer();
      }
      return;
    }
    if (_didTryInitPlayer) return;
    _didTryInitPlayer = true;
    try {
      await _ensurePlayerInitialized();
    } catch (_) {
      _didTryInitPlayer = false;
      rethrow;
    }
  }

  Future<void> _initPlayer() async {
    if (!_hasVideo) return;
    if (_player != null && _videoController != null) return;
    if (!_mediaKitInitialized) {
      MediaKit.ensureInitialized();
      _mediaKitInitialized = true;
    }

    _player = Player();
    _videoController = VideoController(_player!);

    _durationSub = _player?.stream.duration.listen((duration) {
      _mediaDuration = duration;
    });

    _positionSub = _player?.stream.position.listen((position) async {
      _lastKnownPosition = position;
      widget.onPositionChanged?.call(position);

      final Duration normalizedPosition = _getDisplayProgressPosition(position);
      _positionNotifier.value = normalizedPosition;

      final Duration? end = _clipEnd;
      if (end == null) return;
      if (_isPlaying && position >= end) {
        await _stopAndReset(
          finishReason: SequenceTipsVideoFinishReason.completed,
        );
      }
    });

    _completedSub = _player?.stream.completed.listen((completed) async {
      if (_isPlaying && completed) {
        await _stopAndReset(
          finishReason: SequenceTipsVideoFinishReason.completed,
        );
      }
    });

    _playingSub = _player?.stream.playing.listen((playing) async {
      final bool wasPlaying = _isPlaying;
      if (wasPlaying == playing) return;
      _isPlaying = playing;
      _fullscreenPlayingNotifier.value = playing;
      widget.onPlayingChanged?.call(playing);

      if (
          !playing &&
          wasPlaying &&
          !_isStopping &&
          _isPlaybackPendingCompletion() &&
          _isNearClipEnd(_lastKnownPosition)) {
        await _stopAndReset(
          finishReason: SequenceTipsVideoFinishReason.completed,
        );
        return;
      }

      if (mounted) {
        setState(() {});
      }
    });

    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _ensurePlayerInitialized() async {
    if (!_hasVideo) return;
    if (_player != null && _videoController != null) return;
    if (_initFuture != null) {
      await _initFuture;
      return;
    }
    final Future<void> future = _enqueuePlayerLifecycle(() async {
      if (!_hasVideo) return;
      if (_player != null && _videoController != null) return;
      await _initPlayer();
    });
    _initFuture = future;
    try {
      await future;
    } finally {
      if (identical(_initFuture, future)) {
        _initFuture = null;
      }
    }
  }

  Future<void> _preloadMedia() async {
    if (!_hasVideo || widget.isDemo) return;
    await _ensurePlayerInitialized();
    if (_player == null) return;
    if (_isPreloaded) return;
    if (_preloadFuture != null) {
      await _preloadFuture;
      return;
    }

    final Future<void> future = _doPreloadMedia();
    _preloadFuture = future;
    try {
      await future;
    } finally {
      if (identical(_preloadFuture, future)) {
        _preloadFuture = null;
      }
    }
  }

  Future<void> _doPreloadMedia() async {
    Object? lastError;
    for (int attempt = 0; attempt < _maxVideoLoadRetries; attempt++) {
      try {
        await _performPreloadAttempt();
        _positionNotifier.value = Duration.zero;
        _fullscreenPlayingNotifier.value = false;
        _isPreloaded = true;
        _updateFirstFrameReady(true);
        if (mounted) {
          setState(() {});
        }
        return;
      } catch (error) {
        lastError = error;
        _isPreloaded = false;
        _updateFirstFrameReady(false);
        try {
          await _player?.stop();
        } catch (_) {}
        if (attempt < _maxVideoLoadRetries - 1) {
          await Future<void>.delayed(
            Duration(milliseconds: 300 * (attempt + 1)),
          );
        }
      }
    }
    if (lastError != null) {
      throw lastError;
    }
  }

  Future<void> _performPreloadAttempt() async {
    _updateFirstFrameReady(false);
    await _player
        ?.open(Media(_normalizeMediaSourcePath(widget.videoPath)), play: false)
        .timeout(_videoOpenTimeout);
    await _player?.pause();
    await _player?.seek(_clipStart);
    await _player?.setRate(_effectivePlaybackRate);
    if (widget.autoPlayMuted) {
      await _player?.setVolume(0);
    } else if (_volume != null) {
      await _player?.setVolume(_volume!);
    }
    await _videoController?.waitUntilFirstFrameRendered.timeout(
      _firstFrameTimeout,
    );
  }

  Future<void> _setVolume(double volume) async {
    _volume = volume.clamp(0.0, 100.0);
    try {
      await _player?.setVolume(_volume!);
    } catch (_) {}
  }

  Future<void> _setPlaybackRate(double rate) async {
    try {
      await _player?.setRate(rate > 0 ? rate : 1.0);
    } catch (_) {}
  }

  Future<bool> _playOnce({bool? muted}) async {
    if (!_hasVideo || widget.isDemo) return false;
    if (_isPlayingEffective) return true;

    final bool effectiveMuted = muted ?? widget.autoPlayMuted;
    await widget.onWillPlay?.call();

    try {
      await _preloadMedia();
      await _stopAndReset(silent: true);
    } catch (_) {
      return false;
    }

    if (!mounted || _player == null) return false;

    _isPlaying = true;
    _hasPlayedOnce = true;
    _fullscreenPlayingNotifier.value = true;
    widget.onPlayingChanged?.call(true);
    if (mounted) {
      setState(() {});
    }

    _playCompleter = Completer<void>();
    _startPlaybackWatchdog();

    try {
      if (effectiveMuted) {
        await _player?.setVolume(0);
      } else if (_volume != null) {
        await _player?.setVolume(_volume!);
      }
      await _player?.seek(_clipStart);
      await _player?.play();
      await _playCompleter?.future;
      return true;
    } catch (_) {
      await _stopAndReset();
      return false;
    }
  }

  Future<void> _reloadPlayerForRetry() async {
    await _releasePlayer();
    await _preloadMedia();
  }

  Future<bool> _playOnceWithAutoReload({
    bool? muted,
    int autoReloadTimes = 0,
  }) async {
    final int totalAttempts = max(1, autoReloadTimes + 1);
    for (int attempt = 0; attempt < totalAttempts; attempt++) {
      final bool played = await _playOnce(muted: muted);
      if (played) return true;
      if (attempt >= totalAttempts - 1) break;
      try {
        await _reloadPlayerForRetry();
      } catch (_) {}
    }
    return false;
  }

  Future<void> _stopAndReset({
    bool silent = false,
    SequenceTipsVideoFinishReason? finishReason,
  }) async {
    if (_player == null || _isStopping) return;
    _isStopping = true;
    try {
      await _player?.pause();
      await _player?.seek(_clipStart);
      if (_volume != null) {
        await _player?.setVolume(_volume!);
      }
    } catch (_) {}

    _cancelPlaybackWatchdog();
    _positionNotifier.value = Duration.zero;
    _fullscreenPlayingNotifier.value = false;
    _lastKnownPosition = _clipStart;
    _isPlaying = false;
    if (!silent) {
      widget.onPlayingChanged?.call(false);
    }
    if (mounted) {
      setState(() {});
    }
    if (_playCompleter != null && !(_playCompleter?.isCompleted ?? true)) {
      _playCompleter?.complete();
    }
    _playCompleter = null;

    if (finishReason != null) {
      widget.onFinished?.call(finishReason);
      if (finishReason == SequenceTipsVideoFinishReason.completed) {
        widget.onCompleted?.call();
      }
    }
    _isStopping = false;
  }

  Future<void> _releasePlayer({
    SequenceTipsVideoFinishReason? finishReason,
  }) async {
    await _enqueuePlayerLifecycle(() async {
      await _releasePlayerInternal(finishReason: finishReason);
    });
  }

  Future<void> _releasePlayerInternal({
    SequenceTipsVideoFinishReason? finishReason,
  }) async {
    if (_player == null) {
      _cancelPlaybackWatchdog();
      _preloadFuture = null;
      _isPlaying = false;
      _isPreloaded = false;
      _updateFirstFrameReady(false);
      _lastKnownPosition = Duration.zero;
      _mediaDuration = Duration.zero;
      _positionNotifier.value = Duration.zero;
      _fullscreenPlayingNotifier.value = false;
      _videoController = null;
      await _positionSub?.cancel();
      _positionSub = null;
      await _durationSub?.cancel();
      _durationSub = null;
      await _completedSub?.cancel();
      _completedSub = null;
      await _playingSub?.cancel();
      _playingSub = null;
      _initFuture = null;
      if (mounted) {
        setState(() {});
      }
      if (finishReason != null) {
        widget.onFinished?.call(finishReason);
      }
      return;
    }

    final Player? player = _player;
    _player = null;
    _videoController = null;
    if (!(_playCompleter?.isCompleted ?? true)) {
      _playCompleter?.complete();
    }
    _playCompleter = null;
    _cancelPlaybackWatchdog();
    _preloadFuture = null;
    _isPlaying = false;
    _isPreloaded = false;
    _updateFirstFrameReady(false);
    _lastKnownPosition = Duration.zero;
    _mediaDuration = Duration.zero;
    _positionNotifier.value = Duration.zero;
    _fullscreenPlayingNotifier.value = false;
    try {
      await player?.stop();
    } catch (_) {}
    try {
      await player?.dispose();
    } catch (_) {}
    await _positionSub?.cancel();
    _positionSub = null;
    await _durationSub?.cancel();
    _durationSub = null;
    await _completedSub?.cancel();
    _completedSub = null;
    await _playingSub?.cancel();
    _playingSub = null;
    _initFuture = null;
    if (mounted) {
      setState(() {});
    }
    if (finishReason != null) {
      widget.onFinished?.call(finishReason);
    }
  }

  Duration _clampToClipRange(Duration duration) {
    final Duration? end = _effectiveClipEnd;
    if (duration < _clipStart) {
      return _clipStart;
    }
    if (end != null && duration > end) {
      return end;
    }
    return duration;
  }

  Duration _normalizeProgressDuration(Duration duration) {
    final Duration clampedDuration = _clampToClipRange(duration);
    final Duration startOffset = clampedDuration - _clipStart;
    if (startOffset.abs() <= _progressSnapTolerance) {
      return _clipStart;
    }

    final Duration? end = _effectiveClipEnd;
    if (end != null) {
      final Duration endOffset = end - clampedDuration;
      if (endOffset.abs() <= _progressSnapTolerance) {
        return end;
      }
    }
    return clampedDuration;
  }

  Duration _getDisplayProgressPosition(Duration absolutePosition) {
    final Duration normalized = _normalizeProgressDuration(absolutePosition);
    final Duration relative = normalized - _clipStart;
    return relative.isNegative ? Duration.zero : relative;
  }

  bool _isPlaybackPendingCompletion() =>
      _playCompleter != null && !(_playCompleter?.isCompleted ?? true);

  bool _isNearClipEnd(Duration position) {
    final Duration? end = _effectiveClipEnd;
    if (end == null) return false;
    return position >= end - _playbackFinishedTolerance;
  }

  Duration _buildPlaybackWatchdogTimeout() {
    final int clipMs = max(_clipDuration.inMilliseconds, 0);
    final int rateAdjustedMs = _effectivePlaybackRate > 0
        ? (clipMs / _effectivePlaybackRate).ceil()
        : clipMs;
    final Duration estimated = Duration(milliseconds: rateAdjustedMs) +
        _playbackWatchdogPadding;
    return estimated > _playbackWatchdogMinTimeout
        ? estimated
        : _playbackWatchdogMinTimeout;
  }

  void _cancelPlaybackWatchdog() {
    _playbackWatchdogTimer?.cancel();
    _playbackWatchdogTimer = null;
  }

  void _startPlaybackWatchdog() {
    _cancelPlaybackWatchdog();
    final Duration timeout = _buildPlaybackWatchdogTimeout();
    _playbackWatchdogTimer = Timer(timeout, () async {
      if (!mounted || _isStopping || !_isPlaybackPendingCompletion()) return;
      await _stopAndReset(
        finishReason: SequenceTipsVideoFinishReason.completed,
      );
    });
  }

  Future<void> _toggleFullscreenPlayback() async {
    if (_player == null) return;
    try {
      if (_isPlaying) {
        await _player?.pause();
      } else {
        await _player?.play();
      }
    } catch (_) {}
  }

  String _formatDuration(Duration duration) {
    final int totalSeconds = duration.inSeconds;
    final String minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final String seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  Future<void> _openFullscreen() async {
    if (widget.isDemo) return;
    final bool? allowExpand = await widget.onBeforeExpand?.call();
    if (allowExpand == false) return;
    if (!mounted) return;

    if (SequenceTipsVideoWidget.expandHandler != null) {
      await _stopAndReset();
      await widget.onExpand?.call();
      if (!mounted) return;
      await SequenceTipsVideoWidget.expandHandler!(context, widget);
      return;
    }

    await _stopAndReset();
    await widget.onExpand?.call();
    if (!mounted) return;

    await _preloadMedia();
    if (_player == null || _videoController == null) return;

    _isPlaying = true;
    _fullscreenPlayingNotifier.value = true;
    widget.onPlayingChanged?.call(true);
    if (mounted) {
      setState(() {});
    }

    try {
      if (widget.autoPlayMuted) {
        await _player?.setVolume(0);
      } else if (_volume != null) {
        await _player?.setVolume(_volume!);
      }
      await _player?.seek(_clipStart);
      await _player?.play();
    } catch (_) {
      await _stopAndReset();
      return;
    }

    bool isDragging = false;
    Duration draggingPosition = Duration.zero;
    if (!context.mounted) return;
    // ignore: use_build_context_synchronously
    final NavigatorState navigator = Navigator.of(context, rootNavigator: true);
    final BuildContext dialogRootContext = navigator.context;

    await showGeneralDialog<void>(
      context: dialogRootContext,
      barrierDismissible: true,
      barrierLabel: '',
      barrierColor: Colors.black.withValues(alpha: 0.92),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return Scaffold(
              backgroundColor: Colors.black,
              body: SafeArea(
                child: Stack(
                  children: [
                    Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 40.wMin,
                          vertical: 32.wMin,
                        ),
                        child: Column(
                          children: [
                            Expanded(
                              child: Center(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(24.wMin),
                                  child: AspectRatio(
                                    aspectRatio: 1,
                                    child: Video(
                                      controller: _videoController!,
                                      fill: Colors.transparent,
                                      fit: BoxFit.cover,
                                      controls: (state) => const SizedBox.shrink(),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(height: 28.wMin),
                            ValueListenableBuilder<Duration>(
                              valueListenable: _positionNotifier,
                              builder: (context, position, child) {
                                final Duration total = _clipDuration;
                                final Duration effectivePosition =
                                    isDragging ? draggingPosition : position;
                                final double maxValue =
                                    total.inMicroseconds <= 0
                                    ? 1
                                    : total.inMicroseconds.toDouble();
                                final double currentValue = effectivePosition
                                    .inMicroseconds
                                    .clamp(0, maxValue.toInt())
                                    .toDouble();

                                return Column(
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          _formatDuration(effectivePosition),
                                          style: TextStyle(
                                            fontSize: 22.wMin,
                                            color: Colors.white70,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        Expanded(
                                          child: Slider(
                                            value: currentValue,
                                            max: maxValue,
                                            activeColor: Colors.white,
                                            inactiveColor: Colors.white24,
                                            onChangeStart: (value) {
                                              setDialogState(() {
                                                isDragging = true;
                                                draggingPosition = Duration(
                                                  microseconds: value.toInt(),
                                                );
                                              });
                                            },
                                            onChanged: (value) {
                                              setDialogState(() {
                                                draggingPosition = Duration(
                                                  microseconds: value.toInt(),
                                                );
                                              });
                                            },
                                            onChangeEnd: (value) async {
                                              final Duration targetRelative =
                                                  Duration(
                                                    microseconds: value.toInt(),
                                                  );
                                              final Duration targetAbsolute =
                                                  _normalizeProgressDuration(
                                                    _clipStart +
                                                        targetRelative,
                                                  );
                                              setDialogState(() {
                                                isDragging = false;
                                                draggingPosition =
                                                    targetRelative;
                                              });
                                              _positionNotifier.value =
                                                  _getDisplayProgressPosition(
                                                    targetAbsolute,
                                                  );
                                              try {
                                                await _player?.seek(
                                                  targetAbsolute,
                                                );
                                              } catch (_) {}
                                            },
                                          ),
                                        ),
                                        Text(
                                          _formatDuration(total),
                                          style: TextStyle(
                                            fontSize: 22.wMin,
                                            color: Colors.white70,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                    SizedBox(height: 20.wMin),
                                    ValueListenableBuilder<bool>(
                                      valueListenable:
                                          _fullscreenPlayingNotifier,
                                      builder: (context, playing, child) {
                                        return TapScaleWidget(
                                          onTap: () {
                                            unawaited(
                                              _toggleFullscreenPlayback(),
                                            );
                                          },
                                          sclae: 1.04,
                                          child: Container(
                                            width: 84.wMin,
                                            height: 84.wMin,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: Colors.white12,
                                              border: Border.all(
                                                color: Colors.white24,
                                              ),
                                            ),
                                            child: Icon(
                                              playing
                                                  ? Icons.pause_rounded
                                                  : Icons.play_arrow_rounded,
                                              color: Colors.white,
                                              size: 48.wMin,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      top: 20.wMin,
                      right: 20.wMin,
                      child: TapScaleWidget(
                        onTap: () {
                          Navigator.of(dialogContext).pop();
                        },
                        sclae: 1.04,
                        child: Container(
                          width: 56.wMin,
                          height: 56.wMin,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white12,
                          ),
                          child: Icon(
                            Icons.close,
                            color: Colors.white,
                            size: 28.wMin,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    await _stopAndReset();
  }

  Widget _buildPoster() {
    return _buildPosterByPath(
      primaryPath: widget.posterPath,
      fallbackPath: widget.posterFallbackPath,
    );
  }

  Widget _buildPosterByPath({
    required String primaryPath,
    String? fallbackPath,
  }) {
    final String posterPath = primaryPath.trim();
    final String normalizedFallbackPath = fallbackPath?.trim() ?? '';
    if (posterPath.isEmpty) {
      if (normalizedFallbackPath.isNotEmpty &&
          normalizedFallbackPath != posterPath) {
        return _buildPosterByPath(
          primaryPath: normalizedFallbackPath,
        );
      }
      return _buildBrokenPoster();
    }

    final Uri? uri = Uri.tryParse(posterPath);
    if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https')) {
      return Image.network(
        posterPath,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => normalizedFallbackPath.isNotEmpty &&
                normalizedFallbackPath != posterPath
            ? _buildPosterByPath(primaryPath: normalizedFallbackPath)
            : _buildBrokenPoster(),
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return const SizedBox.shrink();
        },
      );
    }

    final File? localPosterFile = _resolveLocalFile(posterPath);
    if (localPosterFile != null) {
      return Image.file(
        localPosterFile,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => normalizedFallbackPath.isNotEmpty &&
                normalizedFallbackPath != posterPath
            ? _buildPosterByPath(primaryPath: normalizedFallbackPath)
            : _buildBrokenPoster(),
      );
    }

    return Image.asset(
      posterPath,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => normalizedFallbackPath.isNotEmpty &&
              normalizedFallbackPath != posterPath
          ? _buildPosterByPath(primaryPath: normalizedFallbackPath)
          : _buildBrokenPoster(),
    );
  }

  Widget _buildBrokenPoster() {
    return Container(
      color: widget.backColor,
      alignment: Alignment.center,
      child: Icon(
        Icons.broken_image_outlined,
        color: Colors.white70,
        size: 48.wMin,
      ),
    );
  }

  String _normalizeMediaSourcePath(String path) {
    final String normalizedPath = path.trim();
    if (normalizedPath.isEmpty) return normalizedPath;
    if (_isLocalFilePath(normalizedPath)) {
      return Uri.file(normalizedPath).toString();
    }
    return normalizedPath;
  }

  File? _resolveLocalFile(String path) {
    final String normalizedPath = path.trim();
    if (normalizedPath.isEmpty) return null;
    if (_isWindowsDrivePath(normalizedPath) || normalizedPath.startsWith('/')) {
      return File(normalizedPath);
    }
    if (normalizedPath.startsWith(r'\\')) {
      return File(normalizedPath);
    }
    final Uri? uri = Uri.tryParse(normalizedPath);
    if (uri?.scheme == 'file') {
      return File.fromUri(uri!);
    }
    return null;
  }

  bool _isLocalFilePath(String path) {
    final String normalizedPath = path.trim();
    if (normalizedPath.isEmpty) return false;
    if (normalizedPath.startsWith('/')) return true;
    if (_isWindowsDrivePath(normalizedPath)) return true;
    if (normalizedPath.startsWith(r'\\')) return true;
    final Uri? uri = Uri.tryParse(normalizedPath);
    return uri?.scheme == 'file';
  }

  bool _isWindowsDrivePath(String path) {
    return RegExp(r'^[a-zA-Z]:[\\/]').hasMatch(path);
  }

  Widget _buildCenterPlayButton() {
    return TapScaleWidget(
      onTap: widget.enableInternalTapToPlay
          ? () {
              unawaited(_playOnce(muted: widget.autoPlayMuted));
            }
          : null,
      sclae: 1.03,
      child: ClipOval(
        child: Container(
          width: 80.wMin,
          height: 80.wMin,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.black.withValues(alpha: 0.16),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.35),
            ),
          ),
          child: Icon(
            Icons.play_arrow_rounded,
            color: Colors.white,
            size: 50.wMin,
          ),
        ),
      ),
    );
  }

  bool get _showCenterPlayButton {
    if (!widget.showCenterPlayButton) return false;
    if (!_hasVideo || _isPlayingEffective) return false;
    if (widget.hideCenterPlayButtonUntilFirstPlay && !_hasPlayedOnce) {
      return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final double size = min(widget.width, widget.height);
    final bool showVideoUi = _hasVideo && !widget.isDemo;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (widget.showLight)
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(_effectiveBorderRadius),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF4FC3F7).withValues(
                    alpha: widget.lightEffect ? 0.35 : 0.2,
                  ),
                  blurRadius: widget.lightEffect ? 28.wMin : 18.wMin,
                  spreadRadius: 4.wMin,
                ),
              ],
            ),
          ),
        ClipRRect(
          borderRadius: BorderRadius.circular(_effectiveBorderRadius),
          child: Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: widget.backColor,
              borderRadius: BorderRadius.circular(_effectiveBorderRadius),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                _buildPoster(),
                if (showVideoUi &&
                    _videoController != null &&
                    _isPreloaded &&
                    _isFirstFrameReady &&
                    _isPlayingEffective)
                  IgnorePointer(
                    ignoring: true,
                    child: Video(
                      controller: _videoController!,
                      controls: (state) => const SizedBox.shrink(),
                      fit: BoxFit.cover,
                    ),
                  ),
              ],
            ),
          ),
        ),
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(_effectiveBorderRadius),
            border: widget.border ??
                Border.all(
                  width: 1.5.wMin,
                  color: Colors.white.withValues(
                    alpha: widget.borderLight ? 0.22 : 0,
                  ),
                ),
          ),
        ),
        if (showVideoUi && !_isPlayingEffective && widget.enableInternalTapToPlay)
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                unawaited(_playOnce(muted: widget.autoPlayMuted));
              },
              child: const SizedBox.expand(),
            ),
          ),
        if (showVideoUi && widget.showExpandButton)
          Positioned(
            top: 0,
            right: 0,
            child: TapScaleWidget(
              onTap: () {
                unawaited(_openFullscreen());
              },
              sclae: 1.08,
              child: Container(
                width: 64.wMin,
                height: 64.wMin,
                alignment: Alignment.center,
                color: Colors.transparent,
                child: Container(
                  width: 44.wMin,
                  height: 44.wMin,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.black.withValues(alpha: 0.22),
                  ),
                  child: Icon(
                    Icons.open_in_full,
                    color: Colors.white,
                    size: 22.wMin,
                  ),
                ),
              ),
            ),
          ),
        if (showVideoUi && _showCenterPlayButton)
          Positioned.fill(
            child: Center(
              child: _buildCenterPlayButton(),
            ),
          ),
      ],
    );
  }

  @override
  void dispose() {
    if (widget.controller?._state == this) {
      widget.controller?._state = null;
    }
    _positionSub?.cancel();
    _durationSub?.cancel();
    _completedSub?.cancel();
    _playingSub?.cancel();
    _cancelPlaybackWatchdog();
    if (!(_playCompleter?.isCompleted ?? true)) {
      _playCompleter?.complete();
    }
    _positionNotifier.dispose();
    _fullscreenPlayingNotifier.dispose();
    _player?.dispose();
    _player = null;
    _videoController = null;
    super.dispose();
  }
}
