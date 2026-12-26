import 'dart:async';
import 'dart:math';

import 'package:bot_toast/bot_toast.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:quiz_play/component/cached_image/cached_image.dart';
import 'package:quiz_play/component/tap_scale_widget.dart';
import 'package:quiz_play/component/test_box_widget.dart';
import 'package:quiz_play/utils/config.dart';
import 'package:ui_essentials/ui_essentials.dart';
import 'package:video_player/video_player.dart';

import '../models/quiz_model.dart';
import '../utils/karaoke_subtitles_utils.dart';
import '../utils/language_text_utils.dart';
import 'glow_container.dart';

typedef TipsVideoExpandHandler = FutureOr<void> Function(BuildContext context, TipsVideoWidget widget);

class _AutoRetryOnErrorWidget extends StatefulWidget {
  final VoidCallback onRetry;
  final Widget child;

  const _AutoRetryOnErrorWidget({
    required this.onRetry,
    required this.child,
  });

  @override
  State<_AutoRetryOnErrorWidget> createState() => _AutoRetryOnErrorWidgetState();
}

class _AutoRetryOnErrorWidgetState extends State<_AutoRetryOnErrorWidget> {
  bool _scheduled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scheduleRetry();
  }

  @override
  void didUpdateWidget(covariant _AutoRetryOnErrorWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    _scheduleRetry();
  }

  void _scheduleRetry() {
    if (_scheduled) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.onRetry();
    });
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}

class TipsVideoWidgetController {
  _TipsVideoWidgetState? _state;
  Completer<void>? _attachCompleter;

  bool get isPlaying => _state?._isPlaying ?? false;
  bool get isPlayingEffective => _state?._isPlayingEffective ?? false;
  VideoController? get videoRenderController => _state?._videoController;
  bool get isReadyForExternalRender => (_state?._isPreloaded ?? false) && (_state?._isFirstFrameReady ?? false) && _state?._videoController != null;

  Future<void> _waitUntilAttached() async {
    if (_state != null) return;
    _attachCompleter ??= Completer<void>();
    await _attachCompleter?.future;
  }

  Future<void> preload() async {
    await _waitUntilAttached();
    await _state?._preloadMedia();
  }

  Future<void> playOnce({bool? muted}) async {
    await _waitUntilAttached();
    await _state?._playOnce(muted: muted);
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
    await _state?._stopAndReset();
  }

  Future<void> release() async {
    if (_state == null) return;
    await _state?._releasePlayer();
  }

  Future<void> setPlaybackRate(double playbackRate) async {
    await _waitUntilAttached();
    await _state?._setPlaybackRate(playbackRate);
  }
}

class TipsVideoWidget extends StatefulWidget {
  static TipsVideoExpandHandler? expandHandler;

  final Color backColor;
  final BoxBorder? border;
  final String posterPath;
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
  final List<QuizModelGloss?>? glossList;
  final FutureOr<void> Function()? onWillPlay;
  final FutureOr<bool> Function()? onBeforeExpand;
  final FutureOr<void> Function()? onExpand;
  final ValueChanged<bool>? onPlayingChanged;
  final ValueChanged<Duration>? onPositionChanged;
  final TipsVideoWidgetController? controller;
  final bool isDemo;
  final bool enableInternalTapToPlay;
  final bool hideCenterPlayButtonUntilFirstPlay;
  final bool showCenterPlayButton;
  final double? playbackRate;
  /// 中心播放按钮测试 id。
  final String? centerPlayTestId;

  /// 中心播放按钮测试语义文案。
  final String? centerPlayTestLabel;

  /// 展开按钮测试 id。
  final String? expandTestId;

  /// 展开按钮测试语义文案。
  final String? expandTestLabel;

  /// 释义按钮测试 id。
  final String? glossTestId;

  /// 释义按钮测试语义文案。
  final String? glossTestLabel;

  /// 释义关闭按钮测试 id。
  final String? glossCloseTestId;

  /// 释义关闭按钮测试语义文案。
  final String? glossCloseTestLabel;

  /// 外层点击播放区域测试 id。
  final String? overlayPlayTestId;

  /// 外层点击播放区域测试语义文案。
  final String? overlayPlayTestLabel;

  const TipsVideoWidget({
    super.key,
    required this.posterPath,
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
    this.onPlayingChanged,
    this.onPositionChanged,
    this.controller,
    this.isDemo = false,
    this.enableInternalTapToPlay = true,
    this.hideCenterPlayButtonUntilFirstPlay = false,
    this.showCenterPlayButton = true,
    this.playbackRate,
    this.centerPlayTestId,
    this.centerPlayTestLabel,
    this.expandTestId,
    this.expandTestLabel,
    this.glossTestId,
    this.glossTestLabel,
    this.glossCloseTestId,
    this.glossCloseTestLabel,
    this.overlayPlayTestId,
    this.overlayPlayTestLabel,
  });

