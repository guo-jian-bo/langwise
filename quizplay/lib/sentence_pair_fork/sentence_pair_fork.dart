import 'dart:async';
import 'dart:math' as math;

import 'package:audio_player_ex/audio_player_ex.dart';
import 'package:flutter/material.dart';
import 'package:ui_essentials/ui_essentials.dart';

import '../component/errShakeWidget.dart';
import '../component/play_icon_button.dart';
import '../component/quiz_next_button_widget.dart';
import '../models/quiz_operation_steps_model.dart';
import '../models/quiz_play_style.dart';
import '../quiz_play.dart';
import '../utils/config.dart';
import '../utils/karaoke_subtitles_utils.dart';
import '../utils/utils.dart';

class SentencePairFork extends StatefulWidget {
  final QuizModel? data;
  final QuizPlayListener? listener;

  /// 配句分叉
  const SentencePairFork({super.key, this.data, this.listener});

  @override
  State<SentencePairFork> createState() => _SentencePairForkState();
}

class _SentencePairForkState extends State<SentencePairFork> {
  /// 日志
  QuizLogModel logModel = QuizLogModel();
  QuizLogStepModel logStep = QuizLogStepModel();

  /// 错误次数
  int errorCount = 0;

  /// 题干音频播放器
  AudioPlayerEx audioPlayerEx =
      AudioPlayerEx(businessKey: QuizAudioErrorMonitor.instance.businessKey);

  /// 题目全局状态监听
  StreamSubscription<QuizStateType>? stateController;

  /// 题干音频播放进度监听
  StreamSubscription<Duration>? audioPositionController;
  bool isDemo = true;

  /// 当前题干数据
  QuizModelStems? stem;

  /// 题干卡拉 OK 字幕
  List<AssSubtitle> stemSubtitles = [];

  /// 当前正在播放高亮的选项索引；为空时表示当前高亮对象不是选项。
  int? currentPlayingOptionIndex;

  QuizModelConfig? quizModelConfig;

  /// 选项列表
  List<_SentencePairForkOptionData> optionList = [];

  /// 视频控制器
  TipsVideoWidgetController videoController = TipsVideoWidgetController();

  /// 是否正在播放
  bool isPlaying = false;

  /// 正在选择中 禁用选择
  bool isSelecting = false;

  /// 是否全部答题完成
  bool isAllComplete = false;

  /// 正确选项的选择顺序
  int selectedOrderSeed = 0;

  /// 当前音频播放请求版本号，用于拦截过期的异步回调。
  int _audioRequestId = 0;

  /// 错误选项抖动复位定时器。
  Timer? _errorShakeResetTimer;

