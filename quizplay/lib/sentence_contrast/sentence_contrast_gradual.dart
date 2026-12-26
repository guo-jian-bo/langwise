import 'dart:async';

import 'package:audio_player_ex/audio_player_ex.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:quiz_play/models/quiz_play_style.dart';
import 'package:quiz_play/utils/date_format_util.dart';
import 'package:ui_essentials/ui_essentials.dart';

import '../component/errShakeWidget.dart';
import '../component/play_icon_button.dart';
import '../models/quiz_operation_steps_model.dart';
import '../quiz_play.dart';
import '../utils/config.dart';
import '../utils/karaoke_subtitles_utils.dart';
import '../utils/language_text_utils.dart';
import '../utils/singleton_play_file_or_net.dart';
import '../utils/utils.dart';

class SentenceContrastGradual extends StatefulWidget {
  final QuizModel? data;
  final QuizPlayListener? listener;

  /// 句子对照(递进连续)
  const SentenceContrastGradual({super.key, this.data, this.listener});

  @override
  State<SentenceContrastGradual> createState() =>
      _SentenceContrastGradualState();
}

class _SentenceContrastGradualState extends State<SentenceContrastGradual> {
  /// 日志
  QuizLogModel logModel = QuizLogModel();
  QuizLogStepModel logStep = QuizLogStepModel();

  /// 错误次数
  int errorCount = 0;

  AudioPlayerEx audioPlayerEx =
      AudioPlayerEx(businessKey: QuizAudioErrorMonitor.instance.businessKey);
  StreamSubscription<QuizStateType>? stateController;
  bool isDemo = true;

  QuizModelConfig? quizModelConfig;

  /// 句子列表
  List<_GradualSentenceData> sentenceList = [];

  /// 组合选项列表
  List<_GradualOptionData> optionList = [];

  /// 是否全部完成
  bool isAllComplete = false;

  /// 是否已触发完成回调
  bool hasNotifiedFinish = false;

  /// 当前是否正在播放答对提示音；这段时间内视频区保留展示但禁止点击。
  bool isPlayingBingoFeedback = false;

  /// 递进箭头绘制层的 key，用于计算图片中心点相对位置。
  final GlobalKey _stemsArrowPaintKey = GlobalKey();

  /// 当前帧是否已经安排过箭头中心点测量，避免重复注册回调。
  bool _hasScheduledArrowCenterMeasure = false;

  /// 递进箭头应当落在的纵向中心点。
  double? _stemArrowCenterY;