  @override
  State<TipsVideoWidget> createState() => _TipsVideoWidgetState();
}

class _TipsVideoWidgetState extends State<TipsVideoWidget> {
  static bool _mediaKitInitialized = false;
  static const Duration _progressSnapTolerance = Duration(milliseconds: 50);
  static const int _maxVideoLoadRetries = 3;
  static const Duration _videoOpenTimeout = Duration(seconds: 5);
  static const Duration _firstFrameTimeout = Duration(seconds: 5);
  static const int _maxPosterLoadRetries = 3;

  final List<Color> colors = [
    const Color(0xffFF702C),
    const Color(0xffFF702C),
    const Color(0xff009FFF),
    const Color(0xff009FFF),
    const Color(0xffFF3A2F),
    const Color(0xffFF3A2F),
    const Color(0xFFDE3BFF),
  ];

  Function? cancelFunc;
  Player? _player;
  VideoController? _videoController;
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<bool>? _completedSub;
  StreamSubscription<bool>? _playingSub;
  Completer<void>? _playCompleter;
  Future<void>? _initFuture;
  Future<void>? _preloadFuture;
  final ValueNotifier<Duration> _subtitlePositionNotifier = ValueNotifier(Duration.zero);
  final ValueNotifier<bool> _fullscreenPlayingNotifier = ValueNotifier(false);
  bool _isDisposing = false;
  bool _isStopping = false;
  bool _isPlaying = false;
  bool _isPreloaded = false;
  bool _isFirstFrameReady = false;
  bool _hasPlayedOnce = false;
  int _posterRetryCount = 0;
  List<SubtitlesSentenceModel> _assSentences = const <SubtitlesSentenceModel>[];
  List<AssSubtitle> _translateAssList = const <AssSubtitle>[];
  bool _didTryInitPlayer = false;

  bool get _isPlayingEffective => _isPlaying || (_player?.state.playing ?? false);

  bool get _isDemoMode {
    if (widget.isDemo) return true;
    if (!mounted) return false;
    final inheritedWidget = context.getElementForInheritedWidgetOfExactType<QuizPlayConfig>()?.widget as QuizPlayConfig?;
    return inheritedWidget?.isDemo ?? false;
  }

  bool get _hasVideo => widget.videoPath.trim().isNotEmpty;

  double get _effectivePlaybackRate {
    final double? playbackRate = widget.playbackRate;
    if (playbackRate != null && playbackRate > 0) {
      return playbackRate;
    }
    return QuizPlayConfig.of(context).playSpeed;
  }

  Duration get _clipDuration {
    final end = _clipEnd;
    if (end == null) return Duration.zero;
    final duration = end - _clipStart;
    if (duration.isNegative) {
      return Duration.zero;
    }
    return duration;
  }

  Duration get _clipStart {
    final value = widget.startSeconds ?? 0;
    return Duration(milliseconds: (value * 1000).round());
  }

  Duration? get _clipEnd {
    final value = widget.endSeconds;
    if (value == null || value <= 0) return null;
    return Duration(milliseconds: (value * 1000).round());
  }

  Duration _getSubtitlePosition(Duration position) {
    final relative = position - _clipStart;
    if (relative.isNegative) {
      return Duration.zero;
    }
    return relative;
  }

  List<String> get _displayLines {
    return widget.lines?.where((e) => (e ?? '').trim().isNotEmpty).map((e) => e!.trim()).toList() ?? const <String>[];
  }

  void _syncAssSentences() {
    final assText = widget.ass?.trim() ?? '';
    if (assText.isEmpty) {
      _assSentences = const <SubtitlesSentenceModel>[];
    } else {
      _assSentences =
          KaraokeSubtitlesUtils.parseKaraokeSubtitlesDialogueToSentence(assText, translateAssText: widget.translateAss).where((sentence) => sentence.words.isNotEmpty).toList();
    }

    final translateAssText = widget.translateAss?.trim() ?? '';
    if (translateAssText.isEmpty) {
      _translateAssList = const <AssSubtitle>[];
    } else {
      _translateAssList = KaraokeSubtitlesUtils.parseAssTranslateDialogue(translateAssText);
    }
  }

  AssSubtitle? _findCurrentTranslateSubtitle(Duration position) {
    if (_translateAssList.isEmpty) {
      return null;
    }

    int positionMs = position.inMilliseconds;
    AssSubtitle? nextSubtitle;
    for (final subtitle in _translateAssList) {
      if (positionMs >= subtitle.startTime && positionMs <= subtitle.endTime) {
        return subtitle;
      }
      if (positionMs < subtitle.endTime) {
        nextSubtitle = subtitle;
        break;
      }
    }

    return nextSubtitle ?? _translateAssList.last;
  }

  String _normalizeSubtitleText(String text) {
    return text.replaceAll(RegExp(r'\{[^}]*\}'), '').replaceAll(r'\N', '\n').trim();
  }