  @override
  void initState() {
    super.initState();
    logModel.exerciseId = widget.data?.uid;
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      isDemo = QuizPlayConfig.of(context).isDemo;
      stateListener();
      initData();
      _listenPlayAudio();
      Future.delayed(const Duration(milliseconds: 500), () {
        playStemAudio();
      });
    });
  }

  @override
  void dispose() {
    try {
      _errorShakeResetTimer?.cancel();
      audioPositionController?.cancel();
      stateController?.cancel();
      audioPlayerEx.dispose();
    } catch (_) {}
    super.dispose();
  }

  /// 监听题目全局播放状态
  void stateListener() {
    if (isDemo) return;
    if (!mounted) return;
    stateController = QuizPlayConfig.of(context)
        .stateController
        ?.stream
        .listen((state) async {
      if (state == QuizStateType.pauseAllState) {
        audioPlayerEx.stop();
        _clearAllAudioHighlight();
      }
    });
  }

  /// 初始化题干音频播放进度监听
  void _listenPlayAudio() {
    if (!mounted) return;
    if (isDemo) return;
    audioPositionController?.cancel();
    audioPositionController =
        audioPlayerEx.onPositionChanged.listen((duration) {
      if (!audioPlayerEx.isPlaying) return;
      _updateCurrentAudioHighlight(duration);
    });
  }

  /// 根据当前播放目标刷新对应的字幕高亮。
  /// [duration] 当前播放进度
  void _updateCurrentAudioHighlight(Duration duration) {
    if (currentPlayingOptionIndex != null) {
      _updateOptionHighlight(duration);
      return;
    }
    _updateStemHighlight(duration);
  }

  /// 根据播放进度更新题干字幕高亮
  /// [duration] 当前播放进度
  void _updateStemHighlight(Duration duration) {
    if (stemSubtitles.isEmpty) return;
    int mill = duration.inMilliseconds;
    for (int i = 0; i < stemSubtitles.length; i++) {
      if (mill >= stemSubtitles[i].startTime &&
          mill <= stemSubtitles[i].endTime) {
        stemSubtitles[i].isRead = true;
      } else {
        stemSubtitles[i].isRead = false;
      }
    }
    if (mounted) setState(() {});
  }

  /// 根据播放进度更新选项字幕高亮。
  /// [duration] 当前播放进度
  void _updateOptionHighlight(Duration duration) {
    if (currentPlayingOptionIndex == null) return;
    if (currentPlayingOptionIndex! < 0 ||
        currentPlayingOptionIndex! >= optionList.length) {
      return;
    }
    List<AssSubtitle> optionSubtitles =
        optionList[currentPlayingOptionIndex!].subtitles;
    if (optionSubtitles.isEmpty) return;
    int mill = duration.inMilliseconds;
    for (int i = 0; i < optionSubtitles.length; i++) {
      if (mill >= optionSubtitles[i].startTime &&
          mill <= optionSubtitles[i].endTime) {
        optionSubtitles[i].isRead = true;
      } else {
        optionSubtitles[i].isRead = false;
      }
    }
    if (mounted) setState(() {});
  }

  /// 清空题干字幕高亮与播放态。
  void _clearStemHighlight() {
    isPlaying = false;
    for (int i = 0; i < stemSubtitles.length; i++) {
      stemSubtitles[i].isRead = false;
    }
  }

  /// 清空所有选项的字幕高亮与播放态。
  void _clearOptionHighlight() {
    currentPlayingOptionIndex = null;
    for (int i = 0; i < optionList.length; i++) {
      optionList[i].isPlaying = false;
      for (int j = 0; j < optionList[i].subtitles.length; j++) {
        optionList[i].subtitles[j].isRead = false;
      }
    }
  }

  /// 清空页面内所有音频高亮与播放态。
  void _clearAllAudioHighlight() {
    _clearStemHighlight();
    _clearOptionHighlight();
    if (mounted) setState(() {});
  }

  void initData() {
    logModel.startTime = DateTime.now();
    if (mounted) widget.listener?.onStep?.call(logModel);

    if (widget.data == null) return;
    quizModelConfig = widget.data?.config;
    List<QuizModelStems?> stems = widget.data!.stems ?? [];
    if (stems.isEmpty) return;
    stem = stems.first;

    stemSubtitles =
        KaraokeSubtitlesUtils.parseKaraokeSubtitles(stem?.textAss ?? '');

    List<QuizModelOptions?> options = widget.data!.options ?? [];
    if (options.isEmpty) return;
    for (int i = 0; i < options.length; i++) {
      int? position;
      if (options[i]?.positions?.isNotEmpty ?? false) {
        position = options[i]?.positions?.first;
      }

      optionList.add(_SentencePairForkOptionData(
        option: options[i],
        isCorrect: position == 1,
        subtitles: KaraokeSubtitlesUtils.parseKaraokeSubtitles(
          options[i]?.textAss ?? '',
        ),
      ));
    }

    optionList.shuffle();

    if (mounted) setState(() {});

    logStep.startTime = DateTime.now();
  }

  /// 播放题干音频
  void playStemAudio() async {
    if (!mounted) return;
    if (isDemo) return;
    if (quizModelConfig?.isStemAudioPermitted == false) return;
    if (stem?.audioFileUrl == null && stem?.audioUrl == null) return;
    int currentRequestId = ++_audioRequestId;
    videoController.stopAndReset();
    await audioPlayerEx.stop();
    if (!mounted || currentRequestId != _audioRequestId) return;
    final playSpeed = QuizPlayConfig.of(context).playSpeed;
    _clearAllAudioHighlight();
    isPlaying = true;
    if (mounted) setState(() {});
    audioPlayerEx
        .playFileOrNetSync(
      filePath: stem?.audioFileUrl,
      url: stem?.audioUrl,
      playbackRate: playSpeed,
    )
        .then((_) {
      if (currentRequestId != _audioRequestId) return;
      _clearAllAudioHighlight();
      if (mounted) setState(() {});
    }).catchError((e) {
      if (currentRequestId != _audioRequestId) return;
      _clearAllAudioHighlight();
      if (mounted) setState(() {});
    });
  }

  /// 播放指定选项音频，并驱动该选项的字幕高亮。
  Future<void> _playOptionAudio(_SentencePairForkOptionData option) async {
    if (!mounted) return;
    if (isDemo) return;
    if (!_canPlayOptionAudio(option)) return;
    int optionIndex = optionList.indexOf(option);
    if (optionIndex < 0) return;
    int currentRequestId = ++_audioRequestId;
    videoController.stopAndReset();
    await audioPlayerEx.stop();
    if (!mounted || currentRequestId != _audioRequestId) return;
    final playSpeed = QuizPlayConfig.of(context).playSpeed;
    _clearAllAudioHighlight();
    currentPlayingOptionIndex = optionIndex;
    option.isPlaying = true;
    if (mounted) setState(() {});
    try {
      await audioPlayerEx.playFileOrNetSync(
        filePath: option.option?.audioFileUrl,
        url: option.option?.audioUrl,
        playbackRate: playSpeed,
      );
    } catch (_) {
      // 这里保持静默即可，最终统一回收播放态。
    } finally {
      if (currentRequestId == _audioRequestId) {
        _clearAllAudioHighlight();
        if (mounted) setState(() {});
      }
    }
  }

  /// 选择选项
  Future<void> selectOption(_SentencePairForkOptionData option) async {
    if (option.isSelected) return;
    if (isSelecting) return;
    isSelecting = true;
    option.isSelected = true;
    if (mounted) setState(() {});

    logStep.endTime = DateTime.now();
    logStep.trigger = QuizLogTrigger.click;

    if (option.isCorrect) {
      option.selectedOrder = selectedOrderSeed++;
      logStep.details = QuizLogStepDetails(
        target: option.option?.text ?? '',
        match: option.option?.text ?? '',
      );

      // 正确
      AssetAudioUtils.playBingo(isPlay: !isDemo);
    } else {
      logStep.details = QuizLogStepDetails(
        target: getCorrectAnsweData()?.option?.text ?? '',
        match: option.option?.text ?? '',
      );

      errorCount++;
      if (mounted) widget.listener?.onErrorCount?.call(errorCount);

      // 错误
      _triggerErrorShake(option);
      await AssetAudioUtils.playErr(isPlay: !isDemo);
      option.isSelected = false;
      option.selectedOrder = null;
      if (mounted) setState(() {});
    }

    logModel.steps.add(logStep.copyWith());
    if (mounted) widget.listener?.onStep?.call(logModel);
    logStep.startTime = DateTime.now();

    // 是否全部答题完成
    getAllComplete();
    if (isAllComplete) {
      // 全部答题完成
      logModel.endTime = DateTime.now();
      widget.listener?.onLogMidwayReport?.call(logModel);

      return;
    }

    isSelecting = false;
    if (mounted) setState(() {});
  }

  /// 触发错误选项抖动，并在短时间后自动复位。
  void _triggerErrorShake(_SentencePairForkOptionData option) {
    option.isShaking = true;
    _errorShakeResetTimer?.cancel();
    if (mounted) setState(() {});
    _errorShakeResetTimer = Timer(const Duration(milliseconds: 320), () {
      option.isShaking = false;
      if (mounted) setState(() {});
    });
  }

  /// 获取正确答案
  _SentencePairForkOptionData? getCorrectAnsweData() {
    for (_SentencePairForkOptionData item in optionList) {
      if (item.isCorrect && !item.isSelected) {
        return item;
      }
    }
    return null;
  }

  /// 是否全部答题完成
  bool getAllComplete() {
    bool isAll = true;
    for (_SentencePairForkOptionData item in optionList) {
      if (!item.isSelected && item.isCorrect) {
        isAll = false;
        break;
      }
    }
    isAllComplete = isAll;
    if (mounted) setState(() {});
    return isAll;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.data == null) return Container();
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: _buildBodyWidget(),
      floatingActionButton: _buildFlotButtonWidget(),
    );
  }

  Widget _buildBodyWidget() {
    /// 当前题干是否需要展示图片或视频媒资区。
    bool showStemMedia = quizModelConfig?.stemIsText != true;
    if (MediaQuery.of(context).orientation == Orientation.landscape) {
      return Container(
        height: double.infinity,
        width: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: 115.wMin),
        child: Row(
          spacing: 30.wMin,
          children: [
            if (showStemMedia) _buildImageWidget(),
            Expanded(child: _buildContentWidget()),
          ],
        ),
      );
    }

    return Container(
      height: double.infinity,
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: 115.wMin, horizontal: 90.wMin),
      child: Column(
        spacing: 30.wMin,
        children: [
          if (showStemMedia) _buildImageWidget(),
          Expanded(child: _buildContentWidget()),
        ],
      ),
    );
  }

  Widget _buildFlotButtonWidget() {
    if (!isAllComplete) return const SizedBox();
    return QuizNextButtonWidget(
      testId: '${widget.data?.type ?? 'unknown'}_next_button',
      testLabel: '下一题',
      onTap: () {
        logModel.endTime = DateTime.now();
        logModel.isReport = false;
        widget.listener?.onFinish?.call(logModel);
      },
    );
  }

  Widget _buildImageWidget() {
    if (quizModelConfig?.stemIsText == true) {
      return const SizedBox.shrink();
    }
    if (quizModelConfig?.stemIsVideo == true ||
        quizModelConfig?.stemIsVideoText == true) {
      return TipsVideoWidget(
        posterPath: stem?.imageUrl ?? '',
        videoPath: stem?.video?.videoFileUrl ?? stem?.video?.videoUrl ?? "",
        // 这个题型的视频只能由用户手动点击触发，禁止自动播放。
        autoPlayOnce: false,
        autoPlayMuted: stem?.video?.isMute ?? false,
        glossList: stem?.gloss,
        isDemo: isDemo,
        width: 640.wMin,
        height: 640.wMin,
        startSeconds: stem?.video?.startSeconds,
        endSeconds: stem?.video?.endSeconds,
        lines: stem?.video?.lines,
        borderRadius: 24.wMin,
        ass: stem?.video?.chineseTranslateAss,
        enableInternalTapToPlay: true,
        controller: videoController,
        onWillPlay: () {
          audioPlayerEx.stop();
          _clearStemHighlight();
        },
      );
    }

    return TipsImageWidget(
      path: stem?.imageUrl ?? '',
      filePath: stem?.imageFileUrl,
      glossList: stem?.gloss,
      width: 640.wMin,
      height: 640.wMin,
      borderRadius: 24.wMin,
      showTrumpet: false,
      playing: false,
      testId: '${widget.data?.type ?? 'unknown'}_sentence_card',
      testLabel: stem?.text ?? '',
    );
  }

  Widget _buildContentWidget() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildContentTagWidget(),
        SizedBox(height: 16.wMin),
        _buildContentTextWidget(),
        _buildSelectedCorrectOptionsWidget(),
        SizedBox(height: 24.wMin),
        _buildOptionsWidget(),
      ],
    );
  }

  Widget _buildContentTagWidget() {
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;

    Color color = quizPlayStyle.cSurfaceWarning;
    if (quizModelConfig?.inputModeEnum == QuizInputModeEnum.MULTI) {
      color = quizPlayStyle.cSurfaceBrand;
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.wMin, vertical: 4.wMin),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(99),
        color: color.withValues(alpha: 0.2),
        border: Border.all(color: color.withValues(alpha: 0.2), width: 1.wMin),
      ),
      child: Text(
        quizModelConfig?.inputModeEnum.label ?? "",
        style: TextStyle(
          fontSize: 24.wMin,
          fontWeight: FontWeight.w500,
          color: color,
        ),
      ),
    );
  }

  Widget _buildContentTextWidget() {
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;

    TextStyle textStyle = TextStyle(
      fontSize: 56.wMin,
      fontWeight: FontWeight.w700,
      color: quizPlayStyle.cTextPrimary,
    );

    if (stemSubtitles.isEmpty) {
      return Text.rich(TextSpan(
        style: textStyle,
        children: [
          TextSpan(
            text: stem?.text ?? '',
            style: textStyle,
          ),
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: _buildContentTextPlayIconWidget(),
          ),
        ],
      ));
    }

    List<InlineSpan> children = [];
    for (var element in stemSubtitles) {
      children.add(TextSpan(text: element.leftSpace, style: textStyle));
      children.add(TextSpan(
        text: element.text,
        style: TextStyle(
          backgroundColor: quizPlayStyle.cTextBrand.withValues(
            alpha: element.isRead ? 0.8 : 0,
          ),
        ),
      ));
      children.add(TextSpan(text: element.rightSpace, style: textStyle));
    }

    children.add(WidgetSpan(
      alignment: PlaceholderAlignment.middle,
      child: _buildContentTextPlayIconWidget(),
    ));

    return Text.rich(TextSpan(
      style: textStyle,
      children: children,
    ));
  }

  Widget _buildContentTextPlayIconWidget() {
    if (quizModelConfig?.isStemAudioPermitted != true) {
      return const SizedBox.shrink();
    }
    return Container(
      margin: EdgeInsets.only(left: 16.wMin),
      child: PlayIconButton(
        playing: isPlaying,
        testId: '${widget.data?.type ?? 'unknown'}_play_audio_button',
        testLabel: stem?.text ?? '',
        onTap: () {
          playStemAudio();
        },
      ),
    );
  }

  /// 答对的选项列表
  Widget _buildSelectedCorrectOptionsWidget() {
    List<_SentencePairForkOptionData> correctList = [];
    for (_SentencePairForkOptionData item in optionList) {
      if (item.isCorrect && item.isSelected) {
        correctList.add(item);
      }
    }
    correctList.sort((a, b) =>
        (a.selectedOrder ?? 1 << 30).compareTo(b.selectedOrder ?? 1 << 30));
    if (correctList.isEmpty) {
      return Container(
        margin: EdgeInsets.only(top: 16.wMin),
        constraints: BoxConstraints(
          minHeight: 80.wMin,
        ),
      );
    }
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
    return Container(
      margin: EdgeInsets.only(top: 16.wMin),
      constraints: BoxConstraints(
        minHeight: 80.wMin,
      ),
      child: Wrap(
        spacing: 16.wMin,
        runSpacing: 10.wMin,
        children: List.generate(correctList.length, (index) {
          return Container(
            padding:
                EdgeInsets.symmetric(horizontal: 18.wMin, vertical: 10.wMin),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12.wMin),
              color: quizPlayStyle.cSurfaceSuccess.withValues(alpha: 0.12),
              border: Border.all(
                  color: quizPlayStyle.cSurfaceSuccess.withValues(alpha: 0.2),
                  width: 0.8.wMin),
            ),
            child: Text(
              correctList[index].option?.text ?? "",
              style: TextStyle(
                fontSize: 28.wMin,
                fontWeight: FontWeight.w500,
                color: quizPlayStyle.cTextPrimary,
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildOptionsWidget() {
    return LayoutBuilder(
      builder: (context, constraints) {
        double width = constraints.maxWidth / 2 - 24.wMin;
        double maxHeight = _getMaxOptionHeight(width);
        return Wrap(
          spacing: 24.wMin,
          runSpacing: 24.wMin,
          children: List.generate(optionList.length, (index) {
            return SizedBox(
              width: width,
              height: maxHeight,
              child: _buildOptionItemWidget(optionList[index], index),
            );
          }),
        );
      },
    );
  }

  /// 获取选项中的最高的高度
  double _getMaxOptionHeight(double itemWidth) {
    double maxHeight = 0;
    double horizontalPadding = 24.wMin * 2;
    double verticalPadding = 24.wMin * 2;
    double iconWidth = 40.wMin;
    double iconSpacing = 24.wMin;
    double playButtonWidth = 72.wMin;
    double safeHeight = 8.wMin;
    TextStyle textStyle = _getOptionTextStyle();
    TextDirection textDirection =
        Directionality.maybeOf(context) ?? TextDirection.ltr;
    TextScaler textScaler = MediaQuery.textScalerOf(context);

    for (int i = 0; i < optionList.length; i++) {
      String text = optionList[i].option?.text ?? '';
      bool showOptionAudioPlayButton =
          _canShowOptionAudioPlayButton(optionList[i]);
      double textMaxWidth = math.max(
        0,
        itemWidth -
            horizontalPadding -
            iconWidth -
            iconSpacing -
            (showOptionAudioPlayButton ? playButtonWidth : 0),
      );
      TextPainter textPainter = TextPainter(
        text: TextSpan(text: text, style: textStyle),
        textDirection: textDirection,
        textScaler: textScaler,
      )..layout(maxWidth: textMaxWidth);
      double contentHeight = math.max(
        textPainter.height.ceilToDouble(),
        showOptionAudioPlayButton ? 56.wMin : iconWidth,
      );
      double itemHeight = contentHeight + verticalPadding + safeHeight;
      if (itemHeight > maxHeight) {
        maxHeight = itemHeight;
      }
    }
    return maxHeight;
  }

  /// 当前选项是否存在可播放的音频资源。
  bool _hasOptionAudioSource(_SentencePairForkOptionData option) {
    return (option.option?.audioFileUrl?.trim().isNotEmpty ?? false) ||
        (option.option?.audioUrl?.trim().isNotEmpty ?? false);
  }

  /// 当前选项是否允许展示音频播放按钮。
  bool _canShowOptionAudioPlayButton(_SentencePairForkOptionData option) {
    return quizModelConfig?.isOptionAudioPermitted == true &&
        _hasOptionAudioSource(option);
  }

  /// 当前选项是否允许触发音频播放。
  bool _canPlayOptionAudio(_SentencePairForkOptionData option) {
    return _canShowOptionAudioPlayButton(option);
  }

  /// 构建选项文本与句尾播放按钮的行内节点。
  List<InlineSpan> _buildOptionTextSpans(_SentencePairForkOptionData option) {
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
    TextStyle textStyle =
        _getOptionTextStyle().copyWith(color: quizPlayStyle.cTextPrimary);
    List<InlineSpan> children = [];
    if (option.subtitles.isEmpty) {
      children.add(TextSpan(text: option.option?.text ?? '', style: textStyle));
    } else {
      for (AssSubtitle element in option.subtitles) {
        children.add(TextSpan(text: element.leftSpace, style: textStyle));
        children.add(TextSpan(
          text: element.text,
          style: textStyle.copyWith(
            backgroundColor: quizPlayStyle.cTextBrand.withValues(
              alpha: element.isRead ? 0.8 : 0,
            ),
          ),
        ));
        children.add(TextSpan(text: element.rightSpace, style: textStyle));
      }
    }

    if (_canShowOptionAudioPlayButton(option)) {
      children.add(WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: Container(
          margin: EdgeInsets.only(left: 10.wMin),
          child: PlayIconButton(
            playing: option.isPlaying,
            size: 48.wMin,
            testId:
                '${widget.data?.type ?? 'unknown'}_option_play_audio_button',
            testLabel: option.option?.text ?? '',
            onTap: () {
              _playOptionAudio(option);
            },
          ),
        ),
      ));
    }
    return children;
  }

  Widget _buildOptionItemWidget(_SentencePairForkOptionData option, int index) {
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;

    String uncheckImage = "assets/images/icon_unradio.png";
    String checkImage = "assets/images/icon_radio.png";
    if (quizModelConfig?.inputModeEnum == QuizInputModeEnum.MULTI) {
      uncheckImage = "assets/images/icon_uncheck.png";
      checkImage = "assets/images/icon_check.png";
    }

    Color? checkColor = quizPlayStyle.cTextSecondary;

    Color color = quizPlayStyle.cSurfaceLayerBase;
    if (option.isSelected && option.isCorrect) {
      color = quizPlayStyle.cSurfaceSuccess;
      checkColor = null;
    } else if (option.isSelected && !option.isCorrect) {
      color = quizPlayStyle.cSurfaceError;
      checkColor = quizPlayStyle.cSurfaceError;
    }

    return TestBoxWidget(
      id: '${widget.data?.type ?? 'unknown'}_option_$index',
      label: option.option?.text ?? '',
      child: ErrShakeWidget(
        shakeOffset: 5,
        scaleOneTime: false,
        shakeCount: 3,
        showAnimation: true,
        shakeDuration: const Duration(milliseconds: 300),
        shake: option.isShaking,
        scale: false,
        child: GestureDetector(
          onTap: () {
            selectOption(option);
          },
          child: Container(
            padding: EdgeInsets.all(24.wMin),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12.wMin),
              color: !option.isSelected
                  ? quizPlayStyle.cSurfaceLayerBase
                  : color.withValues(alpha: 0.12),
              border: Border.all(
                color: !option.isSelected
                    ? quizPlayStyle.cBorderThin
                    : color.withValues(alpha: 0.3),
                width: 1.wMin,
              ),
            ),
            child: Row(
              children: [
                Image.asset(
                  !option.isSelected || !option.isCorrect
                      ? uncheckImage
                      : checkImage,
                  package: "quiz_play",
                  width: 40.wMin,
                  color: checkColor,
                ),
                SizedBox(width: 24.wMin),
                Expanded(
                  child: Text.rich(
                    TextSpan(children: _buildOptionTextSpans(option)),
                    maxLines: null,
                    softWrap: true,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  TextStyle _getOptionTextStyle() {
    return TextStyle(
        fontSize: 40.wMin, fontWeight: FontWeight.w500, height: 1.2);
  }
}

class _SentencePairForkOptionData {
  QuizModelOptions? option;

  /// 选项文本对应的卡拉 OK 字幕。
  List<AssSubtitle> subtitles;

  /// 是否是正确答案
  bool isCorrect;

  /// 是否选择
  bool isSelected = false;

  /// 被正确选中的先后顺序，值越小越早
  int? selectedOrder;

  /// 当前选项是否正在执行错误抖动。
  bool isShaking = false;

  /// 当前选项是否正在播放音频。
  bool isPlaying = false;

  _SentencePairForkOptionData({
    this.option,
    this.subtitles = const [],
    this.isCorrect = false,
  });
}
