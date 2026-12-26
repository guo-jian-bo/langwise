import 'dart:async';

import 'package:audio_player_ex/audio_player_ex.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:quiz_play/utils/config.dart';
import 'package:ui_essentials/ui_essentials.dart';

import '../component/errShakeWidget.dart';
import '../component/play_icon_button.dart';
import '../component/quiz_next_button_widget.dart';
import '../models/quiz_operation_steps_model.dart';
import '../models/quiz_play_style.dart';
import '../quiz_play.dart';
import '../utils/karaoke_subtitles_utils.dart';
import '../utils/language_text_utils.dart';
import '../utils/singleton_play_file_or_net.dart';
import '../utils/utils.dart';

class SentenceContrastSynonym extends StatefulWidget {
  final QuizModel? data;
  final QuizPlayListener? listener;

  /// 句子对照（同义公用）
  const SentenceContrastSynonym({super.key, this.data, this.listener});

  @override
  State<SentenceContrastSynonym> createState() =>
      _SentenceContrastSynonymState();
}

class _SentenceContrastSynonymState extends State<SentenceContrastSynonym> {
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

  /// 选项
  List<_SentencePyramidOption> optionList = [];

  /// 解析之后的题干数据
  List<_SentencePyramidStem> stemList = [];

  /// 当前选中的题干下标
  int currentStemIndex = -1;

  /// 统一后的题干 item 宽度
  double? stemItemWidth;

  /// 是否全部完成
  bool isAllComplete = false;

  /// 当前是否正在播放答对提示音；这段时间内视频区保留展示但禁止点击。
  bool isPlayingBingoFeedback = false;

  /// 左侧图片/视频切换时的轻微放大状态。
  bool _isImageScaling = false;

  /// 错误句子抖动复位定时器。
  Timer? _errorShakeResetTimer;

  /// 左侧图片/视频缩放动画复位定时器。
  Timer? _imageScaleResetTimer;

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
      _imageScaleResetTimer?.cancel();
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