  String _buildRetryUrl(String url, int retryCount) {
    if (retryCount <= 0) return url;
    final separator = url.contains('?') ? '&' : '?';
    return '$url${separator}__retry=$retryCount';
  }

  void _retryPosterLoad() {
    if (!mounted) return;
    if (_posterRetryCount >= _maxPosterLoadRetries) return;
    setState(() {
      _posterRetryCount++;
    });
  }

  void _resetAssHighlight() {
    for (final sentence in _assSentences) {
      for (final word in sentence.words) {
        word.isRead = false;
      }
    }
  }

  SubtitlesSentenceModel? _resolveActiveAssSentence(Duration position) {
    if (_assSentences.isEmpty) return null;
    final mill = position.inMilliseconds;
    for (final sentence in _assSentences) {
      final int start = sentence.sentenceStartTime ?? sentence.words.first.startTime;
      final int end = sentence.sentenceEndTime ?? sentence.words.last.endTime;
      if (mill >= start && mill <= end) {
        return sentence;
      }
    }
    final firstSentence = _assSentences.first;
    final firstStart = firstSentence.sentenceStartTime ?? firstSentence.words.first.startTime;
    if (mill <= firstStart) {
      return firstSentence;
    }
    for (int i = _assSentences.length - 1; i >= 0; i--) {
      final sentence = _assSentences[i];
      final int start = sentence.sentenceStartTime ?? sentence.words.first.startTime;
      if (mill >= start) {
        return sentence;
      }
    }
    return firstSentence;
  }

  Future<void> _toggleFullscreenPlayback() async {
    if (_player == null) return;
    try {
      if (_isPlaying) {
        await _player?.pause();
      } else {
        await _applyPlaybackRate();
        await _player?.play();
      }
    } catch (_) {}
  }

  Duration _clampToClipRange(Duration duration) {
    final end = _clipEnd;
    if (duration < _clipStart) {
      return _clipStart;
    }
    if (end != null && duration > end) {
      return end;
    }
    return duration;
  }

  Duration _normalizeProgressDuration(Duration duration) {
    final clampedDuration = _clampToClipRange(duration);
    final startOffset = clampedDuration - _clipStart;
    if (startOffset.abs() <= _progressSnapTolerance) {
      return _clipStart;
    }

    final end = _clipEnd;
    if (end != null) {
      final endOffset = end - clampedDuration;
      if (endOffset.abs() <= _progressSnapTolerance) {
        return end;
      }
    }

    return clampedDuration;
  }


