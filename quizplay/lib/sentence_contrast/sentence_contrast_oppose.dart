import 'dart:async';

import 'package:audio_player_ex/audio_player_ex.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:ui_essentials/ui_essentials.dart';

import '../component/errShakeWidget.dart';
import '../component/play_icon_button.dart';
import '../models/quiz_operation_steps_model.dart';
import '../models/quiz_play_style.dart';
import '../quiz_play.dart';
import '../utils/config.dart';
import '../utils/karaoke_subtitles_utils.dart';
import '../utils/language_text_utils.dart';
import '../utils/singleton_play_file_or_net.dart';
import '../utils/utils.dart';

class SentenceContrastOppose extends StatefulWidget {
  final QuizModel? data;
  final QuizPlayListener? listener;

  /// 句子对照 (对立/换挡/近义)
  const SentenceContrastOppose({super.key, this.data, this.listener});

  @override
  State<SentenceContrastOppose> createState() => _SentenceContrastOpposeState();
}

class _SentenceContrastOpposeState extends State<SentenceContrastOppose> {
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

  List<_SentenceContrastData> stemList = [];
  List<_SentenceContrastOptionData> optionList = [];

  /// 当前拖动项对应的浮层
  OverlayEntry? _currentOverlayEntry;

  /// 是否所有句子都已完成
  bool isAllComplete = false;

  /// 是否已触发完成回调
  bool hasNotifiedFinish = false;