  void _updateStemHighlight(Duration duration) {
    if (stemList.isEmpty) return;
    int mill = duration.inMilliseconds;
    for (var element in stemList) {
      if (!element.isAudioPlaying) continue;
      List<_SentencePyramidStemAss> senAss = element.senAss ?? [];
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
    for (var element in stemList) {
      element.isAudioPlaying = false;
      List<_SentencePyramidStemAss> senAss = element.senAss ?? [];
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
    stemList = [];
    currentStemIndex = -1;
    isAllComplete = false;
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

      bool isVideo = quizModelConfig?.stemIsVideo == true ||
          quizModelConfig?.stemIsVideoText == true;

      List<_SentencePyramidStemAss> senAss = [];
      List<int> correctAnswerPositions = [];
      for (int groupIndex = 0; groupIndex < blanks.length; groupIndex++) {
        AssBlankSubtitle group = blanks[groupIndex];
        QuizModelOptions? correctAnswer = getCorrectAnswer(group, optionMap);
        if (group.isCloze) {
          correctAnswerPositions.add(correctAnswer?.positions?.first ?? 0);
        }

        senAss.add(_SentencePyramidStemAss(
          ass: group,
          position: correctAnswer?.positions?.first ?? 0,
          isBlank: group.isCloze,
          correctAnswer: correctAnswer,
        ));
      }

      stemList.add(_SentencePyramidStem(
        key: GlobalKey(),
        stem: stems[i],
        correctAnswerPositions: correctAnswerPositions,
        videoController: isVideo ? TipsVideoWidgetController() : null,
        senAss: senAss,
      ));
    }

    for (int i = 0; i < stemList.length; i++) {
      List<QuizModelOptions> options = getAnswerOptionsByPositions(
          stemList[i].correctAnswerPositions, optionMap);
      if (options.isEmpty) continue;
      optionList.add(_SentencePyramidOption(
        options: options,
        key: GlobalKey(),
        positions: List<int>.from(stemList[i].correctAnswerPositions),
      ));
    }

    optionList.shuffle();

    if (mounted) setState(() {});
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

  /// 按照题干空位顺序获取组合答案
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

  /// 更新当前选中的题干下标，用于同步左侧图片/视频展示。
  void _updateCurrentStemIndex(int index,
      {bool shouldAnimate = true, bool shouldStopMedia = true}) {
    if (index < 0 || index >= stemList.length) return;
    if (currentStemIndex == index) return;
    currentStemIndex = index;
    if (shouldStopMedia) {
      unawaited(_stopStemAudio());
      unawaited(_stopAllStemVideos());
    }
    if (shouldAnimate) {
      _triggerImageScaleAnimation();
    }
    if (mounted) setState(() {});
  }

  /// 触发左侧图片/视频切换时的轻微放大动画。
  void _triggerImageScaleAnimation() {
    _imageScaleResetTimer?.cancel();
    _isImageScaling = true;
    _imageScaleResetTimer = Timer(const Duration(milliseconds: 180), () {
      _isImageScaling = false;
      if (mounted) setState(() {});
    });
  }

  /// 根据题干对象更新当前选中的题干下标。
  void _selectCurrentStem(_SentencePyramidStem stem,
      {bool shouldAnimate = true, bool shouldStopMedia = true}) {
    if (!stem.isComplete) return;
    int index = stemList.indexOf(stem);
    if (index < 0) return;
    _updateCurrentStemIndex(index,
        shouldAnimate: shouldAnimate, shouldStopMedia: shouldStopMedia);
  }

  /// 播放选项音频
  void playOptionAudio(_SentencePyramidOption option) async {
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
    for (int i = 0; i < stemList.length; i++) {
      if (stemList[i].isComplete) continue;

      stemList[i].isTouched = false;
    }
    if (mounted) setState(() {});
  }

  /// 获取选项匹配到的句子
  _SentencePyramidStem? getMatchedStem(_SentencePyramidOption option) {
    RenderBox? dataRen =
        option.key?.currentContext?.findRenderObject() as RenderBox?;
    if (dataRen == null) return null;
    final dataRenRect = (option.dragOffset ?? Offset.zero) & dataRen.size;

    for (int i = 0; i < stemList.length; i++) {
      if (stemList[i].isComplete) continue;
      RenderBox? itemRen =
          stemList[i].key?.currentContext?.findRenderObject() as RenderBox?;
      if (itemRen == null) continue;
      final itemRenOffsetInDataRen = dataRen.globalToLocal(
        itemRen.localToGlobal(Offset.zero),
      );
      final itemRenRect = itemRenOffsetInDataRen & itemRen.size;
      if (dataRenRect.overlaps(itemRenRect)) {
        return stemList[i];
      }
    }
    return null;
  }

  /// 播放指定句子音频
  void playStemAudio(_SentencePyramidStem sentence,
      {void Function()? onComplete}) async {
    if (!mounted) return;
    if (isDemo) return onComplete?.call();
    if (!canPlayStemAudio(sentence)) return onComplete?.call();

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
  Future<void> _stopOtherStemVideos(_SentencePyramidStem currentStem) async {
    for (final element in stemList) {
      if (identical(element, currentStem)) continue;
      await element.videoController?.stopAndReset();
    }
    if (mounted) setState(() {});
  }

  /// 停止当前题型中所有句子视频，并清空视频播放态。
  Future<void> _stopAllStemVideos() async {
    for (final element in stemList) {
      await element.videoController?.stopAndReset();
    }
    if (mounted) setState(() {});
  }

  /// 当前句子是否存在可用的题干音频资源。
  bool hasStemAudio(_SentencePyramidStem sentence) {
    if (sentence.stem?.audioFileUrl?.isNotEmpty == true) return true;
    if (sentence.stem?.audioUrl?.isNotEmpty == true) return true;
    return false;
  }

  /// 当前题干是否允许播放
  bool canPlayStemAudio(_SentencePyramidStem sentence) {
    if (quizModelConfig?.isStemAudioPermitted == false) return false;
    if (!sentence.isComplete) return false;
    if (!hasStemAudio(sentence)) return false;
    return true;
  }

  /// 句子填空完成后优先回放题干音频；若当前不可播放，则直接进入完成回调。
  void playCompletedStemAudio(_SentencePyramidStem sentence,
      {void Function()? onComplete}) {
    if (!canPlayStemAudio(sentence)) {
      onComplete?.call();
      return;
    }
    playStemAudio(sentence, onComplete: onComplete);
  }

  /// 根据正确答案位置获取选项
  _SentencePyramidOption? getOptionByCorrectAnswerPosition(int position) {
    for (int i = 0; i < optionList.length; i++) {
      if (optionList[i].positions.contains(position)) {
        return optionList[i];
      }
    }
    return null;
  }

  /// 开始拖动选项
  void _startDragOption(
      _SentencePyramidOption option, DragStartDetails details) {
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
  void _dragOption(_SentencePyramidOption option, DragUpdateDetails details) {
    if (option.isSelected) return;
    option.dragOffset = (option.dragOffset ?? Offset.zero) + details.delta;
    cleanEnterStatus();
    if (mounted) setState(() {});
    _SentencePyramidStem? matchedStem = getMatchedStem(option);
    if (matchedStem == null) return;
    matchedStem.isTouched = true;
    if (mounted) setState(() {});
  }

  /// 根据正确答案位置获取选项
  _SentencePyramidOption? getOptionByCorrectAnswers(
      List<int> correctAnswerPositions) {
    for (int i = 0; i < optionList.length; i++) {
      if (listEquals(optionList[i].positions, correctAnswerPositions)) {
        return optionList[i];
      }
    }
    return null;
  }

  /// 结束拖动选项
  Future<void> _endDragOption(
      _SentencePyramidOption option, DragEndDetails details) async {
    if (option.isSelected) return;

    _SentencePyramidStem? matchedStem = getMatchedStem(option);
    if (matchedStem == null) {
      option.dragOffset = null;
      if (mounted) setState(() {});
      return;
    }

    matchedStem.isTouched = false;
    matchedStem.isFilled = true;

    option.dragOffset = null;
    option.isSelected = true;
    if (mounted) setState(() {});

    List<int> correctAnswerPositions = matchedStem.correctAnswerPositions;
    _SentencePyramidOption? matchedOption =
        getOptionByCorrectAnswers(correctAnswerPositions);
    if (matchedOption == null) return;

    logStep.details?.match = matchedOption.displayText;
    logStep.endTime = DateTime.now();
    logModel.steps.add(logStep.copyWith());
    if (mounted) widget.listener?.onStep?.call(logModel);

    // 判断答案
    if (option.positions == matchedOption.positions) {
      // 正确
      option.isCorrect = true;
      matchedStem.isComplete = true;
      _selectCurrentStem(matchedStem, shouldStopMedia: false);
      if (mounted) setState(() {});
      isPlayingBingoFeedback = true;
      if (mounted) setState(() {});
      await AssetAudioUtils.playBingo(isPlay: !isDemo);
      isPlayingBingoFeedback = false;
      if (mounted) setState(() {});

      playCompletedStemAudio(
        matchedStem,
        onComplete: () async {
          _checkAllComplete();
          if (isAllComplete) {
            await Future.delayed(Duration(milliseconds: 200));
            if (!mounted) return;
            // 全部答题完成
            logModel.endTime = DateTime.now();
            widget.listener?.onLogMidwayReport?.call(logModel);
          }
        },
      );
    } else {
      // 错误
      errorCount++;
      if (mounted) widget.listener?.onErrorCount?.call(errorCount);
      option.isCorrect = false;
      _triggerStemShake(matchedStem);
      if (mounted) setState(() {});
      await AssetAudioUtils.playErr(isPlay: !isDemo);

      matchedStem.isComplete = false;
      matchedStem.isFilled = false;

      option.dragOffset = null;
      option.isSelected = false;
      option.isCorrect = true;

      if (mounted) setState(() {});
    }
  }

  /// 触发错误命中的整句抖动，并在短时间后自动复位。
  void _triggerStemShake(_SentencePyramidStem stem) {
    stem.isShaking = true;
    _errorShakeResetTimer?.cancel();
    if (mounted) setState(() {});
    _errorShakeResetTimer = Timer(const Duration(milliseconds: 320), () {
      stem.isShaking = false;
      if (mounted) setState(() {});
    });
  }

  /// 判断是否全部完成
  void _checkAllComplete() {
    bool allComplete = true;
    for (int i = 0; i < stemList.length; i++) {
      if (stemList[i].isComplete) continue;
      allComplete = false;
      break;
    }
    isAllComplete = allComplete;
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (widget.data == null) return Container();
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        height: double.infinity,
        width: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: 160.wMin),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              spacing: 16.wMin,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (quizModelConfig?.stemIsText != true) _buildImageWidget(),
                Expanded(
                  child: Column(
                    spacing: 24.wMin,
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: List.generate(stemList.length, (index) {
                      return _buildStemListWidget(stemList[index]);
                    }),
                  ),
                ),
              ],
            ),
            Row(
              spacing: 16.wMin,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (quizModelConfig?.stemIsText != true)
                  SizedBox(width: 468.wMin),
                Expanded(child: _buildOptionListWidget()),
              ],
            ),
          ],
        ),
      ),
      floatingActionButton: _buildFlotButtonWidget(),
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
    if (quizModelConfig?.stemIsText == true) return const SizedBox.shrink();
    if (stemList.isEmpty) return Container();
    if (currentStemIndex < 0 || currentStemIndex >= stemList.length) {
      return _buildEmptyMediaWidget();
    }
    _SentencePyramidStem stem = stemList[currentStemIndex];
    if (!stem.isComplete) {
      return _buildEmptyMediaWidget();
    }

    if (quizModelConfig?.stemIsVideo == true ||
        quizModelConfig?.stemIsVideoText == true) {
      return AnimatedScale(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        scale: _isImageScaling ? 1.04 : 1,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: IgnorePointer(
            ignoring: isPlayingBingoFeedback,
            child: TipsVideoWidget(
              key: ValueKey(
                  'synonym_video_${currentStemIndex}_${stem.stem?.video?.videoFileUrl ?? stem.stem?.video?.videoUrl ?? ''}'),
              posterPath: stem.stem?.imageUrl ?? '',
              videoPath: stem.stem?.video?.videoFileUrl ??
                  stem.stem?.video?.videoUrl ??
                  "",
              autoPlayMuted: stem.stem?.video?.isMute ?? false,
              glossList: stem.stem?.gloss,
              isDemo: isDemo,
              width: 468.wMin,
              height: 468.wMin,
              borderRadius: 20.wMin,
              startSeconds: stem.stem?.video?.startSeconds,
              endSeconds: stem.stem?.video?.endSeconds,
              lines: stem.stem?.video?.lines,
              ass: stem.stem?.video?.chineseTranslateAss,
              enableInternalTapToPlay: true,
              controller: stem.videoController,
              onWillPlay: () async {
                await _stopStemAudio();
                await _stopOtherStemVideos(stem);
              },
            ),
          ),
        ),
      );
    }

    return AnimatedScale(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      scale: _isImageScaling ? 1.04 : 1,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: TipsImageWidget(
          key: ValueKey(stem.stem?.imageUrl ?? ''),
          path: stem.stem?.imageUrl ?? '',
          filePath: stem.stem?.imageFileUrl,
          glossList: stem.stem?.gloss,
          width: 468.wMin,
          height: 468.wMin,
          borderRadius: 20.wMin,
          showTrumpet: false,
          playing: false,
          testId: '${widget.data?.type ?? 'unknown'}_sentence_card',
          testLabel: (stem.senAss ?? [])
              .map((item) =>
                  '${item.ass?.leftSpace ?? ''}${item.ass?.text ?? ''}${item.ass?.rightSpace ?? ''}')
              .join()
              .trim(),
        ),
      ),
    );
  }

  /// 构建左侧媒资区的初始空态，占位但不展示任何句子内容。
  Widget _buildEmptyMediaWidget() {
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
    return Container(
      width: 468.wMin,
      height: 468.wMin,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20.wMin),
        color: quizPlayStyle.cSurfaceLayerBase2,
        border: Border.all(
          color: quizPlayStyle.cBorderDefault,
          width: 2.wMin,
        ),
      ),
      child: Text(
        '请填写句子',
        style: TextStyle(
          fontSize: 28.wMin,
          fontWeight: FontWeight.w500,
          color: quizPlayStyle.cTextTertiary,
        ),
      ),
    );
  }

  Widget _buildStemListWidget(_SentencePyramidStem data) {
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
    List<_SentencePyramidStemAss> words = data.senAss ?? [];
    int index = stemList.indexOf(data);
    bool isSelected = currentStemIndex == index;
    bool canSelectStem = data.isComplete;

    Color bgColor = quizPlayStyle.cSurfaceLayerBase;
    Color borderColor = quizPlayStyle.cBorderSubtle;

    if (isSelected) {
      borderColor = quizPlayStyle.cSurfaceBrand.withValues(alpha: 0.3);
      bgColor = quizPlayStyle.cSurfaceBrand.withValues(alpha: 0.12);
    } else if (data.isFilled && data.isComplete) {
      borderColor = quizPlayStyle.cSurfaceSuccess.withValues(alpha: 0.3);
      bgColor = quizPlayStyle.cSurfaceSuccess.withValues(alpha: 0.12);
    } else if (data.isFilled && !data.isComplete) {
      borderColor = quizPlayStyle.cSurfaceError.withValues(alpha: 0.3);
      bgColor = quizPlayStyle.cSurfaceError.withValues(alpha: 0.12);
    } else if (data.isTouched) {
      borderColor = quizPlayStyle.cSurfaceBrand.withValues(alpha: 0.3);
      bgColor = quizPlayStyle.cSurfaceBrand.withValues(alpha: 0.12);
    }

    return ErrShakeWidget(
      shakeOffset: 5,
      scaleOneTime: false,
      shakeCount: 3,
      showAnimation: true,
      shakeDuration: const Duration(milliseconds: 300),
      shake: data.isShaking,
      scale: false,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: !canSelectStem
            ? null
            : () {
                _selectCurrentStem(data,
                    shouldAnimate: false, shouldStopMedia: false);
                playStemAudio(data);
              },
        child: Container(
          key: data.key,
          width: double.infinity,
          padding: EdgeInsets.all(16.wMin),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24.wMin),
            color: bgColor,
            border: Border.all(
              color: borderColor,
              width: 1.wMin,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if(data.stem?.label != null) _buildTitleWidget(data),
              _buildStemRichTextWidget(data, words),
            ],
          ),
        ),
      ),
    );
  }

    Widget _buildTitleWidget(_SentencePyramidStem stem) {
    List<QuizModelGloss?>? lable = LanguageTextUtils.getLearningLangText(context, stem.stem?.label);
    if (lable.isEmpty) return Container();
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;

    return Container(
      margin: EdgeInsets.symmetric(vertical: 4.wMin),
      child: Text(
        lable.first?.text??'',
        style: TextStyle(
          fontSize: 20.wMin,
          color: quizPlayStyle.cZhenxieColorPrimary,
          fontWeight: FontWeight.w500,
        ),
      ),
    );

  }

  /// 构建题干富文本内容
  Widget _buildStemRichTextWidget(
      _SentencePyramidStem data, List<_SentencePyramidStemAss> words) {
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
    bool canPlayAudio = canPlayStemAudio(data);
    bool showPlayButton =
        quizModelConfig?.isStemAudioPermitted == true && hasStemAudio(data);
    TextStyle textStyle = TextStyle(
      fontSize: 36.wMin,
      fontWeight: FontWeight.w600,
      color: quizPlayStyle.cTextPrimary,
    );
    List<InlineSpan> children = [];
    
    for (int index = 0; index < words.length; index++) {
      _SentencePyramidStemAss word = words[index];
      children.add(TextSpan(text: word.ass?.leftSpace ?? '', style: textStyle));
      if (word.isBlank) {
        children.add(WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: _buildStemBlankWidget(data, word),
        ));
      } else {
        children.add(TextSpan(
          text: word.ass?.text ?? '',
          style: textStyle.copyWith(
            backgroundColor: word.ass?.isRead == true
                ? quizPlayStyle.cTextBrand.withValues(alpha: 0.8)
                : Colors.transparent,
          ),
        ));
      }
      children
          .add(TextSpan(text: word.ass?.rightSpace ?? '', style: textStyle));
    }
    if (showPlayButton) {
      children.add(WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (!canPlayAudio || data.isAudioPlaying) return;
            playStemAudio(data);
          },
          child: Container(
            margin: EdgeInsets.only(left: 16.wMin),
            child: Opacity(
              opacity: canPlayAudio ? 1 : 0.5,
              child: IgnorePointer(
                child: PlayIconButton(
                  playing: data.isAudioPlaying,
                  testId: '${widget.data?.type ?? 'unknown'}_play_audio_button',
                  testLabel: words
                      .map((item) =>
                          '${item.ass?.leftSpace ?? ''}${item.ass?.text ?? ''}${item.ass?.rightSpace ?? ''}')
                      .join()
                      .trim(),
                  onTap: null,
                ),
              ),
            ),
          ),
        ),
      ));
    }
    return Text.rich(TextSpan(
      style: textStyle,
      children: children,
    ));
  }

  Widget _buildStemBlankWidget(
      _SentencePyramidStem data, _SentencePyramidStemAss word) {
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;

    Color bgColor = Colors.transparent;
    Color borderColor = quizPlayStyle.cBorderDefault;

    if (data.isFilled && data.isComplete) {
      borderColor = quizPlayStyle.cSurfaceSuccess.withValues(alpha: 0.6);
      bgColor = quizPlayStyle.cSurfaceSuccess.withValues(alpha: 0.12);
    } else if (data.isFilled && !data.isComplete) {
      borderColor = quizPlayStyle.cSurfaceError.withValues(alpha: 0.6);
      bgColor = quizPlayStyle.cSurfaceError.withValues(alpha: 0.12);
    } else if (data.isTouched) {
      borderColor = quizPlayStyle.cSurfaceBrand;
    }

    TextStyle textStyle = TextStyle(
      fontSize: 36.wMin,
      fontWeight: FontWeight.w600,
      color: quizPlayStyle.cTextPrimary,
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(word.ass?.leftSpace ?? '', style: textStyle),
        TestBoxWidget(
          id: '${widget.data?.type ?? 'unknown'}_blank_slot_${word.position}',
          label: word.correctAnswer?.text ?? '',
          child: DottedBorder(
            borderType: BorderType.RRect,
            dashPattern: [
              4.wMin,
              data.isFilled && data.isComplete ? 0 : 2.wMin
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
              child: Text(
                data.isFilled && data.isComplete ? word.correctAnswer?.text ?? '' : '',
                style: TextStyle(
                  fontSize: 36.wMin,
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
        Text(word.ass?.rightSpace ?? '', style: textStyle),
      ],
    );
  }

  Widget _buildOptionListWidget() {
    return Container(
      margin: EdgeInsets.only(top: 32.wMin),
      alignment: Alignment.center,
      child: Wrap(
        spacing: 10.wMin,
        runSpacing: 10.wMin,
        children: List.generate(optionList.length, (index) {
          return _buildOptionItemWidget(optionList[index], index);
        }),
      ),
    );
  }

  Widget _buildOptionItemWidget(_SentencePyramidOption option, int index) {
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

  Widget _buildOptionItemBodyWidget(_SentencePyramidOption option) {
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
      height: 68.wMin,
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
              fontSize: 36.wMin,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _SentencePyramidStem {
  GlobalKey? key;
  QuizModelStems? stem;
  List<_SentencePyramidStemAss>? senAss;
  TipsVideoWidgetController? videoController;

  /// 当前音频是否正在播放，只用于音频按钮状态与字幕高亮。
  bool isAudioPlaying = false;

  /// 是否被触碰
  bool isTouched = false;

  /// 是否完成
  bool isComplete = false;

  /// 当前整句是否正在执行错误抖动。
  bool isShaking = false;

  /// 是否填充
  bool isFilled = false;

  /// 正确答案的位置
  List<int> correctAnswerPositions;

  _SentencePyramidStem({
    this.key,
    this.stem,
    this.senAss,
    this.videoController,
    required this.correctAnswerPositions,
  });
}

class _SentencePyramidStemAss {
  /// 每个组的单词或短语
  AssBlankSubtitle? ass;

  /// 当前的位置
  int position;

  /// 是否是填空
  bool isBlank;

  /// 正确答案
  QuizModelOptions? correctAnswer;

  _SentencePyramidStemAss({
    this.ass,
    required this.position,
    this.isBlank = false,
    this.correctAnswer,
  });
}

class _SentencePyramidOption {
  List<QuizModelOptions> options;
  GlobalKey? key;

  /// 当前句子对应的答案位置，顺序与题干空位一致
  List<int> positions;

  /// 拖动偏移量 为null说明未拖动
  Offset? dragOffset;

  /// 已经被选择
  bool isSelected = false;

  /// 是否正确
  bool isCorrect = true;

  String get displayText =>
      options.map((e) => e.text ?? '').where((e) => e.isNotEmpty).join('...');

  _SentencePyramidOption({
    this.options = const [],
    this.key,
    required this.positions,
  });
}