  String _formatDuration(Duration duration) {
    final totalSeconds = duration.inSeconds;
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  Widget _buildFullscreenSubtitle() {
    if (_assSentences.isNotEmpty) {
      return ValueListenableBuilder<Duration>(
        valueListenable: _subtitlePositionNotifier,
        builder: (context, position, child) {
          final int positionMs = position.inMilliseconds;
          final sentence = _resolveActiveAssSentence(position);
          final translateSubtitle = _findCurrentTranslateSubtitle(position);
          final String translateText = _normalizeSubtitleText(translateSubtitle?.text ?? '');

          if (sentence == null) {
            return SizedBox(height: 44.wMin);
          }

          final style = TextStyle(
            fontSize: 28.wMin,
            fontWeight: FontWeight.w600,
            color: QuizPlayConfig.of(context).quizPlayStyle.cTextTertiary,
            height: 1.4,
          );

          return Container(
            padding: EdgeInsets.symmetric(horizontal: 40.wMin),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text.rich(
                  TextSpan(
                    children: sentence.words.map((word) {
                      bool isHighlighted = positionMs >= word.startTime;
                      return TextSpan(
                        text: '${word.leftSpace}${word.text}',
                        style: style.copyWith(
                          color: style.color?.withValues(
                            alpha: isHighlighted ? 1 : 0.6,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  textAlign: TextAlign.center,
                ),
                if (translateText.isNotEmpty) ...[
                  SizedBox(height: 8.wMin),
                  Text(
                    translateText,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 24.wMin,
                      fontWeight: FontWeight.w400,
                      color: QuizPlayConfig.of(context).quizPlayStyle.cTextTertiary.withValues(alpha: 0.7),
                      height: 1.4,
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      );
    }
    final displayLines = _displayLines;
    if (displayLines.isEmpty) {
      return SizedBox(height: 44.wMin);
    }
    return SizedBox(
      height: 44.wMin,
      child: Center(
        child: Text(
          displayLines.join('\n'),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 28.wMin,
            fontWeight: FontWeight.w500,
            color: const Color(0xFF9A9A9A),
            height: 1.2,
          ),
        ),
      ),
    );
  }

  Widget _buildFullscreenProgress(Duration currentPosition, ValueChanged<double> onChanged, ValueChanged<double> onChangeStart, ValueChanged<double> onChangeEnd) {
    final normalizedPosition = _normalizeProgressDuration(currentPosition);
    Duration currentProgress = normalizedPosition - _clipStart;
    if (currentProgress.isNegative) {
      currentProgress = Duration.zero;
    }
    Duration totalProgress = _clipDuration;
    if (totalProgress.isNegative) {
      totalProgress = Duration.zero;
    }

    final duration = totalProgress.inMicroseconds.toDouble();
    final position = currentProgress.inMicroseconds.toDouble();
    final isOutOfRange = position > duration || position < 0;
    final sliderValue = isOutOfRange ? 0.0 : position.clamp(0.0, duration <= 0 ? 0.0 : duration).toDouble();
    final sliderMax = duration <= 0 ? 1.0 : duration;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 24.wMin),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 88.wMin,
            child: Text(
              _formatDuration(currentProgress),
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 24.wMin,
                fontWeight: FontWeight.w400,
                color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
              ),
            ),
          ),
          SizedBox(width: 16.wMin),
          Expanded(
            child: SliderTheme(
              data: SliderThemeData(
                trackHeight: 4.wMin,
                thumbShape: RoundSliderThumbShape(enabledThumbRadius: 8.wMin),
                overlayShape: RoundSliderOverlayShape(overlayRadius: 12.wMin),
              ),
              child: Slider(
                value: sliderValue,
                max: sliderMax,
                activeColor: const Color(0xFF38BDF8),
                inactiveColor: const Color(0xA6000000),
                onChangeStart: onChangeStart,
                onChanged: onChanged,
                onChangeEnd: onChangeEnd,
              ),
            ),
          ),
          SizedBox(width: 16.wMin),
          SizedBox(
            width: 88.wMin,
            child: Text(
              _formatDuration(totalProgress),
              textAlign: TextAlign.left,
              style: TextStyle(
                fontSize: 24.wMin,
                fontWeight: FontWeight.w400,
                color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFullscreenPlayPauseButton() {
    return ValueListenableBuilder<bool>(
      valueListenable: _fullscreenPlayingNotifier,
      builder: (context, playing, child) {
        return TapScaleWidget(
          onTap: () {
            _toggleFullscreenPlayback();
          },
          scale: 1.04,
          child: Container(
            width: 80.wMin,
            height: 80.wMin,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: QuizPlayConfig.of(context).quizPlayStyle.cBgDisabled.withValues(alpha: 0.1),
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 120),
              transitionBuilder: (child, animation) {
                return ScaleTransition(
                  scale: animation,
                  child: child,
                );
              },
              child: Icon(
                playing ? Icons.pause : Icons.play_arrow_rounded,
                key: ValueKey(playing),
                color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                size: 48.wMin,
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  void initState() {
    super.initState();
    _syncAssSentences();
    widget.controller?._state = this;
    if (!(widget.controller?._attachCompleter?.isCompleted ?? true)) {
      widget.controller?._attachCompleter?.complete();
    }
    if (widget.autoPlayOnce && _hasVideo) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        if (_isDemoMode) return;
        await _playOnce(muted: widget.autoPlayMuted);
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncPlayerInitState();
    unawaited(_applyPlaybackRate());
  }

  @override
  void didUpdateWidget(covariant TipsVideoWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      if (oldWidget.controller?._state == this) {
        oldWidget.controller?._state = null;
      }
      widget.controller?._state = this;
      if (!(widget.controller?._attachCompleter?.isCompleted ?? true)) {
        widget.controller?._attachCompleter?.complete();
      }
    }
    if (oldWidget.ass != widget.ass || oldWidget.translateAss != widget.translateAss) {
      _syncAssSentences();
    }
    if (oldWidget.playbackRate != widget.playbackRate) {
      unawaited(_applyPlaybackRate());
    }
    if (oldWidget.posterPath != widget.posterPath) {
      _posterRetryCount = 0;
    }
    final bool didVideoSourceChange = oldWidget.videoPath != widget.videoPath || oldWidget.startSeconds != widget.startSeconds || oldWidget.endSeconds != widget.endSeconds;
    if (didVideoSourceChange) {
      _hasPlayedOnce = false;
      _isPlaying = false;
      _isPreloaded = false;
      _isFirstFrameReady = false;
      _subtitlePositionNotifier.value = Duration.zero;
      _fullscreenPlayingNotifier.value = false;
      _resetAssHighlight();
      _didTryInitPlayer = false;
      if (_player != null || _videoController != null) {
        unawaited(_releasePlayer());
      }
    }
    _syncPlayerInitState();
  }

  void _syncPlayerInitState() {
    if (_isDemoMode || !_hasVideo) {
      _didTryInitPlayer = false;
      if (_player != null || _videoController != null) {
        unawaited(_releasePlayer());
      }
      return;
    }
    if (_didTryInitPlayer) return;
    _didTryInitPlayer = true;
    _initFuture = _initPlayer();
  }

  Future<void> _setPlaybackRate(double playbackRate) async {
    if (!_hasVideo || _player == null || playbackRate <= 0) return;
    try {
      await _player?.setRate(playbackRate);
    } catch (_) {}
  }

  Future<void> _applyPlaybackRate() async {
    await _setPlaybackRate(_effectivePlaybackRate);
  }

  Future<void> _initPlayer() async {
    if (_isDemoMode) return;
    if (!_hasVideo) return;
    if (_player != null && _videoController != null) return;
    if (!_mediaKitInitialized) {
      MediaKit.ensureInitialized();
      _mediaKitInitialized = true;
    }
    _player = Player();
    _videoController = VideoController(_player!);
    _positionSub = _player?.stream.position.listen((position) async {
      if (_isDisposing || !mounted) return;
      _subtitlePositionNotifier.value = _getSubtitlePosition(position);
      widget.onPositionChanged?.call(position);
      final end = _clipEnd;
      if (end == null) return;
      if (_isPlaying && position >= end) {
        await _stopAndReset();
      }
    });
    _completedSub = _player?.stream.completed.listen((completed) async {
      if (_isDisposing || !mounted) return;
      if (_isPlaying && completed) {
        await _stopAndReset();
      }
    });
    _playingSub = _player?.stream.playing.listen((playing) async {
      if (_isDisposing || !mounted) return;
      if (_isPlaying == playing) return;
      _isPlaying = playing;
      _fullscreenPlayingNotifier.value = playing;
      if (playing) {
        widget.onPlayingChanged?.call(true);
      } else {
        if (_playCompleter != null && !(_playCompleter?.isCompleted ?? true)) {
          _playCompleter?.complete();
        }
        _playCompleter = null;
        widget.onPlayingChanged?.call(false);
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
    _initFuture = _initPlayer();
    await _initFuture;
  }

  Future<void> _preloadMedia() async {
    if (!_hasVideo) return;
    if (_isDemoMode) return;
    await _ensurePlayerInitialized();
    if (_player == null) return;
    if (_isPreloaded) return;
    if (_preloadFuture != null) {
      await _preloadFuture;
      return;
    }
    final future = _doPreloadMedia();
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
        _subtitlePositionNotifier.value = Duration.zero;
        _fullscreenPlayingNotifier.value = false;
        _resetAssHighlight();
        _isPreloaded = true;
        _isFirstFrameReady = true;
        if (mounted) {
          setState(() {});
        }
        return;
      } catch (error) {
        lastError = error;
        _isPreloaded = false;
        _isFirstFrameReady = false;
        try {
          await _player?.stop();
        } catch (_) {}
        if (attempt < _maxVideoLoadRetries - 1) {
          await Future.delayed(Duration(milliseconds: 300 * (attempt + 1)));
        }
      }
    }
    if (lastError != null) {
      throw lastError;
    }
  }

  Future<void> _performPreloadAttempt() async {
    _isFirstFrameReady = false;
    await _player?.open(Media(widget.videoPath.trim()), play: false).timeout(_videoOpenTimeout);
    await _player?.pause();
    await _player?.seek(_clipStart);
    await _player?.setVolume(widget.autoPlayMuted ? 0 : 100);
    await _applyPlaybackRate();
    await _videoController?.waitUntilFirstFrameRendered.timeout(_firstFrameTimeout);
  }

  Future<bool> _playOnce({bool? muted}) async {
    if (!_hasVideo) return false;
    if (_isDemoMode) return false;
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
    if (mounted) {
      setState(() {});
    }
    _playCompleter = Completer<void>();
    try {
      await _player?.setVolume(effectiveMuted ? 0 : 100);
      await _player?.seek(_clipStart);
      await _applyPlaybackRate();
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

  Future<void> _stopAndReset({bool silent = false}) async {
    if (_player == null || _isStopping || _isDisposing) return;
    _isStopping = true;
    try {
      await _player?.pause();
      await _player?.seek(_clipStart);
      await _player?.setVolume(100);
    } catch (_) {}

    // 异步停止过程中组件可能已经开始销毁，此时不能再写入已释放状态。
    final bool canUpdateUiState = !_isDisposing && mounted;
    if (canUpdateUiState) {
      _subtitlePositionNotifier.value = Duration.zero;
      _fullscreenPlayingNotifier.value = false;
      _resetAssHighlight();
    }

    _isPlaying = false;
    if (!silent && !_isDisposing) {
      widget.onPlayingChanged?.call(false);
    }
    if (canUpdateUiState) {
      setState(() {});
    }
    if (_playCompleter != null && !(_playCompleter?.isCompleted ?? true)) {
      _playCompleter?.complete();
    }
    _playCompleter = null;
    _isStopping = false;
  }

  Future<void> _releasePlayer() async {
    if (_player == null) {
      _preloadFuture = null;
      _isPlaying = false;
      _isPreloaded = false;
      _isFirstFrameReady = false;
      _subtitlePositionNotifier.value = Duration.zero;
      _fullscreenPlayingNotifier.value = false;
      _resetAssHighlight();
      _videoController = null;
      await _positionSub?.cancel();
      _positionSub = null;
      await _completedSub?.cancel();
      _completedSub = null;
      await _playingSub?.cancel();
      _playingSub = null;
      _initFuture = null;
      if (mounted) {
        setState(() {});
      }
      return;
    }
    if (!(_playCompleter?.isCompleted ?? true)) {
      _playCompleter?.complete();
    }
    _playCompleter = null;
    _preloadFuture = null;
    _isPlaying = false;
    _isPreloaded = false;
    _isFirstFrameReady = false;
    _subtitlePositionNotifier.value = Duration.zero;
    _fullscreenPlayingNotifier.value = false;
    _resetAssHighlight();
    try {
      await _player?.stop();
    } catch (_) {}
    try {
      await _player?.dispose();
    } catch (_) {}
    _player = null;
    _videoController = null;
    await _positionSub?.cancel();
    _positionSub = null;
    await _completedSub?.cancel();
    _completedSub = null;
    await _playingSub?.cancel();
    _playingSub = null;
    _initFuture = null;
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _openFullscreen() async {
    if (_isDemoMode) return;
    final allowExpand = await widget.onBeforeExpand?.call();
    if (allowExpand == false) return;
    if (!mounted) return;

    /// 放大全屏播放前复用常规播放前置链路，便于题型统一处理停音频、停其他视频等互斥逻辑。
    /// 这里吞掉异常，避免前置处理异常直接打断放大全屏流程。
    try {
      await widget.onWillPlay?.call();
    } catch (_) {}

    if (TipsVideoWidget.expandHandler != null) {
      await _stopAndReset();
      await widget.onExpand?.call();
      if (!mounted) return;
      await TipsVideoWidget.expandHandler!(context, widget);
      return;
    }

    final navigator = Navigator.of(context, rootNavigator: true);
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
      await _player?.setVolume(widget.autoPlayMuted ? 0 : 100);
      await _player?.seek(_clipStart);
      await _applyPlaybackRate();
      await _player?.play();
    } catch (_) {
      await _stopAndReset();
      return;
    }

    if (!context.mounted) return;
    final dialogContext = navigator.context;
    bool isDragging = false;
    Duration draggingPosition = _clipStart;

    await showGeneralDialog<void>(
      context: dialogContext,
      barrierDismissible: true,
      barrierLabel: '',
      barrierColor: QuizPlayConfig.of(context).quizPlayStyle.cBgDisabled.withValues(alpha: 0.95),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return Scaffold(
              backgroundColor: QuizPlayConfig.of(context).quizPlayStyle.cBgPrimary,
              body: SizedBox(
                width: double.infinity,
                child: Stack(
                  children: [
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 30.wMin),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Center(
                              // 必须加 Center，否则 Expanded 会强行拉伸子组件
                              child: AspectRatio(
                                aspectRatio: 1 / 1, // 或者使用 _videoController.value.aspectRatio
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(24.wMin),
                                  child: Video(
                                    fill: Colors.transparent, // 尝试将背景设为透明
                                    controller: _videoController!,
                                    fit: BoxFit.cover, // 使用 cover 确保内容填满圆角区域
                                    controls: (state) => const SizedBox.shrink(),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          SizedBox(height: 24.wMin),
                          _buildFullscreenSubtitle(),
                          SizedBox(height: 24.wMin),
                          ValueListenableBuilder<Duration>(
                            valueListenable: _subtitlePositionNotifier,
                            builder: (context, position, child) {
                              final effectivePosition = isDragging
                                  ? draggingPosition
                                  : _normalizeProgressDuration(
                                      _clampToClipRange(position + _clipStart),
                                    );
                              return _buildFullscreenProgress(
                                effectivePosition,
                                (value) {
                                  setDialogState(() {
                                    draggingPosition = _normalizeProgressDuration(
                                      _clampToClipRange(
                                        _clipStart + Duration(microseconds: value.toInt()),
                                      ),
                                    );
                                  });
                                },
                                (value) {
                                  setDialogState(() {
                                    isDragging = true;
                                    draggingPosition = _normalizeProgressDuration(
                                      _clampToClipRange(
                                        _clipStart + Duration(microseconds: value.toInt()),
                                      ),
                                    );
                                  });
                                },
                                (value) async {
                                  final target = _normalizeProgressDuration(
                                    _clampToClipRange(
                                      _clipStart + Duration(microseconds: value.toInt()),
                                    ),
                                  );
                                  setDialogState(() {
                                    draggingPosition = target;
                                    isDragging = false;
                                  });
                                  _subtitlePositionNotifier.value = _getSubtitlePosition(target);
                                  try {
                                    await _player?.seek(target);
                                  } catch (_) {}
                                },
                              );
                            },
                          ),
                          SizedBox(height: 32.wMin),
                          _buildFullscreenPlayPauseButton(),
                        ],
                      ),
                    ),
                    Positioned(
                      top: 30.wMin,
                      right: 30.wMin,
                      child: TapScaleWidget(
                        onTap: () {
                          Navigator.of(dialogContext).pop();
                        },
                        scale: 1.04,
                        child: Container(
                          width: 72.wMin,
                          height: 72.wMin,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary.withValues(alpha: 0.14),
                          ),
                          child: Icon(
                            Icons.close,
                            color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                            size: 36.wMin,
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

  @override
  void dispose() {
    _isDisposing = true;
    cancelFunc?.call();
    if (widget.controller?._state == this) {
      widget.controller?._state = null;
    }
    final Player? player = _player;
    final StreamSubscription<Duration>? positionSub = _positionSub;
    final StreamSubscription<bool>? completedSub = _completedSub;
    final StreamSubscription<bool>? playingSub = _playingSub;
    cancelFunc = null;
    if (!(_playCompleter?.isCompleted ?? true)) {
      _playCompleter?.complete();
    }
    _player = null;
    _videoController = null;
    _positionSub = null;
    _completedSub = null;
    _playingSub = null;
    _initFuture = null;
    _preloadFuture = null;
    _subtitlePositionNotifier.dispose();
    _fullscreenPlayingNotifier.dispose();
    unawaited(() async {
      try {
        await player?.stop();
      } catch (_) {}
      try {
        await player?.dispose();
      } catch (_) {}
      try {
        await positionSub?.cancel();
      } catch (_) {}
      try {
        await completedSub?.cancel();
      } catch (_) {}
      try {
        await playingSub?.cancel();
      } catch (_) {}
    }());
    super.dispose();
  }

  void showGlossList(BuildContext ctx) {
    if (widget.glossList == null || widget.glossList!.isEmpty) return;

    final style = QuizPlayConfig.of(ctx).quizPlayStyle;
    List<QuizModelGloss> glossText = LanguageTextUtils.getLearningLangText(ctx, widget.glossList);

    cancelFunc = BotToast.showAttachedWidget(
      targetContext: ctx,
      backgroundColor: Colors.transparent,
      onlyOne: true,
      preferDirection: PreferDirection.bottomCenter,
      verticalOffset: 4.wMin,
      attachedBuilder: (cancelFunc) {
        return Stack(
          children: [
            Container(
              padding: EdgeInsets.only(
                top: 24.wMin,
                bottom: 24.wMin,
                left: 24.wMin,
                right: 48.wMin + 24.wMin,
              ),
              constraints: BoxConstraints(
                minWidth: 500.wMin,
                maxWidth: 500.wMin,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16.wMin),
                color: style.cBgTertiary.withValues(alpha: 0.8),
              ),
              child: Column(
                spacing: 16.wMin,
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: List.generate(glossText.length, (index) {
                  return Text(
                    glossText[index].text ?? '',
                    style: TextStyle(
                      fontSize: index == 0 ? 28.wMin : 24.wMin,
                      color: style.cTextPrimary,
                      fontWeight: index == 0 ? FontWeight.w500 : FontWeight.w400,
                    ),
                  );
                }),
              ),
            ),
            Positioned(
              right: 4.wMin,
              top: 4.wMin,
              child: TapScaleWidget(
                scale: 1.03,
                testId: widget.glossCloseTestId,
                testLabel: widget.glossCloseTestLabel,
                onTap: () {
                  cancelFunc();
                },
                child: Container(
                  width: 48.wMin,
                  height: 48.wMin,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: style.cSurfaceTertiary,
                  ),
                  child: Icon(
                    Icons.close,
                    color: style.cTextPrimary,
                    size: 24.wMin,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _brokenImageWidget() {
    final size = min(widget.width, widget.height);
    return SizedBox(
      width: size,
      height: size,
      child: Icon(
        Icons.broken_image_outlined,
        color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
        size: 50.wMin,
      ),
    );
  }

  Widget _buildPosterErrorWidget() {
    if (_posterRetryCount < _maxPosterLoadRetries) {
      return _AutoRetryOnErrorWidget(
        onRetry: _retryPosterLoad,
        child: const SizedBox.shrink(),
      );
    }
    return _brokenImageWidget();
  }

  Widget _buildPoster() {
    final size = min(widget.width, widget.height);
    final posterPath = widget.posterPath.trim();
    if (posterPath.isEmpty) {
      return _brokenImageWidget();
    }
    return CachedImage(
      url: _buildRetryUrl(posterPath, _posterRetryCount),
      errorWidget: _buildPosterErrorWidget(),
      placeholder: Container(),
      width: size,
      height: size,
      fit: BoxFit.cover,
      fadeInDuration: Duration.zero,
    );
  }

  Widget _buildCenterPlayButton() {
    return TapScaleWidget(
      onTap: widget.enableInternalTapToPlay
          ? () {
              _playOnce(muted: widget.autoPlayMuted);
            }
          : null,
      testId: widget.centerPlayTestId,
      testLabel: widget.centerPlayTestLabel,
      scale: 1.03,
      child: ClipOval(
        child: Container(
          width: 80.wMin,
          height: 80.wMin,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: QuizPlayConfig.of(context).quizPlayStyle.cInverseTextLight.withValues(alpha: 0.03),
            border: Border.all(
              color: QuizPlayConfig.of(context).quizPlayStyle.cInverseTextLight.withValues(alpha: 0.4),
              width: 1.wMin,
            ),
          ),
          child: Icon(
            Icons.play_arrow_rounded,
            color: QuizPlayConfig.of(context).quizPlayStyle.cInverseTextLight,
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
    final size = min(widget.width, widget.height);
    final bool showVideoUi = _hasVideo && !_isDemoMode;
    final glossText = LanguageTextUtils.getLearningLangText(context, widget.glossList);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Visibility(
          visible: widget.showLight,
          child: GlowContainer(
            gradientColors: colors,
            rotationDuration: Duration(seconds: widget.lightEffect ? 3 : 1000),
            glowLocation: GlowLocation.outerOnly,
            showAnimatedBorder: true,
            containerOptions: ContainerOptions(
              width: size,
              height: size,
              borderRadius: widget.borderRadius ?? 30.wMin,
              backgroundColor: Colors.transparent,
              borderSide: BorderSide(
                width: 1.wMin,
                color: Colors.transparent,
                style: BorderStyle.none,
              ),
            ),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(widget.borderRadius ?? 30.wMin),
                color: QuizPlayConfig.of(context).quizPlayStyle.cBgSolid,
              ),
            ),
          ),
        ),
        ClipRRect(
          borderRadius: BorderRadius.circular(widget.borderRadius ?? 30.wMin),
          child: Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: widget.backColor,
              borderRadius: BorderRadius.circular(widget.borderRadius ?? 30.wMin),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                _buildPoster(),
                if (showVideoUi && _videoController != null && _isPreloaded && _isFirstFrameReady)
                  IgnorePointer(
                    ignoring: true,
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 140),
                      opacity: _isPlayingEffective ? 1 : 0,
                      child: Video(
                        controller: _videoController!,
                        controls: (state) => const SizedBox.shrink(),
                        fit: BoxFit.cover,
                      ),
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
            borderRadius: BorderRadius.circular(widget.borderRadius ?? 30.wMin),
            border: widget.border ??
                Border.all(
                  width: 1.8.wMin,
                  color: const Color(0xffC1E8FF).withValues(alpha: widget.borderLight ? 0.3 : 0),
                ),
          ),
        ),
        if (showVideoUi && !_isPlayingEffective && widget.enableInternalTapToPlay)
          Positioned.fill(
            child: widget.overlayPlayTestId == null || widget.overlayPlayTestId!.isEmpty
                ? GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      _playOnce(muted: widget.autoPlayMuted);
                    },
                    child: const SizedBox.expand(),
                  )
                : TestBoxWidget(
                    id: widget.overlayPlayTestId!,
                    label: widget.overlayPlayTestLabel,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        _playOnce(muted: widget.autoPlayMuted);
                      },
                      child: const SizedBox.expand(),
                    ),
                  ),
          ),
        // if (showVideoUi && widget.showExpandButton)
        //   Positioned(
        //     right: 0,
        //     top: 0,
        //     child: _buildExpandButton(),
        // ),
        if (showVideoUi && widget.showExpandButton)
          Positioned(
            right: 0,
            top: 0,
            child: Builder(
              builder: (ctx) {
                return TapScaleWidget(
                  onTap: () {
                    _openFullscreen();
                  },
                  testId: widget.expandTestId,
                  testLabel: widget.expandTestLabel,
                  scale: 1.1,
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
                        color: const Color(0xff000000).withValues(alpha: 0.2),
                      ),
                      child: Icon(
                        Icons.open_in_full,
                        color: QuizPlayConfig.of(context).quizPlayStyle.cInverseTextLight,
                        size: 24.wMin,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

        if (showVideoUi && _showCenterPlayButton)
          Positioned.fill(
            child: Center(
              child: _buildCenterPlayButton(),
            ),
          ),
          if (showVideoUi && _showCenterPlayButton)
        Visibility(
          visible: QuizPlayConfig.of(context).showConfig.showGloss && glossText.isNotEmpty,
          child: Positioned(
            top: 0,
            left: 0,
            child: Builder(
              builder: (ctx) {
                return TapScaleWidget(
                  onTap: () {
                    showGlossList(ctx);
                  },
                  testId: widget.glossTestId,
                  testLabel: widget.glossTestLabel,
                  scale: 1.1,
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
                        color: const Color(0xff000000).withValues(alpha: 0.2),
                      ),
                      child: Image.asset(
                        'assets/images/icon_tips.png',
                        package: 'quiz_play',
                        width: 28.wMin,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