  /// 错误题干抖动复位定时器。
  Timer? _errorShakeResetTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      isDemo = QuizPlayConfig.of(context).isDemo;
      stateListener();
      initData();
      _listenPlayAudio();
    });
  }

  @override
  void dispose() {
    try {
      _errorShakeResetTimer?.cancel();
      stateController?.cancel();
      audioPlayerEx.dispose();
    } catch (_) {}
    super.dispose();
  }

  void stateListener() {
    if (isDemo) return;
    if (!mounted) return;
    stateController = QuizPlayConfig.of(context)
        .stateController
        ?.stream
        .listen((state) async {
      if (state == QuizStateType.pauseAllState) {
        if (mounted) setState(() {});
        await _stopStemAudio();
        await _stopAllStemVideos();
      }
    });
  }

  /// 监听播放音频
  void _listenPlayAudio() {
    if (!mounted) return;
    if (isDemo) return;
    audioPlayerEx.onPositionChanged.listen((duration) {
      if (audioPlayerEx.isPlaying) {
        _updateStemHighlight(duration);
      }
    });
  }

  /// 根据播放进度更新当前句子的题干高亮
  void _updateStemHighlight(Duration duration) {
    if (sentenceList.isEmpty) return;
    int mill = duration.inMilliseconds;
    for (var element in sentenceList) {
      if (!element.isAudioPlaying) continue;
      List<_GradualSentenceWordData> senAss = element.words;
      if (senAss.isEmpty) continue;
      for (int i = 0; i < senAss.length; i++) {
        if (mill >= (senAss[i].ass?.startTime ?? 0) &&
            mill <= (senAss[i].ass?.endTime ?? 0)) {
          senAss[i].ass?.isRead = true;
        } else {
          senAss[i].ass?.isRead = false;
        }
      }
    }
    if (mounted) setState(() {});
  }

  /// 清空高亮
  void _clearStemHighlight() {
    for (var element in sentenceList) {
      element.isAudioPlaying = false;
      List<_GradualSentenceWordData> senAss = element.words;
      if (senAss.isEmpty) continue;
      for (int i = 0; i < senAss.length; i++) {
        senAss[i].ass?.isRead = false;
      }
    }
    if (mounted) setState(() {});
  }

  void initData() {
    if (widget.data == null) return;
    optionList = [];
    sentenceList = [];
    hasNotifiedFinish = false;
    isAllComplete = false;
    _stemArrowCenterY = null;
    quizModelConfig = widget.data?.config;
    List<QuizModelStems?> stems = widget.data!.stems ?? [];
    if (stems.isEmpty) return;

    List<QuizModelOptions?> options = widget.data!.options ?? [];
    List<TextOptionModel> optionTexts = [];
    Map<int, QuizModelOptions> optionMap = {};
    for (int i = 0; i < options.length; i++) {
      if (options[i] == null) continue;
      if ((options[i]?.positions ?? []).isEmpty) continue;
      QuizModelOptions currentOption = options[i]!;
      int position = currentOption.positions?.first ?? 0;
      optionTexts.add(TextOptionModel(position, currentOption.text ?? ""));
      optionMap[position] = currentOption;
    }

    for (int i = 0; i < stems.length; i++) {
      if (stems[i] == null) continue;
      String cententText = stems[i]!.text ?? "";
      if (cententText.isEmpty) continue;
      List<AssSubtitle> assSubtitles =
          KaraokeSubtitlesUtils.parseKaraokeSubtitles(stems[i]!.textAss ?? "");
      List<AssBlankSubtitle> blanks = KaraokeSubtitlesUtils.convertAssToModel(
          cententText, assSubtitles,
          options: optionTexts);
      if (blanks.isEmpty) continue;

      List<_GradualSentenceWordData> words = [];
      List<int> correctAnswerPositions = [];

      for (int j = 0; j < blanks.length; j++) {
        QuizModelOptions? correctAnswer =
            getCorrectAnswer(blanks[j], optionMap);
        if (blanks[j].isCloze) {
          correctAnswerPositions.add(correctAnswer?.positions?.first ?? 0);
        }
        words.add(_GradualSentenceWordData(
          ass: blanks[j],
          correctAnswer: correctAnswer,
          sentenceIndex: i,
        ));
      }

      bool isVideo = quizModelConfig?.stemIsVideo == true ||
          quizModelConfig?.stemIsVideoText == true;

      sentenceList.add(_GradualSentenceData(
        stem: stems[i],
        words: words,
        key: GlobalKey(),
        imageKey: GlobalKey(),
        correctAnswerPositions: correctAnswerPositions,
        videoController: isVideo ? TipsVideoWidgetController() : null,
      ));
    }

    for (int i = 0; i < sentenceList.length; i++) {
      List<QuizModelOptions> answerOptions = getAnswerOptionsByPositions(
          sentenceList[i].correctAnswerPositions, optionMap);
      if (answerOptions.isEmpty) continue;
      optionList.add(_GradualOptionData(
        options: answerOptions,
        key: GlobalKey(),
        positions: List<int>.from(sentenceList[i].correctAnswerPositions),
      ));
    }

    optionList.shuffle();

    if (mounted) setState(() {});
  }

  /// 在布局完成后读取图片真实中心点，保证递进箭头始终与图片垂直居中。
  void _scheduleStemArrowCenterMeasurement() {
    if (quizModelConfig?.stemIsText == true) return;
    if (_hasScheduledArrowCenterMeasure) return;
    _hasScheduledArrowCenterMeasure = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _hasScheduledArrowCenterMeasure = false;
      if (!mounted) return;
      BuildContext? paintContext = _stemsArrowPaintKey.currentContext;
      if (paintContext == null) return;
      RenderObject? paintRenderObject = paintContext.findRenderObject();
      if (paintRenderObject is! RenderBox || !paintRenderObject.hasSize) return;

      RenderBox? imageRenderBox;
      for (final stem in sentenceList) {
        BuildContext? imageContext = stem.imageKey.currentContext;
        if (imageContext == null) continue;
        RenderObject? imageRenderObject = imageContext.findRenderObject();
        if (imageRenderObject is! RenderBox || !imageRenderObject.hasSize) {
          continue;
        }
        if (imageRenderObject.size.height <= 0) continue;
        imageRenderBox = imageRenderObject;
        break;
      }
      if (imageRenderBox == null) return;

      Offset imageTopLeft = imageRenderBox.localToGlobal(Offset.zero);
      Offset paintTopLeft = paintRenderObject.localToGlobal(Offset.zero);
      double nextArrowCenterY =
          imageTopLeft.dy - paintTopLeft.dy + imageRenderBox.size.height / 2;
      if (((_stemArrowCenterY ?? 0) - nextArrowCenterY).abs() < 0.5) return;
      setState(() {
        _stemArrowCenterY = nextArrowCenterY;
      });
    });
  }

  /// 获取正确答案
  QuizModelOptions? getCorrectAnswer(
      AssBlankSubtitle blank, Map<int, QuizModelOptions> optionMap) {
    if (!blank.isCloze) return null;
    String blankText = blank.text;
    if (blankText.isEmpty) return null;
    String numberStr = blankText.substring(2, blankText.length - 2);
    int? number = int.tryParse(numberStr);
    if (number == null) return null;
    return optionMap[number];
  }

  /// 按句子空位顺序获取组合答案
  List<QuizModelOptions> getAnswerOptionsByPositions(
      List<int> positions, Map<int, QuizModelOptions> optionMap) {
    List<QuizModelOptions> answerOptions = [];
    for (int i = 0; i < positions.length; i++) {
      QuizModelOptions? option = optionMap[positions[i]];
      if (option == null) continue;
      answerOptions.add(option);
    }
    return answerOptions;
  }

  /// 播放指定句子音频
  void playStemAudio(_GradualSentenceData sentence,
      {void Function()? onComplete}) async {
    if (!mounted) return;
    if (isDemo) return onComplete?.call();
    if (!canPlayStemAudio(sentence)) return;

    final playSpeed = QuizPlayConfig.of(context).playSpeed;
    await _stopAllStemVideos();
    await audioPlayerEx.stop();
    _clearStemHighlight();
    sentence.isAudioPlaying = true;
    if (mounted) setState(() {});

    audioPlayerEx
        .playFileOrNetSync(
      filePath: sentence.stem?.audioFileUrl,
      url: sentence.stem?.audioUrl,
      playbackRate: playSpeed,
    )
        .then((_) {
      sentence.isAudioPlaying = false;
      if (mounted) setState(() {});
      onComplete?.call();
    }).catchError((e) {
      sentence.isAudioPlaying = false;
      if (mounted) setState(() {});
      onComplete?.call();
    });
  }

  /// 停止当前题型中的句子音频，并清空字幕高亮。
  Future<void> _stopStemAudio() async {
    _clearStemHighlight();
    await audioPlayerEx.stop();
    if (mounted) setState(() {});
  }

  /// 停止当前题目中除目标句子外的其他视频播放。
  Future<void> _stopOtherStemVideos(
      _GradualSentenceData currentSentence) async {
    for (final element in sentenceList) {
      if (identical(element, currentSentence)) continue;
      await element.videoController?.stopAndReset();
    }
    if (mounted) setState(() {});
  }

  /// 停止当前题型中所有句子视频，并清空视频播放态。
  Future<void> _stopAllStemVideos() async {
    for (final element in sentenceList) {
      await element.videoController?.stopAndReset();
    }
    if (mounted) setState(() {});
  }

  /// 当前句子是否存在可用的题干音频资源。
  bool hasStemAudio(_GradualSentenceData sentence) {
    if (sentence.stem?.audioFileUrl?.isNotEmpty == true) return true;
    if (sentence.stem?.audioUrl?.isNotEmpty == true) return true;
    return false;
  }

  /// 当前句子是否允许播放题干音频
  bool canPlayStemAudio(_GradualSentenceData sentence) {
    if (quizModelConfig?.isStemAudioPermitted == false) return false;
    if (sentenceList.isEmpty) return false;
    if (sentence.hasUncompletedBlank) return false;
    if (!hasStemAudio(sentence)) return false;
    return true;
  }

  /// 当前句子的播放按钮是否允许点击；整题完成后统一禁用。
  bool canTapStemAudioButton(_GradualSentenceData sentence) {
    if (isAllComplete) return false;
    return canPlayStemAudio(sentence);
  }

  /// 句子填空完成后优先回放题干音频；若当前不可播放，则直接进入完成回调。
  void playCompletedStemAudio(_GradualSentenceData sentence,
      {void Function()? onComplete}) {
    if (!canPlayStemAudio(sentence)) {
      onComplete?.call();
      return;
    }
    playStemAudio(sentence, onComplete: onComplete);
  }

  /// 播放选项音频
  void playOptionAudio(_GradualOptionData option) async {
    if (!mounted) return;
    if (isDemo) return;
    if (quizModelConfig?.isOptionAudioPermitted == false) return;
    if (option.options.isEmpty) return;
    QuizModelOptions firstOption = option.options.first;
    if (firstOption.audioFileUrl == null && firstOption.audioUrl == null) {
      return;
    }
    if (!mounted) return;
    final playSpeed = QuizPlayConfig.of(context).playSpeed;

    SingletonPlayFileOrNet.playFileOrNet(
      filePath: firstOption.audioFileUrl,
      url: firstOption.audioUrl,
      playbackRate: playSpeed,
      isMain: false,
    ).catchError((e) {});
  }

  /// 清除进入范围的状态
  void cleanEnterStatus() {
    for (int i = 0; i < sentenceList.length; i++) {
      if (sentenceList[i].isComplete) continue;
      sentenceList[i].isTouched = false;
    }
    if (mounted) setState(() {});
  }

  /// 获取选项匹配到的句子
  _GradualSentenceData? getMatchedSentence(_GradualOptionData option) {
    RenderBox? dataRen =
        option.key?.currentContext?.findRenderObject() as RenderBox?;
    if (dataRen == null) return null;
    final dataRenRect = (option.dragOffset ?? Offset.zero) & dataRen.size;

    for (int i = 0; i < sentenceList.length; i++) {
      if (sentenceList[i].isComplete) continue;
      bool isTextMatched = _isDragTargetOverlapped(
          dataRen: dataRen,
          dataRenRect: dataRenRect,
          targetKey: sentenceList[i].key);
      bool isImageMatched = _isDragTargetOverlapped(
          dataRen: dataRen,
          dataRenRect: dataRenRect,
          targetKey: sentenceList[i].imageKey);
      if (isTextMatched || isImageMatched) {
        return sentenceList[i];
      }
    }

    return null;
  }

  /// 判断拖拽选项是否与目标区域发生重叠
  bool _isDragTargetOverlapped(
      {required RenderBox dataRen,
      required Rect dataRenRect,
      required GlobalKey targetKey}) {
    RenderBox? targetRen =
        targetKey.currentContext?.findRenderObject() as RenderBox?;
    if (targetRen == null) return false;
    final targetOffsetInDataRen = dataRen.globalToLocal(
      targetRen.localToGlobal(Offset.zero),
    );
    final targetRect = targetOffsetInDataRen & targetRen.size;
    return dataRenRect.overlaps(targetRect);
  }

  /// 根据正确答案位置获取组合选项
  _GradualOptionData? getOptionByCorrectAnswers(
      List<int> correctAnswerPositions) {
    for (int i = 0; i < optionList.length; i++) {
      if (listEquals(optionList[i].positions, correctAnswerPositions)) {
        return optionList[i];
      }
    }
    return null;
  }

  /// 开始拖动选项
  void _startDragOption(_GradualOptionData option, DragStartDetails details) {
    if (option.isSelected) return;
    option.dragOffset = Offset.zero;
    if (mounted) setState(() {});

    logStep.startTime = DateTime.now();
    logStep.trigger = QuizLogTrigger.drag;
    logStep.details = QuizLogStepDetails(
      target: option.displayText,
    );

    playOptionAudio(option);
  }

  /// 拖动选项
  void _dragOption(_GradualOptionData option, DragUpdateDetails details) {
    if (option.isSelected) return;

    option.dragOffset = (option.dragOffset ?? Offset.zero) + details.delta;

    cleanEnterStatus();
    if (mounted) setState(() {});
    _GradualSentenceData? matchedSentence = getMatchedSentence(option);
    if (matchedSentence == null) return;
    matchedSentence.isTouched = true;
    if (mounted) setState(() {});
  }

  /// 结束拖动选项
  Future<void> _endDragOption(
      _GradualOptionData option, DragEndDetails details) async {
    if (option.isSelected) return;

    _GradualSentenceData? matchedSentence = getMatchedSentence(option);
    if (matchedSentence == null) {
      option.dragOffset = null;
      if (mounted) setState(() {});
      return;
    }

    matchedSentence.isTouched = false;
    matchedSentence.isFilled = true;

    option.dragOffset = null;
    option.isSelected = true;
    if (mounted) setState(() {});

    _GradualOptionData? matchedOption =
        getOptionByCorrectAnswers(matchedSentence.correctAnswerPositions);
    if (matchedOption == null) return;

    logStep.details?.match = matchedOption.displayText;
    logStep.endTime = DateTime.now();
    logModel.steps.add(logStep.copyWith());
    if (mounted) widget.listener?.onStep?.call(logModel);

    // 判断答案
    if (listEquals(option.positions, matchedOption.positions)) {
      // 正确
      matchedSentence.isComplete = true;
      option.isCorrect = true;
      _checkAllComplete();
      bool shouldNotifyFinish = isAllComplete && !hasNotifiedFinish;

      if (mounted) setState(() {});
      isPlayingBingoFeedback = true;
      if (mounted) setState(() {});
      await AssetAudioUtils.playBingo(isPlay: !isDemo);
      isPlayingBingoFeedback = false;
      if (mounted) setState(() {});
      playCompletedStemAudio(
        matchedSentence,
        onComplete: () async {
          if (!shouldNotifyFinish || hasNotifiedFinish) return;
          await Future.delayed(Duration(milliseconds: 600));
          if (!mounted || hasNotifiedFinish) return;
          hasNotifiedFinish = true;
          // 全部答题完成
          logModel.endTime = DateTime.now();
          widget.listener?.onFinish?.call(logModel);
        },
      );
    } else {
      // 错误
      errorCount++;
      if (mounted) widget.listener?.onErrorCount?.call(errorCount);
      option.isCorrect = false;
      _triggerSentenceShake(matchedSentence);
      if (mounted) setState(() {});

      await AssetAudioUtils.playErr(isPlay: !isDemo);

      matchedSentence.isComplete = false;
      matchedSentence.isFilled = false;

      option.dragOffset = null;
      option.isSelected = false;
      option.isCorrect = true;

      if (mounted) setState(() {});
    }
  }

  /// 触发错误命中句子的整列抖动，并在短时间后自动复位。
  void _triggerSentenceShake(_GradualSentenceData sentence) {
    sentence.isShaking = true;
    _errorShakeResetTimer?.cancel();
    if (mounted) setState(() {});
    _errorShakeResetTimer = Timer(const Duration(milliseconds: 320), () {
      sentence.isShaking = false;
      if (mounted) setState(() {});
    });
  }

  /// 判断是否全部完成
  void _checkAllComplete() {
    bool allComplete = true;
    for (int i = 0; i < sentenceList.length; i++) {
      if (sentenceList[i].isComplete) continue;
      allComplete = false;
      break;
    }
    isAllComplete = allComplete;
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (widget.data == null) return Container();

    return SizedBox(
      width: double.infinity,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildStemsWidget(),
          _buildOptionsWidget(),
        ],
      ),
    );
  }

  Widget _buildStemsWidget() {
    Color arrowColor = Color(0xFFF97316).withValues(alpha: 0.55);
    double itemSpacing = 120.wMin;
    int itemCount = sentenceList.length > 3 ? 3 : sentenceList.length;

    double allSpacing = itemSpacing * (itemCount - 1);
    double mainWidth =
        MediaQuery.of(context).size.width - 180.wMin - allSpacing;
    double itemWidth = mainWidth / itemCount;
    double imageSize = 340.wMin;
    if (quizModelConfig?.stemIsText == true) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 90.wMin, vertical: 20.wMin),
        child: Row(
          spacing: itemSpacing,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: List.generate(sentenceList.length, (index) {
            return SizedBox(
              width: itemWidth,
              child: _buildStemItemWidget(sentenceList[index], index),
            );
          }),
        ),
      );
    }
    _scheduleStemArrowCenterMeasurement();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: 90.wMin, vertical: 20.wMin),
      child: CustomPaint(
        key: _stemsArrowPaintKey,
        painter: _GradualStemArrowPainter(
          itemCount: sentenceList.length,
          itemWidth: itemWidth,
          itemSpacing: itemSpacing,
          imageSize: imageSize,
          arrowCenterY: _stemArrowCenterY,
          color: arrowColor,
          strokeWidth: 5.wMin,
          arrowHeadWidth: 24.wMin,
          arrowHeadHeight: 18.wMin,
        ),
        child: Row(
          spacing: itemSpacing,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: List.generate(sentenceList.length, (index) {
            return SizedBox(
              width: itemWidth,
              child: _buildStemItemWidget(sentenceList[index], index),
            );
          }),
        ),
      ),
    );
  }

  Widget _buildStemItemWidget(_GradualSentenceData stem, int index) {
    return ErrShakeWidget(
      shakeOffset: 5,
      scaleOneTime: false,
      shakeCount: 3,
      showAnimation: true,
      shakeDuration: const Duration(milliseconds: 300),
      shake: stem.isShaking,
      scale: false,
      child: Column(
        spacing: 16.wMin,
        children: [
          if (stem.stem?.label != null) _buildTitleWidget(stem, index),
          if (quizModelConfig?.stemIsText != true)
            _buildStemItemImageWidget(stem),
          _buildStemItemTextWidget(stem),
        ],
      ),
    );
  }

  Widget _buildTitleWidget(_GradualSentenceData stem, int index) {
    List<QuizModelGloss?>? lable =
        LanguageTextUtils.getLearningLangText(context, stem.stem?.label);
    if (lable.isEmpty) return Container();

    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;

    return Text.rich(TextSpan(
      style: TextStyle(
        fontSize: 20.wMin,
        color: quizPlayStyle.cZhenxieColorPrimary,
        fontWeight: FontWeight.w500,
      ),
      children: [
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Container(
            margin: EdgeInsets.only(right: 8.wMin),
            padding: EdgeInsets.symmetric(horizontal: 12.wMin, vertical: 4.wMin),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(99),
              border: Border.all(
                color: quizPlayStyle.cZhenxieColorPrimary.withValues(alpha: 0.6),
                width: 1.wMin,
              ),
            ),
            child: Text(
              (index + 1).padLeft(2, '0'),
              style: TextStyle(
                fontSize: 16.wMin,
                color: quizPlayStyle.cZhenxieColorPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
        TextSpan(text: lable.first?.text ?? ''),
      ],
    ));
  }

  Widget _buildStemItemImageWidget(_GradualSentenceData stem) {
    /// 当前句子是否允许播放题干音频
    bool canPlayAudio = canTapStemAudioButton(stem);
    bool showPlayAudioButton = canPlayStemAudio(stem);
    if (quizModelConfig?.stemIsAudio == true ||
        quizModelConfig?.stemIsText == true) {
      return Container();
    }

    if (quizModelConfig?.stemIsVideo == true ||
        quizModelConfig?.stemIsVideoText == true) {
      return Container(
        key: stem.imageKey,
        child: IgnorePointer(
          ignoring: isPlayingBingoFeedback,
          child: TipsVideoWidget(
            key: ValueKey(
                '${stem.stem?.text ?? ''}_${stem.stem?.video?.videoFileUrl ?? stem.stem?.video?.videoUrl ?? ''}_${stem.stem?.video?.startSeconds}_${stem.stem?.video?.endSeconds}'),
            posterPath: stem.stem?.imageUrl ?? '',
            videoPath: stem.stem?.video?.videoFileUrl ??
                stem.stem?.video?.videoUrl ??
                "",
            autoPlayMuted: stem.stem?.video?.isMute ?? false,
            glossList: stem.stem?.gloss,
            isDemo: isDemo,
            width: 340.wMin,
            height: 340.wMin,
            borderRadius: 20.wMin,
            startSeconds: stem.stem?.video?.startSeconds,
            endSeconds: stem.stem?.video?.endSeconds,
            lines: stem.stem?.video?.lines,
            ass: stem.stem?.video?.chineseTranslateAss,
            enableInternalTapToPlay: !isAllComplete,
            showCenterPlayButton: !isAllComplete,
            showExpandButton: !isAllComplete,
            controller: stem.videoController,
            onWillPlay: () async {
              if (isAllComplete) return;
              await _stopStemAudio();
              await _stopOtherStemVideos(stem);
            },
          ),
        ),
      );
    }

    return Container(
      key: stem.imageKey,
      child: TipsImageWidget(
        path: stem.stem?.imageUrl ?? '',
        filePath: stem.stem?.imageFileUrl,
        glossList: stem.stem?.gloss,
        width: 340.wMin,
        height: 340.wMin,
        borderRadius: 20.wMin,
        showTrumpet: showPlayAudioButton,
        playing: stem.isAudioPlaying,
        onPlay: () {
          if (!canPlayAudio) return;
          playStemAudio(stem);
        },
      ),
    );
  }

  Widget _buildStemItemTextWidget(_GradualSentenceData stem) {
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;

    TextStyle textStyle = TextStyle(
      fontSize: 48.wMin,
      fontWeight: FontWeight.w600,
      color: quizPlayStyle.cTextPrimary,
    );

    /// 是否展示题干播放按钮
    bool showPlayButton =
        quizModelConfig?.isStemAudioPermitted == true && hasStemAudio(stem);

    /// 当前句子是否允许播放题干音频
    bool canPlayAudio = canTapStemAudioButton(stem);
    bool isPlayAudioButtonEnabledStyle = canPlayStemAudio(stem);
    List<InlineSpan> children = [];
    for (int index = 0; index < stem.words.length; index++) {
      _GradualSentenceWordData word = stem.words[index];
      children.add(TextSpan(text: word.ass?.leftSpace ?? "", style: textStyle));
      if (word.ass?.isCloze == true) {
        children.add(WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: _buildStemItemBlankWidget(stem, word),
        ));
      } else {
        children.add(TextSpan(
          text: word.ass?.text ?? "",
          style: textStyle.copyWith(
            backgroundColor: word.ass?.isRead == true
                ? quizPlayStyle.cTextBrand.withValues(alpha: 0.8)
                : Colors.transparent,
          ),
        ));
      }
      children
          .add(TextSpan(text: word.ass?.rightSpace ?? "", style: textStyle));
    }

    if (showPlayButton) {
      children.add(WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: _buildStemItemPlayIconWidget(
            stem: stem,
            canPlayAudio: canPlayAudio,
            isEnabledStyle: isPlayAudioButtonEnabledStyle),
      ));
    }

    return Container(
      key: stem.key,
      child: Text.rich(TextSpan(
        style: textStyle,
        children: children,
      )),
    );
  }

  /// 构建题干文本尾部的播放按钮
  Widget _buildStemItemPlayIconWidget(
      {required _GradualSentenceData stem,
      required bool canPlayAudio,
      required bool isEnabledStyle}) {
    return Container(
      margin: EdgeInsets.only(left: 16.wMin),
      child: Opacity(
        opacity: isEnabledStyle ? 1 : 0.5,
        child: PlayIconButton(
          playing: stem.isAudioPlaying,
          testId: '${widget.data?.type ?? 'unknown'}_play_audio_button',
          testLabel: stem.words
              .map((item) =>
                  '${item.ass?.leftSpace ?? ''}${item.ass?.text ?? ''}${item.ass?.rightSpace ?? ''}')
              .join()
              .trim(),
          onTap: canPlayAudio
              ? () {
                  playStemAudio(stem);
                }
              : null,
        ),
      ),
    );
  }

  Widget _buildStemItemBlankWidget(
      _GradualSentenceData sentence, _GradualSentenceWordData word) {
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;

    Color bgColor = Colors.transparent;
    Color borderColor = quizPlayStyle.cBorderDefault;

    if (sentence.isFilled && sentence.isComplete) {
      borderColor = quizPlayStyle.cSurfaceSuccess.withValues(alpha: 0.6);
      bgColor = quizPlayStyle.cSurfaceSuccess.withValues(alpha: 0.12);
    } else if (sentence.isFilled && !sentence.isComplete) {
      borderColor = quizPlayStyle.cSurfaceError.withValues(alpha: 0.6);
      bgColor = quizPlayStyle.cSurfaceError.withValues(alpha: 0.12);
    } else if (sentence.isTouched) {
      borderColor = quizPlayStyle.cSurfaceBrand;
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        TestBoxWidget(
          id: '${widget.data?.type ?? 'unknown'}_blank_slot_${word.sentenceIndex}',
          label: word.correctAnswer?.text ?? '',
          child: DottedBorder(
            borderType: BorderType.RRect,
            dashPattern: [
              4.wMin,
              sentence.isFilled && sentence.isComplete ? 0 : 2.wMin
            ],
            color: borderColor,
            strokeWidth: 1.5.wMin,
            padding: EdgeInsets.zero,
            radius: Radius.circular(10.wMin),
            child: Container(
              height: 68.wMin,
              padding: EdgeInsets.symmetric(horizontal: 10.wMin),
              alignment: Alignment.center,
              constraints: BoxConstraints(
                minWidth: 100.wMin,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10.wMin),
                color: bgColor,
              ),
              child: Opacity(
                opacity: sentence.isFilled && sentence.isComplete ? 1 : 0,
                child: Text(
                  sentence.isFilled && sentence.isComplete
                      ? word.correctAnswer?.text ?? ""
                      : "",
                  style: TextStyle(
                    fontSize: 48.wMin,
                    fontWeight: FontWeight.w600,
                    color: quizPlayStyle.cTextPrimary,
                    backgroundColor: word.ass?.isRead == true
                        ? quizPlayStyle.cTextBrand.withValues(alpha: 0.8)
                        : Colors.transparent,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOptionsWidget() {
    return Wrap(
      spacing: 24.wMin,
      runSpacing: 10.wMin,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: List.generate(optionList.length, (index) {
        _GradualOptionData option = optionList[index];
        return _buildOptionItemWidget(option, index);
      }),
    );
  }

  Widget _buildOptionItemWidget(_GradualOptionData option, int index) {
    return Stack(
      children: [
        Opacity(
          opacity: option.dragOffset != null ? 0.6 : 0,
          child: _buildOptionItemBodyWidget(option),
        ),
        TestBoxWidget(
          id: '${widget.data?.type ?? 'unknown'}_contrast_item_drag_$index',
          label: option.displayText,
          child: GestureDetector(
            onPanStart: (details) {
              _startDragOption(option, details);
            },
            onPanUpdate: (details) {
              _dragOption(option, details);
            },
            onPanEnd: (details) {
              _endDragOption(option, details);
            },
            key: option.key,
            child: Transform.translate(
              offset: option.dragOffset ?? Offset(0, 0),
              child: _buildOptionItemBodyWidget(option),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOptionItemBodyWidget(_GradualOptionData option) {
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;

    Color bgColor = quizPlayStyle.cSurfaceTertiary;
    Color borderColor = Colors.transparent;
    Color textColor = quizPlayStyle.cTextPrimary;
    if (option.isSelected && option.isCorrect) {
      bgColor = quizPlayStyle.cSurfaceSuccess.withValues(alpha: 0.12);
      borderColor = quizPlayStyle.cSurfaceSuccess.withValues(alpha: 0.2);
      textColor = quizPlayStyle.cTextPrimary.withValues(alpha: 0.6);
    } else if (option.isSelected && !option.isCorrect) {
      bgColor = quizPlayStyle.cSurfaceError.withValues(alpha: 0.12);
      borderColor = quizPlayStyle.cSurfaceError.withValues(alpha: 0.2);
      textColor = quizPlayStyle.cSurfaceError.withValues(alpha: 0.6);
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.wMin),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10.wMin),
        border: Border.all(
          color: borderColor,
          width: 1.5.wMin,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            option.displayText,
            style: TextStyle(
              fontSize: 48.wMin,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _GradualSentenceData {
  /// 原始题干数据
  QuizModelStems? stem;

  /// 题干拆解后的文本片段
  List<_GradualSentenceWordData> words;

  /// 句子文本区域 key，用于拖拽命中判断
  GlobalKey key;

  /// 句子图片区域 key，用于拖拽命中判断
  GlobalKey imageKey;

  /// 视频控制器
  TipsVideoWidgetController? videoController;

  /// 当前音频是否正在播放，只用于音频按钮状态与字幕高亮。
  bool isAudioPlaying = false;

  /// 当前句子是否被拖拽选项触碰
  bool isTouched = false;

  /// 当前句子是否已完成匹配
  bool isComplete = false;

  /// 当前整列题干是否正在执行错误抖动。
  bool isShaking = false;

  /// 当前句子是否已放入组合选项
  bool isFilled = false;

  /// 当前句子对应的正确答案位置列表
  List<int> correctAnswerPositions;

  /// 是否仍有未完成填空
  bool get hasUncompletedBlank =>
      !isComplete && words.any((element) => element.isBlank);

  _GradualSentenceData({
    this.stem,
    required this.words,
    required this.key,
    required this.imageKey,
    required this.correctAnswerPositions,
    this.videoController,
  });
}

class _GradualSentenceWordData {
  /// 每个组的单词或短语
  AssBlankSubtitle? ass;

  /// 所属句子的下标
  int sentenceIndex;

  /// 正确答案
  QuizModelOptions? correctAnswer;

  /// 是否是填空选项
  bool get isBlank => ass?.isCloze == true;

  _GradualSentenceWordData({
    this.ass,
    this.correctAnswer,
    required this.sentenceIndex,
  });
}

class _GradualOptionData {
  /// 组合选项中的多个答案
  List<QuizModelOptions> options;

  /// 选项 key，用于拖拽命中判断
  GlobalKey? key;

  /// 当前句子对应的答案位置，顺序与题干空位一致
  List<int> positions;

  /// 拖动偏移量
  Offset? dragOffset;

  /// 是否已经选择
  bool isSelected = false;

  /// 是否正确
  bool isCorrect = true;

  /// 组合选项展示文本
  String get displayText =>
      options.map((e) => e.text ?? '').where((e) => e.isNotEmpty).join('...');

  _GradualOptionData({
    this.options = const [],
    this.key,
    required this.positions,
  });
}

class _GradualStemArrowPainter extends CustomPainter {
  final int itemCount;
  final double itemWidth;
  final double itemSpacing;
  final double imageSize;
  final double? arrowCenterY;
  final Color color;
  final double strokeWidth;
  final double arrowHeadWidth;
  final double arrowHeadHeight;

  const _GradualStemArrowPainter({
    required this.itemCount,
    required this.itemWidth,
    required this.itemSpacing,
    required this.imageSize,
    required this.arrowCenterY,
    required this.color,
    required this.strokeWidth,
    required this.arrowHeadWidth,
    required this.arrowHeadHeight,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (itemCount <= 1) return;
    if (arrowCenterY == null) return;

    double imageHorizontalInset = (itemWidth - imageSize) / 2;
    Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    for (int index = 0; index < itemCount - 1; index++) {
      double currentItemLeft = index * (itemWidth + itemSpacing);
      double nextItemLeft = currentItemLeft + itemWidth + itemSpacing;
      double arrowStartX =
          currentItemLeft + imageHorizontalInset + imageSize + 32.wMin;
      double arrowEndX = nextItemLeft + imageHorizontalInset - 32.wMin;
      if (arrowEndX <= arrowStartX) continue;

      double shaftEndX = arrowEndX - arrowHeadWidth;
      Path path = Path()
        ..moveTo(arrowStartX, arrowCenterY!)
        ..lineTo(shaftEndX + 20.wMin, arrowCenterY!)
        ..moveTo(shaftEndX, arrowCenterY! - arrowHeadHeight)
        ..lineTo(arrowEndX, arrowCenterY!)
        ..lineTo(shaftEndX, arrowCenterY! + arrowHeadHeight);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _GradualStemArrowPainter oldDelegate) {
    return oldDelegate.itemCount != itemCount ||
        oldDelegate.itemWidth != itemWidth ||
        oldDelegate.itemSpacing != itemSpacing ||
        oldDelegate.imageSize != imageSize ||
        oldDelegate.arrowCenterY != arrowCenterY ||
        oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.arrowHeadWidth != arrowHeadWidth ||
        oldDelegate.arrowHeadHeight != arrowHeadHeight;
  }
}