  /// 当前是否正在播放答对提示音；这段时间内视频区保留展示但禁止点击。
  bool isPlayingBingoFeedback = false;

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
      _removeDragOverlay();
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
        _removeDragOverlay();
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
    if (stemList.isEmpty) return;
    int mill = duration.inMilliseconds;
    for (var element in stemList) {
      if (!element.isAudioPlaying) continue;
      List<_SentenceContrastWordData> senAss = element.words;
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
      List<_SentenceContrastWordData> senAss = element.words;
      if (senAss.isEmpty) continue;
      for (int i = 0; i < senAss.length; i++) {
        senAss[i].ass?.isRead = false;
      }
    }
    if (mounted) setState(() {});
  }

  void initData() {
    if (widget.data == null) return;
    stemList = [];
    optionList = [];
    hasNotifiedFinish = false;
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

    bool isVideo = quizModelConfig?.stemIsVideo == true ||
        quizModelConfig?.stemIsVideoText == true;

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

      List<_SentenceContrastWordData> senAss = [];
      List<int> correctAnswerPositions = [];
      for (int j = 0; j < blanks.length; j++) {
        QuizModelOptions? correctAnswer =
            getCorrectAnswer(blanks[j], optionMap);
        if (blanks[j].isCloze) {
          correctAnswerPositions.add(correctAnswer?.positions?.first ?? 0);
        }
        senAss.add(_SentenceContrastWordData(
          ass: blanks[j],
          correctAnswer: correctAnswer,
          sentenceIndex: i,
        ));
      }

      stemList.add(_SentenceContrastData(
        stem: stems[i],
        words: senAss,
        key: GlobalKey(),
        imageKey: GlobalKey(),
        correctAnswerPositions: correctAnswerPositions,
        videoController: isVideo ? TipsVideoWidgetController() : null,
      ));
    }

    for (int i = 0; i < stemList.length; i++) {
      List<QuizModelOptions> answerOptions = getAnswerOptionsByPositions(
          stemList[i].correctAnswerPositions, optionMap);
      if (answerOptions.isEmpty) continue;
      optionList.add(_SentenceContrastOptionData(
        options: answerOptions,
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

  /// 当前句子是否存在可用的题干音频资源。
  bool hasStemAudio(_SentenceContrastData sentence) {
    if (sentence.stem?.audioFileUrl?.isNotEmpty == true) return true;
    if (sentence.stem?.audioUrl?.isNotEmpty == true) return true;
    return false;
  }

  /// 当前句子是否允许播放题干音频
  bool canPlayStemAudio(_SentenceContrastData sentence) {
    if (quizModelConfig?.isStemAudioPermitted == false) return false;
    if (stemList.isEmpty) return false;
    if (sentence.hasUncompletedBlank) return false;
    if (!hasStemAudio(sentence)) return false;
    return true;
  }

  /// 当前句子的播放按钮是否允许点击；整题完成后统一禁用。
  bool canTapStemAudioButton(_SentenceContrastData sentence) {
    if (isAllComplete) return false;
    return canPlayStemAudio(sentence);
  }

  /// 播放选项音频
  void playOptionAudio(_SentenceContrastOptionData option) async {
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

  /// 播放指定句子音频
  void playStemAudio(_SentenceContrastData sentence,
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

  /// 句子填空完成后优先回放题干音频；若当前不可播放，则直接进入完成回调。
  void playCompletedStemAudio(_SentenceContrastData sentence,
      {void Function()? onComplete}) {
    if (!canPlayStemAudio(sentence)) {
      onComplete?.call();
      return;
    }
    playStemAudio(sentence, onComplete: onComplete);
  }

  /// 停止当前题型中的句子音频，并清空字幕高亮。
  Future<void> _stopStemAudio() async {
    _clearStemHighlight();
    await audioPlayerEx.stop();
    if (mounted) setState(() {});
  }

  /// 停止除当前句子外的其他视频，避免多个视频同时播放。
  Future<void> _stopOtherStemVideos(
      _SentenceContrastData currentSentence) async {
    for (var element in stemList) {
      if (identical(element, currentSentence)) continue;
      await element.videoController?.stopAndReset();
    }
    if (mounted) setState(() {});
  }

  /// 停止当前题型中所有句子视频，并清空视频播放态。
  Future<void> _stopAllStemVideos() async {
    for (var element in stemList) {
      await element.videoController?.stopAndReset();
    }
    if (mounted) setState(() {});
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
  _SentenceContrastData? getMatchedSentence(
      _SentenceContrastOptionData option) {
    RenderBox? dataRen =
        option.key.currentContext?.findRenderObject() as RenderBox?;
    if (dataRen == null) return null;
    Offset dataRenOffset =
        dataRen.localToGlobal(Offset.zero) + (option.dragOffset ?? Offset.zero);
    final Rect dataRenRect = dataRenOffset & dataRen.size;

    for (int i = 0; i < stemList.length; i++) {
      if (stemList[i].isComplete) continue;
      bool isTextMatched = _isDragTargetOverlapped(
          dataRenRect: dataRenRect, targetKey: stemList[i].key);
      bool isImageMatched = _isDragTargetOverlapped(
          dataRenRect: dataRenRect, targetKey: stemList[i].imageKey);
      if (isTextMatched || isImageMatched) {
        return stemList[i];
      }
    }

    return null;
  }

  /// 判断拖拽选项是否与目标区域发生重叠
  bool _isDragTargetOverlapped(
      {required Rect dataRenRect, required GlobalKey targetKey}) {
    RenderBox? targetRen =
        targetKey.currentContext?.findRenderObject() as RenderBox?;
    if (targetRen == null) return false;
    final Rect targetRect =
        targetRen.localToGlobal(Offset.zero) & targetRen.size;
    return dataRenRect.overlaps(targetRect);
  }

  /// 根据正确答案位置获取组合选项
  _SentenceContrastOptionData? getOptionByCorrectAnswers(
      List<int> correctAnswerPositions) {
    for (int i = 0; i < optionList.length; i++) {
      if (listEquals(optionList[i].positions, correctAnswerPositions)) {
        return optionList[i];
      }
    }
    return null;
  }

  /// 构建拖动中的选项浮层
  OverlayEntry _buildDragOverlayEntry(_SentenceContrastOptionData option,
      Offset originOffset, Size optionSize) {
    final defaultTextStyle = DefaultTextStyle.of(context);

    return OverlayEntry(
      builder: (context) {
        return Positioned(
          left: originOffset.dx + (option.dragOffset?.dx ?? 0),
          top: originOffset.dy + (option.dragOffset?.dy ?? 0),
          child: IgnorePointer(
            child: Material(
              type: MaterialType.transparency,
              child: DefaultTextStyle(
                style: defaultTextStyle.style,
                textAlign: defaultTextStyle.textAlign,
                softWrap: defaultTextStyle.softWrap,
                overflow: defaultTextStyle.overflow,
                maxLines: defaultTextStyle.maxLines,
                child: _buildOptionItemBodyWidget(option),
              ),
            ),
          ),
        );
      },
    );
  }

  /// 展示拖动中的选项浮层
  void _showDragOverlay(_SentenceContrastOptionData option) {
    RenderBox? dataRen =
        option.key.currentContext?.findRenderObject() as RenderBox?;
    if (dataRen == null) return;
    _removeDragOverlay();
    Offset originOffset = dataRen.localToGlobal(Offset.zero);
    _currentOverlayEntry =
        _buildDragOverlayEntry(option, originOffset, dataRen.size);
    Overlay.of(context).insert(_currentOverlayEntry!);
  }

  /// 刷新拖动中的选项浮层位置
  void _updateDragOverlay() {
    _currentOverlayEntry?.markNeedsBuild();
  }

  /// 移除拖动中的选项浮层
  void _removeDragOverlay() {
    _currentOverlayEntry?.remove();
    _currentOverlayEntry = null;
  }

  /// 开始拖动选项
  void _startDragOption(
      _SentenceContrastOptionData option, DragStartDetails details) {
    if (option.isSelected) return;
    option.dragOffset = Offset.zero;
    _showDragOverlay(option);
    if (mounted) setState(() {});
    logStep.startTime = DateTime.now();
    logStep.trigger = QuizLogTrigger.drag;
    logStep.details = QuizLogStepDetails(
      target: option.displayText,
    );
    playOptionAudio(option);
  }

  /// 拖动选项
  void _dragOption(
      _SentenceContrastOptionData option, DragUpdateDetails details) {
    if (option.isSelected) return;
    option.dragOffset = (option.dragOffset ?? Offset.zero) + details.delta;
    _updateDragOverlay();
    cleanEnterStatus();
    if (mounted) setState(() {});
    _SentenceContrastData? matchedSentence = getMatchedSentence(option);
    if (matchedSentence == null) return;
    matchedSentence.isTouched = true;
    if (mounted) setState(() {});
  }

  /// 取消拖动选项
  void _cancelDragOption(_SentenceContrastOptionData option) {
    if (option.isSelected) return;
    option.dragOffset = null;
    cleanEnterStatus();
    _removeDragOverlay();
    if (mounted) setState(() {});
  }

  /// 结束拖动选项
  Future<void> _endDragOption(
      _SentenceContrastOptionData option, DragEndDetails details) async {
    if (option.isSelected) return;
    _SentenceContrastData? matchedSentence = getMatchedSentence(option);
    if (matchedSentence == null) {
      option.dragOffset = null;
      cleanEnterStatus();
      _removeDragOverlay();
      if (mounted) setState(() {});
      return;
    }
    matchedSentence.isTouched = false;
    matchedSentence.isFilled = true;
    option.dragOffset = null;

    option.isSelected = true;
    _removeDragOverlay();
    if (mounted) setState(() {});

    _SentenceContrastOptionData? matchedOption =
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
      if (mounted) setState(() {});
      _checkAllComplete();
      bool shouldNotifyFinish = isAllComplete && !hasNotifiedFinish;
      isPlayingBingoFeedback = true;
      if (mounted) setState(() {});
      await AssetAudioUtils.playBingo(isPlay: !isDemo);
      isPlayingBingoFeedback = false;
      if (mounted) setState(() {});
      option.dragOffset = null;
      playCompletedStemAudio(
        matchedSentence,
        onComplete: () async {
          if (!shouldNotifyFinish || hasNotifiedFinish) return;
          await Future.delayed(Duration(milliseconds: 500));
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
      matchedSentence.isTouched = false;
      matchedSentence.isFilled = false;
      matchedSentence.isComplete = false;

      option.dragOffset = null;
      option.isSelected = false;
      option.isCorrect = true;

      if (mounted) setState(() {});
    }
  }

  /// 触发错误命中句子的整列抖动，并在短时间后自动复位。
  void _triggerSentenceShake(_SentenceContrastData sentence) {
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
    return Container(
      width: double.infinity,
      height: double.infinity,
      alignment: Alignment.center,
      child: _buildStemBodyWidget(),
    );
  }

  Widget _buildStemBodyWidget() {
    if (stemList.isEmpty) return Container();
    if (stemList.length > 4) return Container();

    if (stemList.length == 1) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStemItemWidget(stemList[0]),
          _buildOptionListWidget(),
        ],
      );
    } else if (stemList.length == 2) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStemItemWidget(stemList[0]),
          _buildOptionListWidget(),
          _buildStemItemWidget(stemList[1]),
        ],
      );
    } else if (stemList.length == 3) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStemItemWidget(stemList[0]),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStemItemWidget(stemList[1]),
              _buildOptionListWidget(),
              _buildStemItemWidget(stemList[2]),
            ],
          ),
        ],
      );
    } else if (stemList.length == 4) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStemItemWidget(stemList[0]),
              _buildStemItemWidget(stemList[1]),
            ],
          ),
          _buildOptionListWidget(),
          Column(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStemItemWidget(stemList[2]),
              _buildStemItemWidget(stemList[3]),
            ],
          ),
        ],
      );
    }

    return Container();
  }

  Widget _buildStemItemWidget(_SentenceContrastData stem) {
    return ErrShakeWidget(
      shakeOffset: 5,
      scaleOneTime: false,
      shakeCount: 3,
      showAnimation: true,
      shakeDuration: const Duration(milliseconds: 300),
      shake: stem.isShaking,
      scale: false,
      child: SizedBox(
        width: 600.wMin,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 10.wMin,
          children: [
            if (quizModelConfig?.stemIsText != true) _buildImageWidget(stem),
            _buildStemItemTextWidget(stem),
          ],
        ),
      ),
    );
  }

  Widget _buildTitleWidget(_SentenceContrastData stem) {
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

  Widget _buildImageWidget(_SentenceContrastData stem) {
    if (stem.stem == null) return Container();
    if (quizModelConfig?.stemIsAudio == true ||
        quizModelConfig?.stemIsText == true) {
      return Container();
    }

    double imageSize = 300.wMin;
    if(stemList.length <= 2){
      imageSize = 450.wMin;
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
            width: imageSize,
            height: imageSize,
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
              await _stopOtherStemVideos(stem);
              await _stopStemAudio();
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
        width: imageSize,
        height: imageSize,
        borderRadius: 20.wMin,
        showTrumpet: false,
        playing: false,
      ),
    );
  }

  Widget _buildStemItemTextWidget(_SentenceContrastData stem) {
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;

    TextStyle textStyle = TextStyle(
      fontSize: 42.wMin,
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
      _SentenceContrastWordData word = stem.words[index];
      children.add(TextSpan(text: word.ass?.leftSpace ?? "", style: textStyle));
      if (word.isBlank) {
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (stem.stem?.label != null) _buildTitleWidget(stem),
          Text.rich(TextSpan(
            style: textStyle,
            children: children,
          )),
        ],
      ),
    );
  }

  Widget _buildStemItemBlankWidget(
      _SentenceContrastData sentence, _SentenceContrastWordData word) {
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

  /// 构建题干文本尾部的播放按钮
  Widget _buildStemItemPlayIconWidget(
      {required _SentenceContrastData stem,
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

  Widget _buildOptionListWidget() {
    return IntrinsicWidth(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        spacing: 16.wMin,
        children: List.generate(optionList.length, (index) {
          return _buildOptionItemWidget(optionList[index], index);
        }),
      ),
    );
  }

  Widget _buildOptionItemWidget(_SentenceContrastOptionData option, int index) {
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
            onPanCancel: () {
              _cancelDragOption(option);
            },
            key: option.key,
            child: Opacity(
              opacity: option.dragOffset != null ? 0 : 1,
              child: _buildOptionItemBodyWidget(option),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOptionItemBodyWidget(_SentenceContrastOptionData option) {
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

class _SentenceContrastData {
  /// 原始题干数据
  QuizModelStems? stem;

  /// 题干拆解后的文本片段
  List<_SentenceContrastWordData> words;

  /// 句子文本区域 key，用于拖拽命中判断
  GlobalKey key;

  /// 句子图片区域 key，用于拖拽命中判断
  GlobalKey imageKey;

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

  /// 视频控制器
  TipsVideoWidgetController? videoController;

  /// 是否有未完成的填空
  bool get hasUncompletedBlank =>
      !isComplete && words.any((element) => element.isBlank);

  _SentenceContrastData({
    this.stem,
    required this.words,
    required this.key,
    required this.imageKey,
    required this.correctAnswerPositions,
    this.videoController,
  });
}

class _SentenceContrastWordData {
  /// 每个组的单词或短语
  AssBlankSubtitle? ass;

  /// 所属句子的下标
  int sentenceIndex;

  /// 正确答案
  QuizModelOptions? correctAnswer;

  /// 是否是填空选项
  bool get isBlank => ass?.isCloze == true;

  _SentenceContrastWordData({
    this.ass,
    this.correctAnswer,
    required this.sentenceIndex,
  });
}

class _SentenceContrastOptionData {
  /// 组合选项中的多个答案
  List<QuizModelOptions> options;

  /// 选项 key，用于拖拽命中判断
  GlobalKey key;

  /// 当前句子对应的答案位置，顺序与题干空位一致
  List<int> positions;

  /// 当前拖动相对原始位置的偏移量
  Offset? dragOffset;

  /// 是否已经选择
  bool isSelected = false;

  /// 是否正确
  bool isCorrect = true;

  /// 组合选项展示文本
  String get displayText =>
      options.map((e) => e.text ?? '').where((e) => e.isNotEmpty).join('...');

  _SentenceContrastOptionData({
    this.options = const [],
    required this.key,
    required this.positions,
  });
}
