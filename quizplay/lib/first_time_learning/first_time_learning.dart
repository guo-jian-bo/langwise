import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:quiz_play/component/tap_scale_widget.dart';
import 'package:quiz_play/utils/asset_audio_utils.dart';
import 'package:quiz_play/utils/config.dart';
import 'package:quiz_play/utils/quiz_audio_player.dart';
import 'package:ui_essentials/ui_essentials.dart';
import 'package:video_player/video_player.dart';

import '../component/glass_effect_widget.dart';
import '../component/inline_adaptive_tts_text.dart';
import '../models/quiz_operation_steps_model.dart';
import '../models/quiz_play_style.dart';
import '../quiz_play.dart';
import 'package:quiz_play/component/cached_image/cached_image.dart';

class FirstTimeLearning extends StatefulWidget {
  final QuizModel? data;
  final void Function(bool result, {List<QuizLogStepModel>? logSteps})?
      onResult;

  /// 首次学习 - 学
  const FirstTimeLearning({super.key, this.onResult, this.data});

  @override
  State<StatefulWidget> createState() => _FirstTimeLearningState();
}

class _FirstTimeLearningState extends State<FirstTimeLearning>
    with TickerProviderStateMixin {
  List<QuizLogStepModel> logSteps = [];

  QuizModelConfig quizModelConfig = QuizModelConfig();

  final List<List<_FirstTimeLearningData>> stemList = [];

  Size mainSize = Size.zero;

  EdgeInsets mainPadding =
      EdgeInsets.symmetric(horizontal: 323.wMin, vertical: 100.wMin);

  double cardHeight = 350.wMin;
  double cardWidth = 504.wMin;

  bool isPad = false;

  bool isRead = false;

  /// * 答案的type
  /// * 0=图片 1=文本 2=音频
  int answerShowType = 1;

  /// * 答案音频的type
  /// * 0=有声音 1=没有声音
  int answerShowAudioType = 1;

  /// * 选项的type
  /// * 0=图片 1=文本 2=音频
  int optionsType = 0;

  /// * 选项音频的type
  /// * 0=有声音 1=没有声音
  int optionsAudioType = 0;

  StreamSubscription<QuizStateType>? stateController;

  bool backFlag = false;
  bool _videoPreloaded = false;

  QuizPlayAudioPlayer audioPlayerEx = QuizPlayAudioPlayer(forceMediaKit: true);
  OverlayEntry? _dragOverlayEntry;
  _FirstTimeLearningData? _dragOverlayData;
  Offset _dragOverlayOrigin = Offset.zero;
  Offset _dragOverlayStartOffset = Offset.zero;
  Size _dragOverlaySize = Size.zero;
  Future<void> _stopAllMediaQueue = Future<void>.value();
  int _audioRequestGeneration = 0;
  _FirstTimeLearningData? _activeAudioData;

  bool isDemo = true;

  int _resolveDisplayType({
    required int baseType,
    required QuizModelVideo? video,
    required String? image,
    required String? text,
    required String? audio,
  }) {
    if (baseType == 3) {
      return video?.hasPlayableSource == true ? 3 : 0;
    }
    return baseType;
  }

  @override
  void initState() {
    super.initState();
    setParamData();
    init();
  }

  void setParamData() {
    if (widget.data == null) return;
    List<QuizModelStems?>? stems = widget.data?.stems;
    if (stems == null) return;
    quizModelConfig = widget.data?.config ?? QuizModelConfig();
    if (quizModelConfig.stemIsImage) {
      answerShowType = 0;
    } else if (quizModelConfig.stemIsText) {
      answerShowType = 1;
    } else if (quizModelConfig.stemIsAudio) {
      answerShowType = 2;
    } else if (quizModelConfig.stemIsVideo) {
      answerShowType = 3;
    }
    answerShowAudioType = quizModelConfig.stemAudio ?? true ? 0 : 1;
    if (quizModelConfig.optionIsImage) {
      optionsType = 0;
    } else if (quizModelConfig.optionIsText) {
      optionsType = 1;
    } else if (quizModelConfig.optionIsAudio) {
      optionsType = 2;
    } else if (quizModelConfig.optionIsVideo) {
      optionsType = 3;
    }
    optionsAudioType = quizModelConfig.optionAudio ?? true ? 0 : 1;

    for (int i = 0; i < stems.length; i++) {
      QuizModelStems? item = stems[i];
      if (item == null) continue;
      final resolvedStemType = _resolveDisplayType(
        baseType: answerShowType,
        video: item.video,
        image: item.imageUrl,
        text: item.text,
        audio: item.audioUrl,
      );
      final resolvedOptionType = _resolveDisplayType(
        baseType: optionsType,
        video: item.video,
        image: item.imageUrl,
        text: item.text,
        audio: item.audioUrl,
      );
      stemList.add([
        _FirstTimeLearningData(
          id: i,
          img: item.imageUrl,
          imgFile: item.imageFileUrl,
          text: item.text,
          audio: item.audioUrl,
          audioFile: item.audioFileUrl,
          video: item.video,
          videoController:
              resolvedStemType == 3 ? TipsVideoWidgetController() : null,
          key: GlobalKey(),
          type: resolvedStemType,
          showAudio: quizModelConfig.stemAudio ?? true,
          glossList: item.gloss,
          isStem: true,
        ),
        _FirstTimeLearningData(
          id: i * 2 + 1,
          img: item.imageUrl,
          imgFile: item.imageFileUrl,
          text: item.text,
          audio: item.audioUrl,
          audioFile: item.audioFileUrl,
          video: item.video,
          videoController:
              resolvedOptionType == 3 ? TipsVideoWidgetController() : null,
          key: GlobalKey(),
          type: resolvedOptionType,
          showAudio: quizModelConfig.optionAudio ?? true,
          glossList: item.gloss,
          isStem: false,
        ),
      ]);

      logSteps.add(QuizLogStepModel(
        startTime: DateTime.now(),
        trigger: QuizLogTrigger.drag,
        details: QuizLogStepDetails(
          target: item.text,
        ),
      ));
    }
    if (stemList.length > 4) {
      List<List<_FirstTimeLearningData>> res = stemList.sublist(0, 4).toList();
      stemList.clear();
      stemList.addAll(res);
    }
  }

  void init() {
    isRead = false;
    if (mounted) setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      isDemo = QuizPlayConfig.of(context).isDemo;
      await audioPlayerEx.setAudioContext();
      stateListener();
      if (!mounted) return;
      isPad = MediaQuery.of(context).size.shortestSide >= 600;
      final RenderBox box = context.findRenderObject() as RenderBox;
      double minxPadding = 80.wMin;
      if (isLandscape) {
        if (!isPad) minxPadding = 50.wMin;
        cardWidth = 504.wMin;
        if (stemList.length == 1 || stemList.length == 2) {
          mainPadding =
              EdgeInsets.symmetric(horizontal: 320.wMin, vertical: 20.wMin);
        } else if (stemList.length == 3) {
          mainPadding =
              EdgeInsets.symmetric(horizontal: 120.wMin, vertical: 20.wMin);
        } else if (stemList.length == 4) {
          mainPadding =
              EdgeInsets.symmetric(horizontal: 50.wMin, vertical: 20.wMin);
          cardWidth = (box.size.width - mainPadding.horizontal) / 4;
        }
      } else {
        if (!isPad) minxPadding = 0;
        cardWidth = 504.wMin;
        if (stemList.length == 1 || stemList.length == 2) {
          mainPadding =
              EdgeInsets.symmetric(horizontal: minxPadding, vertical: 323.wMin);
        } else if (stemList.length == 3) {
          mainPadding =
              EdgeInsets.symmetric(horizontal: minxPadding, vertical: 123.wMin);
        } else if (stemList.length == 4) {
          mainPadding =
              EdgeInsets.symmetric(horizontal: minxPadding, vertical: 50.wMin);
        }
      }

      mainSize = Size(box.size.width - mainPadding.horizontal,
          box.size.height - mainPadding.vertical);

      for (int i = 0; i < stemList.length; i++) {
        if (stemList[i][0].isThis) {
          if (isLandscape) {
            stemList[i][0].offset = Offset(0, mainSize.height - cardHeight);
          } else {
            stemList[i][0].offset = Offset(mainSize.width - cardWidth, 0);
          }
        } else {
          stemList[i][0].offset = Offset.zero;
        }
        stemList[i][0].initOffset = stemList[i][0].offset;

        if (stemList[i][1].isThis) {
          stemList[i][1].offset = stemList[i][0].initOffset;
        } else {
          if (isLandscape) {
            stemList[i][1].offset = Offset(0, mainSize.height - cardHeight);
          } else {
            stemList[i][1].offset = Offset(mainSize.width - cardWidth, 0);
          }
        }
        stemList[i][1].initOffset = stemList[i][1].offset;
      }

      isRead = true;
      if (mounted) setState(() {});
      unawaited(preloadAllVideos());
    });
  }

  void stateListener() {
    if (!mounted) return;
    stateController = QuizPlayConfig.of(context)
        .stateController
        ?.stream
        .listen((state) async {
      if (state == QuizStateType.pauseAllState) {
        _cancelActiveAudioRequest();
        await stopAllMedia();
      }
    });
  }

  @override
  void dispose() {
    _removeDragOverlay();
    _cancelActiveAudioRequest();
    releaseAllVideos();
    audioPlayerEx.dispose();
    stateController?.cancel();
    super.dispose();
  }

  void _cancelActiveAudioRequest() {
    _audioRequestGeneration++;
    final data = _activeAudioData;
    _activeAudioData = null;
    if (data != null && data.playing) {
      data.playing = false;
      if (mounted) setState(() {});
    }
  }

  void _setActiveAudioData(
    _FirstTimeLearningData data,
    int requestId,
  ) {
    if (requestId != _audioRequestGeneration) return;
    if (!identical(_activeAudioData, data) && _activeAudioData != null) {
      _activeAudioData!.playing = false;
    }
    _activeAudioData = data;
    data.playing = true;
    if (mounted) setState(() {});
  }

  void _clearActiveAudioData(
    _FirstTimeLearningData data,
    int requestId,
  ) {
    if (requestId != _audioRequestGeneration) return;
    if (identical(_activeAudioData, data)) {
      _activeAudioData = null;
    }
    if (data.playing) {
      data.playing = false;
      if (mounted) setState(() {});
    }
  }

  bool get isLandscape => mounted
      ? MediaQuery.of(context).orientation == Orientation.landscape
      : mounted;

  Future<void> _safeStopAudioPlayer() async {
    try {
      await audioPlayerEx.stop().timeout(const Duration(seconds: 2));
    } catch (_) {}
  }

  Future<void> _safeStopVideoController(
      TipsVideoWidgetController? controller) async {
    try {
      await controller?.stopAndReset().timeout(const Duration(seconds: 2));
    } catch (_) {}
  }

  Future<void> stopAllMedia() {
    _stopAllMediaQueue = _stopAllMediaQueue.then((_) async {
      try {
        await _safeStopAudioPlayer();
        final videoStops = <Future<void>>[];
        for (int i = 0; i < stemList.length; i++) {
          for (int j = 0; j < stemList[i].length; j++) {
            stemList[i][j].playing = false;
            final controller = stemList[i][j].videoController;
            if (controller != null && controller.isPlayingEffective) {
              videoStops.add(
                _safeStopVideoController(controller),
              );
            }
          }
        }
        if (videoStops.isNotEmpty) {
          await Future.wait(videoStops);
        }
        if (mounted) setState(() {});
      } catch (_) {}
    });
    return _stopAllMediaQueue;
  }

  Future<void> preloadAllVideos() async {
    if (_videoPreloaded) return;
    _videoPreloaded = true;
    final futures = <Future<void>>[];
    for (int i = 0; i < stemList.length; i++) {
      for (int j = 0; j < stemList[i].length; j++) {
        final controller = stemList[i][j].videoController;
        if (controller != null) {
          futures.add(controller.preload().catchError((_) {}));
        }
      }
    }
    if (futures.isNotEmpty) {
      await Future.wait(futures);
    }
  }

  Future<void> releaseAllVideos() async {
    for (int i = 0; i < stemList.length; i++) {
      for (int j = 0; j < stemList[i].length; j++) {
        try {
          await stemList[i][j]
              .videoController
              ?.release()
              .timeout(const Duration(seconds: 2));
        } catch (_) {}
      }
    }
  }

  void _removeDragOverlay() {
    _dragOverlayEntry?.remove();
    _dragOverlayEntry = null;
    _dragOverlayData = null;
  }

  void _createDragOverlay(_FirstTimeLearningData data) {
    _removeDragOverlay();
    final renderBox =
        data.key?.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return;
    final originContext = context;
    final mediaQuery = MediaQuery.of(originContext);
    final theme = Theme.of(originContext);
    final defaultTextStyle = DefaultTextStyle.of(originContext);
    final iconTheme = IconTheme.of(originContext);
    _dragOverlayData = data;
    _dragOverlayOrigin = renderBox.localToGlobal(Offset.zero);
    _dragOverlayStartOffset = data.offset;
    _dragOverlaySize = renderBox.size;
    _dragOverlayEntry = OverlayEntry(
      builder: (context) {
        final cfg = QuizPlayConfig.of(originContext);
        final dragData = _dragOverlayData;
        if (dragData == null) return const SizedBox.shrink();
        final delta = dragData.offset - _dragOverlayStartOffset;
        return IgnorePointer(
          ignoring: true,
          child: Container(
            alignment: Alignment.topLeft,
            child: Transform.translate(
              offset: _dragOverlayOrigin + delta,
              child: SizedBox(
                width: _dragOverlaySize.width,
                height: _dragOverlaySize.height,
                child: Material(
                  color: Colors.transparent,
                  child: MediaQuery(
                    data: mediaQuery,
                    child: Theme(
                      data: theme,
                      child: IconTheme(
                        data: iconTheme,
                        child: DefaultTextStyle(
                          style: defaultTextStyle.style,
                          textAlign: defaultTextStyle.textAlign,
                          softWrap: defaultTextStyle.softWrap,
                          overflow: defaultTextStyle.overflow,
                          maxLines: defaultTextStyle.maxLines,
                          child: QuizPlayConfig(
                            isDemo: cfg.isDemo,
                            playDemo: cfg.playDemo,
                            playSpeed: cfg.playSpeed,
                            languageConfig: cfg.languageConfig,
                            oralEvaluationConfig: cfg.oralEvaluationConfig,
                            letters: cfg.letters,
                            stateController: cfg.stateController,
                            quizPlayStyle: cfg.quizPlayStyle,
                            showConfig: cfg.showConfig,
                            child: Align(
                              alignment: Alignment.center,
                              child: _buildDragOverlayBody(dragData),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
    Overlay.of(context).insert(_dragOverlayEntry!);
  }

  Future<void> playVideoOnce(_FirstTimeLearningData data, {bool? muted}) async {
    if (data.type != 3) return;
    await data.videoController?.playOnce(
      muted: muted ?? data.video?.isMute ?? false,
    );
  }

  void _playDragVideoIfNeeded(_FirstTimeLearningData data) {
    if (data.type != 3) return;
    if (data.videoController?.isPlayingEffective == true) return;
    stopAllMedia().then((_) {
      if (!mounted) return;
      final bool isDraggingCurrent = data.isMove || data.isTouch;
      if (!isDraggingCurrent) return;
      if (data.videoController?.isPlayingEffective == true) return;
      playVideoOnce(data);
    });
  }

  Future<void> playNetAudio(_FirstTimeLearningData data) async {
    if (!mounted) return;
    final int requestId = ++_audioRequestGeneration;
    await stopAllMedia();
    if (!mounted || requestId != _audioRequestGeneration) return;

    if (data.audioFile == null && data.audio == null) {
      _clearActiveAudioData(data, requestId);
      return;
    }

    _setActiveAudioData(data, requestId);
    if (!mounted) return;
    double playSpeed = QuizPlayConfig.of(context).playSpeed;

    await _safeStopAudioPlayer();
    if (!mounted || requestId != _audioRequestGeneration) return;
    try {
      await audioPlayerEx.playFileOrNetSync(
        filePath: data.audioFile,
        url: data.audio,
        playbackRate: playSpeed,
        timeout: const Duration(seconds: 30),
      );
    } catch (_) {
    } finally {
      _clearActiveAudioData(data, requestId);
    }
  }

  void _onPanDragStart(
      _FirstTimeLearningData data, _FirstTimeLearningData data1) {
    if (data.isDragCorrectly) return;
    if (data1.isDragCorrectly) return;
    if (data.isFinish) return;
    if (data1.isFinish) return;
    _createDragOverlay(data);
    setState(() {
      data.isTap = true;
      data.isMove = true;
    });
    try {
      if (data.type == 3) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || !data.isMove) return;
          _playDragVideoIfNeeded(data);
        });
      } else if (data.showAudio) {
        playNetAudio(data);
      }
    } finally {}
  }

  void _onPanDragCancel(
      _FirstTimeLearningData data, _FirstTimeLearningData data1) {
    _removeDragOverlay();
    setState(() {
      data.isTap = false;
      data.isMove = false;
      data.isTouch = false;
      data1.isTouch = false;
      data.hoverPreviewPlayed = false;
      data1.hoverPreviewPlayed = false;
    });
    _cancelActiveAudioRequest();
    stopAllMedia();
  }

  void _onPanUpdate(DragUpdateDetails details, _FirstTimeLearningData data,
      _FirstTimeLearningData data1) {
    if (data.isDragCorrectly) return;
    if (data1.isDragCorrectly) return;
    if (data.isFinish) return;
    if (data1.isFinish) return;

    RenderBox? dataRen =
        data.key?.currentContext?.findRenderObject() as RenderBox?;
    if (dataRen == null) {
      if (mounted) setState(() {});
      return;
    }

    // 获取当前物体的尺寸
    final size = dataRen.size;
    final maxWidth = mainSize.width - cardWidth; // 水平方向的最大偏移
    final maxHeight = mainSize.height - size.height; // 垂直方向的最大偏移

    // 边界判断：确保物体不超出容器的右边界、下边界和上边界
    double newOffsetX = data.offset.dx + details.delta.dx;
    double newOffsetY = data.offset.dy + details.delta.dy;

    // 限制新的偏移量
    newOffsetX = newOffsetX.clamp(0.0, maxWidth); // 保证水平不会超出
    newOffsetY = newOffsetY.clamp(0.0, maxHeight); // 保证垂直不会超出

    data.offset = Offset(newOffsetX, newOffsetY);

    bool isTouch = getIsTouch(data, data1);
    if (isTouch) {
      bool newTouch = !data.isTouch || !data1.isTouch;
      data.isTouch = true;
      data1.isTouch = true;
      if (newTouch && data.type != 3 && data1.type == 3) {
        _playDragVideoIfNeeded(data1);
      }
    } else {
      bool hadTouch = data.isTouch || data1.isTouch;
      data.isTouch = false;
      data1.isTouch = false;
      data.hoverPreviewPlayed = false;
      data1.hoverPreviewPlayed = false;
      if (hadTouch) {
        _cancelActiveAudioRequest();
        stopAllMedia();
      }
    }

    _dragOverlayEntry?.markNeedsBuild();
    if (mounted) setState(() {});
  }

  Future<void> _onPanEnd(_FirstTimeLearningData data,
      _FirstTimeLearningData data1, int index) async {
    data.isMove = false;
    data.isTap = false;
    if (data.isDragCorrectly) return;
    if (data1.isDragCorrectly) return;
    if (data.isFinish) return;
    if (data1.isFinish) return;

    _cancelActiveAudioRequest();
    await stopAllMedia();
    _removeDragOverlay();
    data.hoverPreviewPlayed = false;
    data1.hoverPreviewPlayed = false;

    if (getIsTouch(data, data1)) {
      data.isDragCorrectly = true;
      data1.isDragCorrectly = true;
      data.isTouch = false;
      data1.isTouch = false;
      data.isThis = true;
      data.offset = data1.initOffset;

      logSteps[index].endTime = DateTime.now();
      logSteps[index].details?.match = data.text;
      await Future.delayed(Duration.zero);
      data.isFinish = true;
      data1.isFinish = true;
      if (mounted) setState(() {});

      // data.isFinish = true;
      // data1.isFinish = true;
      // if (mounted) setState(() {});
      try {
        await _playMatchedStemAudioIfNeeded(data, data1);
        await playSuccess();
        await toFinishDelete();
      } catch (_) {}
    } else {
      data.isTouch = false;
      data1.isTouch = false;
      data.offset = data.initOffset;
    }

    if (mounted) setState(() {});
  }

  Future<bool> toFinishDelete() async {
    for (int i = 0; i < stemList.length; i++) {
      if (!stemList[i][0].isFinish) return false;
      if (!stemList[i][1].isFinish) return false;
    }

    await Future.delayed(const Duration(milliseconds: 200));
    if (backFlag) return true;
    backFlag = true;
    if (mounted) widget.onResult?.call(true, logSteps: logSteps);
    return true;
  }

  Future<void> _playMatchedStemAudioIfNeeded(
    _FirstTimeLearningData data,
    _FirstTimeLearningData data1,
  ) async {
    final stemData = data.isStem ? data : data1;
    if (!stemData.isStem) return;
    if (!stemData.showAudio) return;
    final hasAudioSource = (stemData.audio?.trim().isNotEmpty ?? false) ||
        (stemData.audioFile?.trim().isNotEmpty ?? false);
    if (!hasAudioSource) return;
    await playNetAudio(stemData);
  }

  bool getIsTouch(_FirstTimeLearningData data, _FirstTimeLearningData data1) {
    RenderBox? dataRen =
        data.key?.currentContext?.findRenderObject() as RenderBox?;
    RenderBox? data1Ren =
        data1.key?.currentContext?.findRenderObject() as RenderBox?;
    if (dataRen == null || data1Ren == null) {
      return false;
    }
    final dataBounds = dataRen.localToGlobal(Offset.zero) & dataRen.size;
    final data1Bounds = data1Ren.localToGlobal(Offset.zero) & data1Ren.size;
    bool isIntersecting = dataBounds.overlaps(data1Bounds);
    return isIntersecting;
  }

  Future<void> playSuccess() async {
    if (!mounted) return;
    try {
      await AssetAudioUtils.playBingo().timeout(const Duration(seconds: 3));
    } catch (_) {}
  }

  bool getCurrentPlay() {
    bool isPlay = false;
    for (int i = 0; i < stemList.length; i++) {
      if (stemList[i][0].playing) {
        isPlay = true;
        break;
      }
      if (stemList[i][1].playing) {
        isPlay = true;
        break;
      }
    }
    return isPlay;
  }

  Widget _buildCardBody(_FirstTimeLearningData data) {
    final double minx = min(cardHeight, cardWidth);
    if (data.type == 0) {
      return TipsImageWidget(
        path: data.img ?? "",
        filePath: data.imgFile,
        width: minx,
        height: minx,
        borderRadius: 32.wMin,
        backColor: QuizPlayConfig.of(context).quizPlayStyle.cBgSolid,
        borderLight: data.isTap || data.isMove || data.isTouch,
        lightEffect: data.isMove || data.isTouch,
        showTrumpet: data.showAudio,
        playing: data.playing,
        glossList: data.glossList,
      );
    } else if (data.type == 1) {
      final bool showAudioPlayButton = data.showAudio &&
          (((data.audio ?? "").trim().isNotEmpty) ||
              ((data.audioFile ?? "").trim().isNotEmpty)) &&
          !data.isFinish;
      return IgnorePointer(
        ignoring: data.isFinish,
        child: GlassEffectWidget(
          width: cardWidth,
          height: minx,
          borderRadius: 32.wMin,
          child: Center(
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 16.wMin,
                vertical: 12.wMin,
              ),
              child: Opacity(
                opacity: (data.isFinish || (data.isMove && data.isTouch))
                    ? 0.6
                    : 1.0,
                child: InlineAdaptiveTtsText(
                  showBorder: true,
                  text: data.text ?? "",
                  showAudioPlayButton: showAudioPlayButton,
                  playing: data.playing,
                  maxLines: 6,
                  minFontSize: (30.wMin).toInt().toDouble(),
                  maxFontSize: 50.wMin *
                      QuizPlayConfig.of(context)
                          .quizPlayStyle
                          .fontSizeMultiple,
                  autoAlignSingleLine: true,
                  style: TextStyle(
                    color:
                        QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                    fontWeight: FontWeight.w600,
                    shadows: [
                      Shadow(
                        color: QuizPlayConfig.of(context)
                            .quizPlayStyle
                            .cBgPrimary
                            .withValues(alpha: 0.5),
                        offset: Offset(0, 2.wMin),
                        blurRadius: 10.wMin,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    } else if (data.type == 2) {
      return TestBoxWidget(
        id: '${widget.data?.type ?? 'unknown'}_learning_card_${data.id}',
        label: data.text ?? '',
        child: TrumpetWidget(
          borderRadius: 32.wMin,
          width: minx,
          height: minx,
          dragging: data.isMove,
          borderLight: data.isTouch,
          onTap: () {
            playNetAudio(data);
          },
        ),
      );
    } else if (data.type == 3) {
      final String videoPath = data.video?.videoFileUrl?.trim() ?? data.video?.videoUrl?.trim() ?? '';
      if (videoPath.isEmpty) {
        return TipsImageWidget(
          path: data.img ?? "",
          filePath: data.imgFile,
          width: minx,
          height: minx,
          borderRadius: 32.wMin,
          backColor: QuizPlayConfig.of(context).quizPlayStyle.cBgSolid,
          borderLight: data.isTap || data.isMove || data.isTouch,
          lightEffect: data.isMove || data.isTouch,
          showTrumpet: data.showAudio,
          playing: data.playing,
          glossList: data.glossList,
        );
      }
      return TipsVideoWidget(
        posterPath: data.img ?? "",
        videoPath: videoPath,
        width: minx,
        height: minx,
        borderRadius: 32.wMin,
        backColor: QuizPlayConfig.of(context).quizPlayStyle.cBgSolid,
        borderLight: data.isTap || data.isMove || data.isTouch,
        lightEffect: data.isMove || data.isTouch,
        autoPlayOnce: data.isStem && stemList.length == 1,
        autoPlayMuted: data.video?.isMute ?? false,
        startSeconds: data.video?.startSeconds,
        endSeconds: data.video?.endSeconds,
        lines: data.video?.lines,
        ass: data.video?.ass,
        translateAss: data.video?.chineseTranslateAss,
        glossList: data.glossList,
        controller: data.videoController,
        onWillPlay: () async {
          await stopAllMedia();
        },
        onExpand: () async {
          await stopAllMedia();
        },
        onPlayingChanged: (playing) {
          data.playing = playing;
          if (mounted) setState(() {});
        },
      );
    }
    return Container();
  }

  Widget _buildDragOverlayBody(_FirstTimeLearningData data) {
    if (data.type != 3) return _buildCardBody(data);
    final double minx = min(cardHeight, cardWidth);
    final controller = data.videoController;
    final canMirror = controller?.isReadyForExternalRender == true &&
        controller!.videoRenderController != null;
    final isPlaying = controller?.isPlayingEffective == true;

    return SizedBox(
      width: minx,
      height: minx,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32.wMin),
        child: Stack(
          fit: StackFit.expand,
          children: [
            CachedImage(
              url: data.img ?? "",
              errorWidget: Icon(
                Icons.broken_image_outlined,
                color: QuizPlayConfig.of(context).quizPlayStyle.cBgSolid,
              ),
              placeholder: Container(),
              width: minx,
              height: minx,
              fit: BoxFit.cover,
              fadeInDuration: Duration.zero,
            ),
            if (canMirror)
              AnimatedOpacity(
                opacity: isPlaying ? 1 : 0,
                duration: const Duration(milliseconds: 120),
                child: Video(
                  controller: controller.videoRenderController!,
                  controls: (state) => const SizedBox.shrink(),
                  fit: BoxFit.cover,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCardContent(
      _FirstTimeLearningData data, _FirstTimeLearningData data1, int index) {
    final Widget body = _buildCardBody(data);
    final Widget visual = data.type == 3
        ? body
        : TapScaleWidget(
            onTap: !data.showAudio
                ? null
                : () {
                    if (data.showAudio) {
                      playNetAudio(data);
                    }
                  },
            testId: '${widget.data?.type ?? 'unknown'}_learning_card_${data.id}',
            testLabel: data.text ?? '',
            scale: 1.02,
            child: body,
          );
    return Container(
      width: cardWidth,
      height: cardHeight,
      alignment: Alignment.center,
      child: TestBoxWidget(
        id: '${widget.data?.type ?? 'unknown'}_swipe_area',
        label: '滑动区域',
        child: GestureDetector(
          onVerticalDragStart:
              !isLandscape ? null : (details) => _onPanDragStart(data, data1),
          onVerticalDragCancel:
              !isLandscape ? null : () => _onPanDragCancel(data, data1),
          onVerticalDragEnd:
              !isLandscape ? null : (details) => _onPanEnd(data, data1, index),
          onVerticalDragUpdate: !isLandscape
              ? null
              : (details) => _onPanUpdate(details, data, data1),
          onHorizontalDragStart:
              isLandscape ? null : (details) => _onPanDragStart(data, data1),
          onHorizontalDragCancel:
              isLandscape ? null : () => _onPanDragCancel(data, data1),
          onHorizontalDragEnd:
              isLandscape ? null : (details) => _onPanEnd(data, data1, index),
          onHorizontalDragUpdate: isLandscape
              ? null
              : (details) => _onPanUpdate(details, data, data1),
          child: SizedBox(
            key: data.key,
            width: cardWidth,
            height: cardHeight,
            child: Opacity(
              opacity: data.isMove ? 0 : 1,
              child: Align(
                alignment: Alignment.center,
                child: visual,
            ),
          ),
        ),
      ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget listItemContentWIdget(
        _FirstTimeLearningData data, _FirstTimeLearningData data1, int index) {
      return _buildCardContent(data, data1, index);
    }

    Widget listItemWidget(List<_FirstTimeLearningData> datas, int index) {
      final QuizPlayStyle quizPlayStyle =
          QuizPlayConfig.of(context).quizPlayStyle;

      double minx = min(cardHeight, cardWidth);
      List<Widget> body = [
        AnimatedPositioned(
          duration: Duration(milliseconds: datas[0].isMove || isDemo ? 0 : 200),
          top: isLandscape ? datas[0].offset.dy : null,
          left: isLandscape ? null : datas[0].offset.dx,
          child: listItemContentWIdget(datas[0], datas[1], index),
        ),
        AnimatedPositioned(
          duration: Duration(milliseconds: datas[1].isMove || isDemo ? 0 : 200),
          top: isLandscape ? datas[1].offset.dy : null,
          left: isLandscape ? null : datas[1].offset.dx,
          child: listItemContentWIdget(datas[1], datas[0], index),
        ),
      ];

      if (datas[0].type == 1 && datas[1].type == 0) {
        body = body.reversed.toList();
      } else if (datas[0].type == 1 && datas[1].type == 2) {
        body = body.reversed.toList();
      } else if (datas[0].type == 0 && datas[1].type == 2) {
        body = body.reversed.toList();
      }

      if (datas[0].isFinish) {
        body.add(Positioned(
          top: isLandscape ? datas[0].offset.dy : null,
          left: isLandscape ? null : datas[0].offset.dx,
          child: IgnorePointer(
            ignoring: true,
            child: Container(
              width: cardWidth,
              alignment: Alignment.center,
              child: Container(
                width: minx,
                height: minx,
                alignment: Alignment.topRight,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(32.wMin),
                  border: Border.all(
                      width: 8.wMin,
                      color: quizPlayStyle.cFeedbackSuccessBorder),
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      top: -1.wMin,
                      right: -1.wMin,
                      child: Container(
                        width: 80.wMin,
                        height: 80.wMin,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.only(
                            bottomLeft: Radius.circular(16.wMin),
                            topRight: Radius.circular(16.wMin),
                          ),
                          color: quizPlayStyle.cFeedbackSuccessBorder,
                        ),
                        child: Image.asset(
                          "assets/images/icon_vector.png",
                          package: "quiz_play",
                          width: 40.wMin,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ));
      }

      return SizedBox(
        width: isRead ? (isLandscape ? cardWidth : null) : 200.wMin,
        height: (isLandscape ? null : cardHeight),
        child: Stack(
          clipBehavior: Clip.none,
          children: body,
        ),
      );
    }

    Widget body() {
      if (isLandscape) {
        return Row(
          mainAxisAlignment: stemList.length == 1
              ? MainAxisAlignment.center
              : MainAxisAlignment.spaceBetween,
          children: List.generate(stemList.length, (index) {
            return listItemWidget(stemList[index], index);
          }),
        );
      }
      return Column(
        mainAxisAlignment: stemList.length == 1
            ? MainAxisAlignment.center
            : MainAxisAlignment.spaceBetween,
        children: List.generate(stemList.length, (index) {
          return listItemWidget(stemList[index], index);
        }),
      );
    }

    return Container(
      width: double.infinity,
      height: double.infinity,
      padding: mainPadding,
      child: body(),
    );
  }
}

class _FirstTimeLearningData {
  int id;
  String? img;
  String? imgFile;
  String? audio;
  String? audioFile;
  QuizModelVideo? video;
  String? text;

  /// 0=image, 1=text, 2=音频
  int type;
  Offset initOffset = Offset.zero;
  Offset offset = Offset.zero;
  bool isTap = false;
  bool isMove = false;
  bool isTouch = false;
  bool isFinish = false;
  bool isThis = false;
  bool isDragCorrectly = false;
  bool showAudio;
  bool playing = false;
  bool isStem;
  bool hoverPreviewPlayed = false;
  List<QuizModelGloss?>? glossList;
  TipsVideoWidgetController? videoController;
  GlobalKey? key;

  _FirstTimeLearningData({
    required this.id,
    this.img,
    this.imgFile,
    this.audio,
    this.audioFile,
    this.video,
    this.showAudio = false,
    this.text,
    required this.type,
    this.isStem = false,
    this.glossList,
    this.videoController,
    this.key,
  });
}
