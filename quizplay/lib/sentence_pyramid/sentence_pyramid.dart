import 'dart:async';
import 'dart:math' as math;

import 'package:audio_player_ex/audio_player_ex.dart';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/material.dart';
import 'package:quiz_play/utils/karaoke_subtitles_utils.dart';
import 'package:ui_essentials/ui_essentials.dart';

import '../component/errShakeWidget.dart';
import '../component/play_icon_button.dart';
import '../component/quiz_next_button_widget.dart';
import '../models/quiz_operation_steps_model.dart';
import '../models/quiz_play_style.dart';
import '../quiz_play.dart';
import '../utils/config.dart';
import '../utils/language_text_utils.dart';
import '../utils/singleton_play_file_or_net.dart';
import '../utils/utils.dart';
import 'sentence_pyramid_utils.dart';

class SentencePyramid extends StatefulWidget {
  final QuizModel? data;
  final QuizPlayListener? listener;

  /// 句子金字塔
  const SentencePyramid({super.key, this.data, this.listener});

  @override
  State<SentencePyramid> createState() => _SentencePyramidState();
}

class _SentencePyramidState extends State<SentencePyramid>
    with WidgetsBindingObserver {
  /// 匹配词尾标点，用于把 `ticket.` 这类内容拆成 `ticket` 和 `.`
  static final RegExp _trailingPunctuationRegex =
      RegExp(r'^(.*?)([^\p{L}\p{N}\s]+)$', unicode: true);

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

  /// 解析之后的题干数据
  List<_SentencePyramidStem> stemList = [];

  /// 当前待填句子下标，只用于决定下一个允许填充的空位。
  int currentPendingStemIndex = -1;

  /// 左侧媒资区当前展示的句子下标，只在初始化或成功完成句子后切换。
  int selectedStemIndex = -1;

  /// 统一后的题干 item 宽度
  double? stemItemWidth;

  /// 是否全部完成
  bool isAllComplete = false;

  /// 选项
  List<_SentencePyramidOption> optionList = [];

  /// 左侧媒资区轻微放大复位定时器。
  Timer? _imageScaleResetTimer;

  /// 左侧媒资区当前是否处于轻微放大态。
  bool _isImageScaling = false;

  /// 正确提示音播放期间禁用左侧视频区域点击，避免与反馈音并发触发。
  bool _isCorrectFeedbackPlaying = false;

  /// 句子音频播放版本号，用于丢弃过期的播放结束回调。
  int stemAudioPlayToken = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    logModel.exerciseId = widget.data?.uid;
    initData();
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      isDemo = QuizPlayConfig.of(context).isDemo;
      stateListener();

      _listenPlayAudio();
      initDefaultStemData();

      Future.delayed(Duration(milliseconds: 800), () {
        _playInitialStemAudio();
      });
    });
  }

  @override
  void dispose() {
    try {
      stateController?.cancel();
      _imageScaleResetTimer?.cancel();
      audioPlayerEx.dispose();
    } catch (_) {}
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    _refreshStemItemWidth();
  }

  void stateListener() {
    if (isDemo) return;
    if (!mounted) return;
    stateController = QuizPlayConfig.of(context)
        .stateController
        ?.stream
        .listen((state) async {
      if (state == QuizStateType.pauseAllState) {
        await _stopAllStemMedia();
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

  /// 更新当前播放题干的字幕高亮
  /// [duration] 当前播放时间
  void _updateStemHighlight(Duration duration) {
    if (stemList.isEmpty) return;

    for (var element in stemList) {
      if (!element.isAudioPlaying) continue;
      List<_SentencePyramidStemGroup> senAss = element.senAss ?? [];
      if (senAss.isEmpty) continue;
      int mill = duration.inMilliseconds;
      for (int i = 0; i < senAss.length; i++) {
        List<_SentencePyramidStemAss> words = senAss[i].words;
        if (words.isEmpty) continue;
        for (int j = 0; j < words.length; j++) {
          if (mill >= (words[j].ass?.startTime ?? 0) &&
              mill <= (words[j].ass?.endTime ?? 0)) {
            words[j].ass?.isRead = true;
          } else {
            words[j].ass?.isRead = false;
          }
        }
      }
    }
    if (mounted) setState(() {});
  }

  /// 清空高亮
  void _clearStemHighlight() {
    for (var element in stemList) {
      element.isAudioPlaying = false;
      element.isBlockingPendingBlank = false;
      List<_SentencePyramidStemGroup> senAss = element.senAss ?? [];
      if (senAss.isEmpty) continue;
      for (int i = 0; i < senAss.length; i++) {
        List<_SentencePyramidStemAss> words = senAss[i].words;
        if (words.isEmpty) continue;
        for (int j = 0; j < words.length; j++) {
          words[j].ass?.isRead = false;
        }
      }
    }

    if (mounted) setState(() {});
  }

  Future<void> initData() async {
    logModel.startTime = DateTime.now();
    if (mounted) widget.listener?.onStep?.call(logModel);

    if (widget.data == null) return;
    quizModelConfig = widget.data?.config;
    List<QuizModelStems?> stems = widget.data!.stems ?? [];
    if (stems.isEmpty) return;

    List<QuizModelOptions?> options = widget.data!.options ?? [];
    stemList = [];
    optionList = [];
    stemItemWidth = null;

    List<TextOptionModel> optionTexts = [];
    for (int i = 0; i < options.length; i++) {
      if (options[i] == null) continue;
      if ((options[i]?.positions ?? []).isEmpty) continue;
      int position = options[i]?.positions?.first ?? 0;
      optionTexts.add(TextOptionModel(position, options[i]!.text ?? ""));
      optionList.add(_SentencePyramidOption(
        option: options[i],
        key: GlobalKey(),
        position: position,
      ));
    }

    optionList.shuffle();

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
      List<SentencePyramidMatchedGroup> matchedGroups =
          SentencePyramidUtils.matchAssBlankSubtitle(
              blanks, stems[i]!.slots ?? []);

      /// 当前题干是否走视频展示模式。
      bool isVideo = quizModelConfig?.stemIsVideo == true ||
          quizModelConfig?.stemIsVideoText == true;

      /// 当前题干是否真的存在可播放的视频资源。
      bool hasPlayableVideo = stems[i]?.video?.hasPlayableSource == true;

      stemList.add(_SentencePyramidStem(
        key: GlobalKey(),
        measureKey: GlobalKey(),
        stem: stems[i],
        videoController:
            isVideo && hasPlayableVideo ? TipsVideoWidgetController() : null,
        senAss: List.generate(matchedGroups.length, (groupIndex) {
          SentencePyramidMatchedGroup group = matchedGroups[groupIndex];
          return _SentencePyramidStemGroup(
            slot: group.slot,
            words: List.generate(group.words.length, (index) {
              QuizModelOptions? correctAnswer =
                  getCorrectAnswer(group.words[index]);
              return _SentencePyramidStemAss(
                ass: group.words[index],
                key: GlobalKey(),
                position: correctAnswer?.positions?.first ?? 0,
                isBlank: group.words[index].isCloze,
                correctAnswer: getCorrectAnswer(group.words[index]),
              );
            }),
          );
        }),
      ));
    }

    if (mounted) setState(() {});
    _scheduleMeasureStemItemWidth();
  }

  /// 初始化设置默认题干数据
  void initDefaultStemData() {
    selectedStemIndex = _findInitialStemIndex();
    currentPendingStemIndex = _findNextPendingStemIndex();
    if (currentPendingStemIndex < 0) {
      currentPendingStemIndex = selectedStemIndex;
    }
    if (mounted) setState(() {});
  }

  /// 获取初始化时允许自动播放的题干下标，仅允许第一个且其本身无填空
  int _findInitialPlayableStemIndex() {
    if (stemList.isEmpty) return -1;
    if (stemList.first.hasUncompletedBlank) return -1;
    return 0;
  }

  /// 获取当前需要强制填充的题干下标
  int _findNextPendingStemIndex() {
    for (int i = 0; i < stemList.length; i++) {
      if (stemList[i].hasUncompletedBlank) return i;
    }
    return -1;
  }

  /// 获取初始化时当前句子下标
  int _findInitialStemIndex() {
    int initialPlayableStemIndex = _findInitialPlayableStemIndex();
    if (initialPlayableStemIndex >= 0) return initialPlayableStemIndex;
    int nextPendingStemIndex = _findNextPendingStemIndex();
    if (nextPendingStemIndex >= 0) return nextPendingStemIndex;
    return stemList.isEmpty ? -1 : 0;
  }

  /// 页面初始化时自动播放当前选中句子的音频。
  void _playInitialStemAudio() {
    if (quizModelConfig?.isStemAudioPermitted == false) return;
    if (selectedStemIndex < 0) return;
    if (selectedStemIndex >= stemList.length) return;
    _SentencePyramidStem stem = stemList[selectedStemIndex];
    if ((stem.stem?.audioFileUrl ?? '').isEmpty &&
        (stem.stem?.audioUrl ?? '').isEmpty) {
      return;
    }
    playStemAudio(selectedStemIndex,
        shouldMoveToNextPendingOnComplete: false,
        shouldUpdateSelectedStemIndex: true,
        shouldBlockPendingBlank: false);
  }

  /// 当前句子播放完成后，切换到下一条待填句。
  bool _moveToNextPendingStem() {
    int nextPendingStemIndex = _findNextPendingStemIndex();
    if (nextPendingStemIndex < 0) {
      currentPendingStemIndex = -1;
      return false;
    }
    currentPendingStemIndex = nextPendingStemIndex;
    return true;
  }

  /// 切换左侧媒资区当前选中的句子。
  void _selectStem(int index) {
    if (index < 0) return;
    if (index >= stemList.length) return;
    selectedStemIndex = index;
    if (mounted) {
      setState(() {});
    }
  }

  /// 在当前播放流程无法继续时，尝试推进到下一条待填句并滚动到对应空位
  void _tryMoveToNextPendingStemOnComplete(
      bool shouldMoveToNextPendingOnComplete) {
    if (!shouldMoveToNextPendingOnComplete) return;
    if (_moveToNextPendingStem() && mounted) {
      setState(() {});
      _scrollToCurrentPendingBlank();
    }
  }

  /// 滚动到当前待填空位
  void _scrollToCurrentPendingBlank() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      _SentencePyramidStemAss? targetBlank = _getCurrentPendingBlank();
      BuildContext? blankContext = targetBlank?.key?.currentContext;
      if (blankContext == null) return;
      await Scrollable.ensureVisible(
        blankContext,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        alignment: 0.5,
      );
    });
  }

  /// 获取当前强制填充的首个未完成填空
  _SentencePyramidStemAss? _getCurrentPendingBlank() {
    if (currentPendingStemIndex < 0) return null;
    if (currentPendingStemIndex >= stemList.length) return null;
    if (stemList[currentPendingStemIndex].isBlockingPendingBlank) return null;
    List<_SentencePyramidStemGroup> senAss =
        stemList[currentPendingStemIndex].senAss ?? [];
    for (int i = 0; i < senAss.length; i++) {
      List<_SentencePyramidStemAss> words = senAss[i].words;
      for (int j = 0; j < words.length; j++) {
        if (!words[j].isBlank) continue;
        if (words[j].isComplete) continue;
        return words[j];
      }
    }
    return null;
  }

  /// 根据目标填空返回同列所有待填充空位
  List<_SentencePyramidStemAss> _getMatchedBlankByTarget(
      _SentencePyramidStemAss? targetBlank) {
    if (targetBlank == null) return [];
    int? position = targetBlank.position;
    if (position == null) return [targetBlank];
    List<_SentencePyramidStemAss> matchedBlanks = [];
    for (int i = 0; i < stemList.length; i++) {
      if (!stemList[i].hasUncompletedBlank) continue;
      List<_SentencePyramidStemGroup> senAss = stemList[i].senAss ?? [];
      if (senAss.isEmpty) continue;
      for (int j = 0; j < senAss.length; j++) {
        List<_SentencePyramidStemAss> words = senAss[j].words;
        if (words.isEmpty) continue;
        for (int k = 0; k < words.length; k++) {
          if (!words[k].isBlank) continue;
          if (words[k].isComplete) continue;
          if (words[k].position != position) continue;
          matchedBlanks.add(words[k]);
        }
      }
    }
    return matchedBlanks;
  }

  /// 判断当前拖拽选项是否命中强制填充的首个空位
  bool _isOptionTouchCurrentBlank(_SentencePyramidOption option) {
    _SentencePyramidStemAss? targetBlank = _getCurrentPendingBlank();
    if (targetBlank == null) return false;
    RenderBox? dataRen =
        option.key?.currentContext?.findRenderObject() as RenderBox?;
    RenderBox? itemRen =
        targetBlank.key?.currentContext?.findRenderObject() as RenderBox?;
    if (dataRen == null || itemRen == null) return false;
    Rect dataRenRect = (option.dragOffset ?? Offset.zero) & dataRen.size;
    Offset itemRenOffsetInDataRen =
        dataRen.globalToLocal(itemRen.localToGlobal(Offset.zero));
    Rect itemRenRect = itemRenOffsetInDataRen & itemRen.size;
    return dataRenRect.overlaps(itemRenRect);
  }

  /// 获取点击填充时选项需要移动到目标填空的偏移量
  Offset? _getClickFillTargetOffset(_SentencePyramidOption option) {
    _SentencePyramidStemAss? targetBlank = _getCurrentPendingBlank();
    if (targetBlank == null) return null;
    RenderBox? optionRenderBox =
        option.key?.currentContext?.findRenderObject() as RenderBox?;
    RenderBox? blankRenderBox =
        targetBlank.key?.currentContext?.findRenderObject() as RenderBox?;
    if (optionRenderBox == null || blankRenderBox == null) return null;
    Offset blankOffsetInOption = optionRenderBox
        .globalToLocal(blankRenderBox.localToGlobal(Offset.zero));
    return Offset(
      blankOffsetInOption.dx +
          (blankRenderBox.size.width - optionRenderBox.size.width) / 2,
      blankOffsetInOption.dy +
          (blankRenderBox.size.height - optionRenderBox.size.height) / 2,
    );
  }

  /// 点击选项时先执行吸附动画，再完成填充
  Future<void> _animateClickFillOption(_SentencePyramidOption option) async {
    if (option.isSelected || option.isAnimating) return;
    _SentencePyramidStemAss? targetBlank = _getCurrentPendingBlank();
    if (targetBlank == null) return;
    bool isCorrect = option.position == targetBlank.position;
    if (!isCorrect) {
      await _submitOption(option, trigger: QuizLogTrigger.click);
      return;
    }
    Offset? targetOffset = _getClickFillTargetOffset(option);
    if (targetOffset == null) return;
    List<_SentencePyramidStemAss> matchedBlanks =
        _getMatchedBlankByTarget(targetBlank);
    option.isAnimating = true;
    option.dragOffset = targetOffset;
    for (int i = 0; i < matchedBlanks.length; i++) {
      matchedBlanks[i].isTouched = true;
    }
    playOptionAudio(option);
    if (mounted) setState(() {});
    await Future.delayed(const Duration(milliseconds: 180));
    option.isAnimating = false;
    await _submitOption(option, trigger: QuizLogTrigger.click);
  }

  /// 尝试提交选项到当前强制填充空位
  Future<void> _submitOption(_SentencePyramidOption option,
      {required String trigger}) async {
    if (option.isSelected) return;
    _SentencePyramidStemAss? targetBlank = _getCurrentPendingBlank();
    if (targetBlank == null) return;
    List<_SentencePyramidStemAss> matchedBlanks =
        _getMatchedBlankByTarget(targetBlank);
    if (matchedBlanks.isEmpty) return;
    bool isCorrect = option.position == targetBlank.position;
    logStep.startTime = DateTime.now();
    logStep.trigger = trigger;
    logStep.details = QuizLogStepDetails(
      target: option.option?.text ?? '',
      match: targetBlank.correctAnswer?.text ?? '',
    );

    for (int i = 0; i < matchedBlanks.length; i++) {
      matchedBlanks[i].isTouched = false;
      matchedBlanks[i].filledOption = isCorrect ? option : null;
      matchedBlanks[i].isError = false;
    }

    option.dragOffset = null;
    option.isSelected = isCorrect;
    if (mounted) setState(() {});

    _refreshStemItemWidth();

    logStep.endTime = DateTime.now();
    logModel.steps.add(logStep.copyWith());
    if (mounted) widget.listener?.onStep?.call(logModel);

    if (isCorrect) {
      int completedStemIndex = currentPendingStemIndex;
      bool isCompletedStem =
          completedStemIndex >= 0 && completedStemIndex < stemList.length;
      for (int i = 0; i < matchedBlanks.length; i++) {
        matchedBlanks[i].isComplete = true;
      }

      /// 当前句子一旦完成，就先切到它本身，保证无视频场景左侧媒资区也能同步更新。
      if (isCompletedStem && !stemList[completedStemIndex].hasUncompletedBlank) {
        _selectStem(completedStemIndex);
      }

      /// 当前完成句子是否真的具备可自动播放的整句音频资源。
      bool canAutoPlayCompletedStemAudio = isCompletedStem &&
          !stemList[completedStemIndex].hasUncompletedBlank &&
          quizModelConfig?.isStemAudioPermitted != false &&
          ((stemList[completedStemIndex].stem?.audioFileUrl ?? '').isNotEmpty ||
              (stemList[completedStemIndex].stem?.audioUrl ?? '').isNotEmpty);
      if (mounted) setState(() {});
      _triggerImageScaleAnimation();
      if (mounted) {
        _isCorrectFeedbackPlaying = true;
        setState(() {});
      }
      try {
        await AssetAudioUtils.playBingo(isPlay: !isDemo);
      } finally {
        _isCorrectFeedbackPlaying = false;
        if (mounted) {
          setState(() {});
        }
      }
      if (canAutoPlayCompletedStemAudio) {

        /// 正确反馈结束后，先立即推进到下一句待填空，再并行播放当前完成句的音频。
        _tryMoveToNextPendingStemOnComplete(true);
        unawaited(playStemAudio(completedStemIndex,
            shouldMoveToNextPendingOnComplete: false,
            shouldUpdateSelectedStemIndex: true));
      } else if (isCompletedStem &&
          !stemList[completedStemIndex].hasUncompletedBlank) {
        _tryMoveToNextPendingStemOnComplete(true);
      }
    } else {
      errorCount++;
      if (mounted) widget.listener?.onErrorCount?.call(errorCount);
      option.isError = true;

      for (int i = 0; i < matchedBlanks.length; i++) {
        matchedBlanks[i].isError = true;
      }
      if (mounted) setState(() {});

      await AssetAudioUtils.playErr(isPlay: !isDemo);

      for (int i = 0; i < matchedBlanks.length; i++) {
        matchedBlanks[i].isTouched = false;
        matchedBlanks[i].filledOption = null;
        matchedBlanks[i].isError = false;
      }

      option.dragOffset = null;
      option.isError = false;
      option.isSelected = false;

      if (mounted) setState(() {});

      _refreshStemItemWidth();
    }

    _checkAllComplete();

    if (isAllComplete) {
      logModel.endTime = DateTime.now();
      widget.listener?.onLogMidwayReport?.call(logModel);
    }
  }

  /// 停止当前题型中的所有题干媒体播放。
  Future<void> _stopAllStemMedia() async {
    List<Future<void>> stopVideoTasks = [];
    for (int i = 0; i < stemList.length; i++) {
      Future<void>? task = stemList[i].videoController?.stopAndReset();
      if (task != null) {
        stopVideoTasks.add(task);
      }
    }
    if (stopVideoTasks.isNotEmpty) {
      await Future.wait(stopVideoTasks);
    }
    try {
      await audioPlayerEx.stop();
    } catch (_) {}
    _clearStemHighlight();
    if (mounted) {
      setState(() {});
    }
  }

  /// 播放指定句子音频
  Future<void> playStemAudio(int index,
      {bool shouldMoveToNextPendingOnComplete = false,
      bool shouldUpdateSelectedStemIndex = true,
      bool shouldBlockPendingBlank = true}) async {
    if (!mounted) return;
    if (isDemo) {
      _tryMoveToNextPendingStemOnComplete(shouldMoveToNextPendingOnComplete);
      return;
    }
    if (quizModelConfig?.isStemAudioPermitted == false) {
      _tryMoveToNextPendingStemOnComplete(shouldMoveToNextPendingOnComplete);
      return;
    }
    if (stemList.isEmpty) {
      _tryMoveToNextPendingStemOnComplete(shouldMoveToNextPendingOnComplete);
      return;
    }
    if (index < 0) {
      _tryMoveToNextPendingStemOnComplete(shouldMoveToNextPendingOnComplete);
      return;
    }
    if (index >= stemList.length) {
      _tryMoveToNextPendingStemOnComplete(shouldMoveToNextPendingOnComplete);
      return;
    }
    _SentencePyramidStem stem = stemList[index];

    if (!mounted) return;
    List<Future<void>> stopVideoTasks = [];
    for (int i = 0; i < stemList.length; i++) {
      Future<void>? task = stemList[i].videoController?.stopAndReset();
      if (task != null) {
        stopVideoTasks.add(task);
      }
    }
    if (stopVideoTasks.isNotEmpty) {
      unawaited(Future.wait(stopVideoTasks));
    }
    final playSpeed = QuizPlayConfig.of(context).playSpeed;
    final int currentToken = ++stemAudioPlayToken;
    _clearStemHighlight();
    if (shouldUpdateSelectedStemIndex) {
      selectedStemIndex = index;
    }
    stem.isAudioPlaying = true;
    stem.isBlockingPendingBlank = shouldBlockPendingBlank;
    if (mounted) setState(() {});
    await audioPlayerEx
        .playFileOrNetSync(
      filePath: stem.stem?.audioFileUrl,
      url: stem.stem?.audioUrl,
      playbackRate: playSpeed,
    )
        .then((_) {
      if (currentToken != stemAudioPlayToken) return;
      _clearStemHighlight();
      if (shouldMoveToNextPendingOnComplete) {
        _moveToNextPendingStem();
      }
      if (mounted) {
        if (shouldMoveToNextPendingOnComplete) {
          _scrollToCurrentPendingBlank();
        }
      }
    }).catchError((e) {
      if (currentToken != stemAudioPlayToken) return;
      _clearStemHighlight();
      if (shouldMoveToNextPendingOnComplete) {
        _moveToNextPendingStem();
      }
      if (mounted) {
        if (shouldMoveToNextPendingOnComplete) {
          _scrollToCurrentPendingBlank();
        }
      }
    });
  }

  /// 准备播放或放大左侧视频前，先停止句子音频并清空逐词高亮。
  Future<void> _prepareStemVideoInteraction() async {
    try {
      await audioPlayerEx.stop();
    } catch (_) {}
    _clearStemHighlight();
  }

  /// 播放选项音频
  void playOptionAudio(_SentencePyramidOption option) async {
    if (!mounted) return;
    if (isDemo) return;
    if (quizModelConfig?.isOptionAudioPermitted == false) return;
    if (option.option?.audioFileUrl == null &&
        option.option?.audioUrl == null) {
      return;
    }
    if (!mounted) return;
    final playSpeed = QuizPlayConfig.of(context).playSpeed;

    try {
      SingletonPlayFileOrNet.playFileOrNet(
        filePath: option.option?.audioFileUrl,
        url: option.option?.audioUrl,
        playbackRate: playSpeed,
        isMain: false,
      ).catchError((e) {});
    } catch (_) {}
  }

  void _scheduleMeasureStemItemWidth() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      double maxWidth = 0;
      for (int i = 0; i < stemList.length; i++) {
        BuildContext? itemContext = stemList[i].measureKey?.currentContext;
        if (itemContext == null) continue;
        RenderObject? renderObject = itemContext.findRenderObject();
        if (renderObject is! RenderBox || !renderObject.hasSize) continue;
        maxWidth = math.max(maxWidth, renderObject.size.width);
      }
      if (maxWidth <= 0) return;
      if (stemItemWidth != null && (stemItemWidth! - maxWidth).abs() < 0.5) {
        return;
      }
      if (mounted) setState(() => stemItemWidth = maxWidth);
    });
  }

  void _refreshStemItemWidth() {
    if (stemList.isEmpty) return;

    /// 仅刷新隐藏测量层，避免可见题干先回退到自然宽度后再锁宽而闪动。
    _scheduleMeasureStemItemWidth();
  }

  /// 获取正确答案
  QuizModelOptions? getCorrectAnswer(AssBlankSubtitle blank) {
    if (!blank.isCloze) return null;
    String blankText = blank.text;
    if (blankText.isEmpty) return null;
    String numberStr = blankText.substring(2, blankText.length - 2);
    int? number = int.tryParse(numberStr);
    if (number == null) return null;
    for (int i = 0; i < optionList.length; i++) {
      List<int?> positions = optionList[i].option?.positions ?? [];
      if (positions.isEmpty) continue;
      int? position = positions.first;
      if (position == null) continue;
      if (position == number) {
        return optionList[i].option;
      }
    }

    return null;
  }

  /// 清除进入范围的状态
  void cleanEnterStatus() {
    for (int i = 0; i < stemList.length; i++) {
      List<_SentencePyramidStemGroup> senAss = stemList[i].senAss ?? [];
      if (senAss.isEmpty) continue;
      for (int j = 0; j < senAss.length; j++) {
        List<_SentencePyramidStemAss> words = senAss[j].words;
        if (words.isEmpty) continue;
        for (int k = 0; k < words.length; k++) {
          if (!words[k].isBlank) continue;
          if (words[k].isComplete) continue;
          words[k].isTouched = false;
        }
      }
    }
    if (mounted) setState(() {});
  }

  /// 获取选项匹配到的填空
  List<_SentencePyramidStemAss> getMatchedBlank(_SentencePyramidOption option) {
    if (!_isOptionTouchCurrentBlank(option)) return [];
    return _getMatchedBlankByTarget(_getCurrentPendingBlank());
  }

  /// 开始拖动选项
  void _startDragOption(
      _SentencePyramidOption option, DragStartDetails details) {
    if (option.isSelected || option.isAnimating) return;
    option.dragOffset = Offset.zero;
    if (mounted) setState(() {});

    logStep.startTime = DateTime.now();
    logStep.trigger = QuizLogTrigger.drag;
    logStep.details = QuizLogStepDetails(
      target: option.option?.text ?? '',
    );

    playOptionAudio(option);
  }

  /// 拖动选项
  void _dragOption(_SentencePyramidOption option, DragUpdateDetails details) {
    if (option.isSelected || option.isAnimating) return;

    option.dragOffset = (option.dragOffset ?? Offset.zero) + details.delta;

    cleanEnterStatus();
    List<_SentencePyramidStemAss> matchedBlanks = getMatchedBlank(option);
    if (matchedBlanks.isEmpty) {
      if (mounted) setState(() {});
      return;
    }
    for (int i = 0; i < matchedBlanks.length; i++) {
      matchedBlanks[i].isTouched = true;
    }
    if (mounted) setState(() {});
  }

  /// 结束拖动选项
  Future<void> _endDragOption(
      _SentencePyramidOption option, DragEndDetails details) async {
    if (option.isSelected || option.isAnimating) return;

    List<_SentencePyramidStemAss> matchedBlanks = getMatchedBlank(option);
    if (matchedBlanks.isEmpty) {
      cleanEnterStatus();
      option.dragOffset = null;
      if (mounted) setState(() {});
      return;
    }
    await _submitOption(option, trigger: QuizLogTrigger.drag);
  }

  /// 判断是否全部完成
  void _checkAllComplete() {
    bool allComplete = true;
    for (int i = 0; i < stemList.length; i++) {
      if (!stemList[i].hasUncompletedBlank) continue;
      allComplete = false;
      break;
    }
    isAllComplete = allComplete;
    if (mounted) setState(() {});
  }

  /// 正确填充后，让左侧媒资区做一次轻微放大回弹。
  void _triggerImageScaleAnimation() {
    _imageScaleResetTimer?.cancel();
    _isImageScaling = true;
    if (mounted) {
      setState(() {});
    }
    _imageScaleResetTimer = Timer(const Duration(milliseconds: 180), () {
      _isImageScaling = false;
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.data == null) return Container();
    /// 当前题干是否配置为媒体展示模式。
    bool showStemMedia = quizModelConfig?.stemIsImage == true ||
        quizModelConfig?.isImageText == true ||
        quizModelConfig?.stemIsVideo == true ||
        quizModelConfig?.stemIsVideoText == true;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        height: double.infinity,
        width: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: 90.wMin),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              spacing: showStemMedia ? 30.wMin : 0,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (showStemMedia) _buildImageWidget(),
                Flexible(
                  fit: FlexFit.loose,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return ConstrainedBox(
                        constraints:
                            BoxConstraints(maxWidth: constraints.maxWidth),
                        child: Stack(
                          children: [
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              padding: EdgeInsets.symmetric(vertical: 20.wMin),
                              child: Column(
                                spacing: 16.wMin,
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: List.generate(stemList.length,
                                    (index) {
                                  return _buildStemItemWidget(
                                      stemList[index], index);
                                }),
                              ),
                            ),
                            _buildStemMeasureLayer(),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
            Row(
              spacing: showStemMedia ? 30.wMin : 0,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (showStemMedia) SizedBox(width: 400.wMin),
                _buildOptionListWidget(),
              ],
            ),
          ],
        ),
      ),
      floatingActionButton: _buildFlotButtonWidget(),
    );
  }

  Widget _buildFlotButtonWidget() {
    if (!isAllComplete) return Container();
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

  /// 构建隐藏测量层，只用于获取题干自然宽度，避免前台卡片重算时闪动。
  Widget _buildStemMeasureLayer() {
    return Offstage(
      child: IgnorePointer(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(vertical: 20.wMin),
          child: Column(
            spacing: 16.wMin,
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: List.generate(stemList.length, (index) {
              return _buildStemItemWidget(stemList[index], index,
                  isMeasureOnly: true);
            }),
          ),
        ),
      ),
    );
  }

  Widget _buildImageWidget() {
    if (stemList.isEmpty) return Container();
    if (selectedStemIndex < 0) return Container();
    if (selectedStemIndex >= stemList.length) return Container();
    _SentencePyramidStem stem = stemList[selectedStemIndex];
    bool isStemVideoDisplay = quizModelConfig?.stemIsVideo == true ||
        quizModelConfig?.stemIsVideoText == true;
    bool isStemImageDisplay = quizModelConfig?.stemIsImage == true ||
        quizModelConfig?.isImageText == true;
    /// 当前左侧句子是否真的具备可播放的视频资源。
    bool hasPlayableVideo = stem.stem?.video?.hasPlayableSource == true &&
        stem.videoController != null;

    if (!isStemVideoDisplay && !isStemImageDisplay) {
      return const SizedBox.shrink();
    }

    if (isStemVideoDisplay && hasPlayableVideo) {
      return AnimatedScale(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        scale: _isImageScaling ? 1.04 : 1,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: IgnorePointer(
            ignoring: _isCorrectFeedbackPlaying,
            child: TipsVideoWidget(
              key: ValueKey(
                  '${selectedStemIndex}_${stem.stem?.video?.videoFileUrl ?? stem.stem?.video?.videoUrl ?? ""}_${stem.stem?.video?.startSeconds}_${stem.stem?.video?.endSeconds}'),
              posterPath: stem.stem?.imageUrl ?? '',
              videoPath: stem.stem?.video?.videoFileUrl ??
                  stem.stem?.video?.videoUrl ??
                  "",
              autoPlayMuted: stem.stem?.video?.isMute ?? false,
              glossList: stem.stem?.gloss,
              isDemo: isDemo,
              width: 400.wMin,
              height: 400.wMin,
              startSeconds: stem.stem?.video?.startSeconds,
              endSeconds: stem.stem?.video?.endSeconds,
              lines: stem.stem?.video?.lines,
              ass: stem.stem?.video?.chineseTranslateAss,
              enableInternalTapToPlay: true,
              showCenterPlayButton: true,
              controller: stem.videoController,
              onWillPlay: _prepareStemVideoInteraction,
              onExpand: _prepareStemVideoInteraction,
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
          width: 400.wMin,
          height: 400.wMin,
          borderRadius: 24.wMin,
          showTrumpet: false,
          playing: false,
          testId:
              '${widget.data?.type ?? 'unknown'}_sentence_card_$selectedStemIndex',
          testLabel: stem.senAss
                  ?.map((group) => group.words
                      .map((word) =>
                          '${word.ass?.leftSpace ?? ''}${word.ass?.text ?? ''}${word.ass?.rightSpace ?? ''}')
                      .join())
                  .join()
                  .trim() ??
              '',
          onPlay: () {},
        ),
      ),
    );
  }

  Widget _buildStemItemWidget(_SentencePyramidStem stem, int index,
      {bool isMeasureOnly = false}) {
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;

    bool isSelectedStem = selectedStemIndex == index;
    bool isPendingStem = currentPendingStemIndex == index;
    bool isCompletedStem = !stem.hasUncompletedBlank;
    bool shouldDimStem = !isSelectedStem && !isCompletedStem && !isPendingStem;
    bool useFixedWidthLayout = !isMeasureOnly && stemItemWidth != null;
    bool isStemAudioPermitted = quizModelConfig?.isStemAudioPermitted != false;
    Color bgColor = quizPlayStyle.cSurfaceThin;
    Color borderColor = quizPlayStyle.cBorderSubtle;

    if (isSelectedStem) {
      bgColor = quizPlayStyle.cSurfaceSuccess.withValues(alpha: 0.2);
      borderColor = quizPlayStyle.cSurfaceSuccess.withValues(alpha: 0.6);
    } else if (isCompletedStem) {
      bgColor = quizPlayStyle.cSurfaceSuccess.withValues(alpha: 0.12);
      borderColor = quizPlayStyle.cSurfaceSuccess.withValues(alpha: 0.2);
    }

    Widget stemCard = DottedBorder(
      borderType: BorderType.RRect,
      dashPattern: [5.wMin, !stem.hasUncompletedBlank ? 0 : 3.wMin],
      color: borderColor,
      strokeWidth: 1.wMin,
      padding: EdgeInsets.zero,
      radius: Radius.circular(24.wMin),
      child: Container(
        width: useFixedWidthLayout ? double.infinity : null,
        padding: EdgeInsets.symmetric(horizontal: 16.wMin, vertical: 10.wMin),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24.wMin),
          color: bgColor,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            _buildStemItemIndexWidget(stem, index),
            SizedBox(width: 10.wMin),
            if (useFixedWidthLayout)
              Expanded(
                child: _buildStemItemWordsWidget(stem, index,
                    useFixedWidthLayout: true,
                    isMeasureOnly: isMeasureOnly),
              )
            else
              _buildStemItemWordsWidget(stem, index,
                  useFixedWidthLayout: false,
                  isMeasureOnly: isMeasureOnly),
            if (isStemAudioPermitted) ...[
              SizedBox(width: 10.wMin),
              _buildStemItemPlayButton(stem, index),
            ],
          ],
        ),
      ),
    );

    if (!isMeasureOnly) {
      stemCard = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: !isCompletedStem || !isStemAudioPermitted
            ? null
            : () async {
                await playStemAudio(index,
                    shouldMoveToNextPendingOnComplete: false,
                    shouldUpdateSelectedStemIndex: true,
                    shouldBlockPendingBlank: false);
              },
        child: stemCard,
      );
      stemCard = TestBoxWidget(
        id: '${widget.data?.type ?? 'unknown'}_sentence_card_$index',
        label: stem.senAss
                ?.map((group) =>
                    group.words.map((word) => word.ass?.text ?? '').join(' '))
                .join(' ') ??
            '',
        child: stemCard,
      );
    }

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      opacity: isMeasureOnly ? 1 : (shouldDimStem ? 0.6 : 1),
      child: SizedBox(
        key: isMeasureOnly ? stem.measureKey : stem.key,
        width: isMeasureOnly ? null : stemItemWidth,
        child: stemCard,
      ),
    );
  }

  /// 构建句子左侧状态位：未完成显示编号，已完成显示成功图标。
  Widget _buildStemItemIndexWidget(_SentencePyramidStem stem, int index) {
    if (!stem.hasUncompletedBlank) {
      return Container(
        width: 48.wMin,
        height: 48.wMin,
        margin: EdgeInsets.only(bottom: 5.wMin),
        alignment: Alignment.center,
        child: Image.asset(
          'assets/images/icon_success_min.png',
          package: 'quiz_play',
          width: 48.wMin,
          height: 48.wMin,
          fit: BoxFit.contain,
        ),
      );
    }
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
    return Container(
      margin: EdgeInsets.only(bottom: 5.wMin),
      child: DottedBorder(
        borderType: BorderType.Circle,
        dashPattern: [5.wMin, 3.wMin],
        color: quizPlayStyle.cBorderSubtle,
        strokeWidth: 0.8.wMin,
        padding: EdgeInsets.zero,
        child: Container(
          width: 48.wMin,
          height: 48.wMin,
          alignment: Alignment.center,
          child: AutoSizeText(
            (index + 1).toString(),
            maxLines: 4,
            style: TextStyle(
              fontSize: 24.wMin,
              fontWeight: FontWeight.w500,
              color: quizPlayStyle.cTextDisabled,
            ),
          ),
        ),
      ),
    );
  }

  /// 构建已完成句子尾部的播放按钮。
  Widget _buildStemItemPlayButton(_SentencePyramidStem stem, int index) {
    if (quizModelConfig?.isStemAudioPermitted == false) {
      return const SizedBox.shrink();
    }
    bool canPlay = !stem.hasUncompletedBlank;
    return Opacity(
      opacity: canPlay ? 1 : 0.6,
      child: Container(
        margin: EdgeInsets.only(bottom: 5.wMin),
        child: PlayIconButton(
          size: 48.wMin,
          playing: stem.isAudioPlaying,
          testId: '${widget.data?.type ?? 'unknown'}_play_audio_button_$index',
          testLabel: stem.senAss
                  ?.map((group) =>
                      group.words.map((word) => word.ass?.text ?? '').join(' '))
                  .join(' ') ??
              '',
          onTap: !canPlay
              ? null
              : () {
            bool hasPendingStem = currentPendingStemIndex >= 0;
            if (!hasPendingStem) {
              selectedStemIndex = index;
              if (mounted) setState(() {});
            }
            playStemAudio(index,
                shouldMoveToNextPendingOnComplete: false,
                shouldUpdateSelectedStemIndex: !hasPendingStem);
          },
        ),
      ),
    );
  }

  Widget _buildStemItemWordsWidget(_SentencePyramidStem stem, int senIndex,
      {required bool useFixedWidthLayout, bool isMeasureOnly = false}) {
    /// 当前句子用于展示的分组列表，会在这里补做一次句尾标点拆分。
    List<_SentencePyramidStemGroup> senAss =
        _buildDisplayStemWordGroups(stem.senAss ?? []);
    if (senAss.isEmpty) return const SizedBox.shrink();
    bool shouldShowSlotTitles = (stem.stem?.slots ?? []).isNotEmpty;
    if (!useFixedWidthLayout || !_isTrailingPunctuationGroup(senAss.last)) {
      return Row(
        spacing: 10.wMin,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(senAss.length, (index) {
          return _buildStemWordsTextWidget(senAss[index],
              shouldShowSlotTitles: shouldShowSlotTitles,
              isMeasureOnly: isMeasureOnly);
        }),
      );
    }
    List<_SentencePyramidStemGroup> contentGroups =
        senAss.sublist(0, senAss.length - 1);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        ..._buildStemWordGroupWidgets(contentGroups,
            shouldShowSlotTitles: shouldShowSlotTitles,
            isMeasureOnly: isMeasureOnly),
        const Spacer(),
        _buildStemWordsTextWidget(senAss.last,
            shouldShowSlotTitles: shouldShowSlotTitles,
            isMeasureOnly: isMeasureOnly),
      ],
    );
  }

  /// 构建句子展示分组。
  /// 这里仅处理句尾标点拆分，保证 `ticket.` 能展示为 `ticket` + `.`，
  /// 从而让最后的标点块继续走最右侧对齐逻辑。
  List<_SentencePyramidStemGroup> _buildDisplayStemWordGroups(
      List<_SentencePyramidStemGroup> groups) {
    if (groups.isEmpty) return [];
    _SentencePyramidTrailingSplit? trailingSplit =
        _splitTrailingPunctuationGroup(groups.last);
    if (trailingSplit == null) return groups;
    return [
      ...groups.sublist(0, groups.length - 1),
      trailingSplit.contentGroup,
      trailingSplit.punctuationGroup,
    ];
  }

  /// 尝试把句尾附着在单词后的标点拆成独立分组。
  _SentencePyramidTrailingSplit? _splitTrailingPunctuationGroup(
      _SentencePyramidStemGroup group) {
    if (group.words.isEmpty) return null;
    if (_isTrailingPunctuationGroup(group)) return null;
    _SentencePyramidStemAss lastWord = group.words.last;
    if (lastWord.isBlank) return null;
    String lastText = lastWord.ass?.text ?? '';
    if (lastText.isEmpty) return null;
    RegExpMatch? match = _trailingPunctuationRegex.firstMatch(lastText);
    if (match == null) return null;
    String contentText = match.group(1)?.trimRight() ?? '';
    String punctuationText = match.group(2) ?? '';
    if (contentText.isEmpty || punctuationText.isEmpty) return null;
    if (!KaraokeSubtitlesUtils.symbolRegex.hasMatch(punctuationText)) {
      return null;
    }

    /// 复制内容词组，并把最后一个词替换为去掉标点后的文本。
    List<_SentencePyramidStemAss> contentWords =
        List<_SentencePyramidStemAss>.from(group.words);
    contentWords[contentWords.length - 1] = _copyStemWordWithAssText(
      source: lastWord,
      text: contentText,
    );

    /// 句尾标点单独作为一个固定分组展示在最右侧。
    _SentencePyramidStemGroup punctuationGroup = _SentencePyramidStemGroup(
      words: [
        _SentencePyramidStemAss(
          ass: AssBlankSubtitle(
            text: punctuationText,
            startTime: lastWord.ass?.startTime ?? -1,
            endTime: lastWord.ass?.endTime ?? -1,
            isCloze: false,
            leftSpace: '',
            rightSpace: lastWord.ass?.rightSpace ?? '',
          )..isRead = lastWord.ass?.isRead ?? false,
          isBlank: false,
        ),
      ],
    );

    return _SentencePyramidTrailingSplit(
      contentGroup: _SentencePyramidStemGroup(
        words: contentWords,
        slot: group.slot,
      ),
      punctuationGroup: punctuationGroup,
    );
  }

  /// 复制展示用词项，并覆写其文本内容。
  _SentencePyramidStemAss _copyStemWordWithAssText({
    required _SentencePyramidStemAss source,
    required String text,
  }) {
    return _SentencePyramidStemAss(
      ass: AssBlankSubtitle(
        text: text,
        startTime: source.ass?.startTime ?? -1,
        endTime: source.ass?.endTime ?? -1,
        isCloze: source.ass?.isCloze ?? false,
        leftSpace: source.ass?.leftSpace ?? '',
        rightSpace: source.ass?.rightSpace ?? '',
      )..isRead = source.ass?.isRead ?? false,
      key: source.key,
      position: source.position,
      isBlank: source.isBlank,
      correctAnswer: source.correctAnswer,
    )
      ..isComplete = source.isComplete
      ..filledOption = source.filledOption
      ..isTouched = source.isTouched
      ..isError = source.isError;
  }

  List<Widget> _buildStemWordGroupWidgets(List<_SentencePyramidStemGroup> groups,
      {required bool shouldShowSlotTitles, bool isMeasureOnly = false}) {
    List<Widget> widgets = [];
    for (int i = 0; i < groups.length; i++) {
      if (i > 0) {
        widgets.add(SizedBox(width: 10.wMin));
      }
      widgets.add(_buildStemWordsTextWidget(groups[i],
          shouldShowSlotTitles: shouldShowSlotTitles,
          isMeasureOnly: isMeasureOnly));
    }
    return widgets;
  }

  /// 是否是尾随标点符号组
  bool _isTrailingPunctuationGroup(_SentencePyramidStemGroup group) {
    if (group.words.isEmpty) return false;
    for (int i = 0; i < group.words.length; i++) {
      String text = group.words[i].ass?.text.trim() ?? '';
      if (text.isEmpty) return false;
      if (!KaraokeSubtitlesUtils.symbolRegex.hasMatch(text)) return false;
    }
    return true;
  }

  /// 判断填空是否已经完成且答案正确
  bool _isBlankFilledCorrectly(_SentencePyramidStemAss word) {
    return word.isComplete &&
        word.correctAnswer?.text == word.filledOption?.option?.text;
  }

  /// 获取当前组用于展示的提示标题文本
  List<String> _getStemWordGroupTitleTexts(_SentencePyramidStemGroup group,
      {required bool shouldShowSlotTitles}) {
    if (!shouldShowSlotTitles) return [];

    /// 学习语种提示文本列表
    List<QuizModelGloss> titles =
        LanguageTextUtils.getLearningLangText(context, group.slot?.languages);

    /// 过滤后的标题文本
    List<String> titleTexts = titles
        .map((item) => item.text ?? '')
        .where((item) => item.isNotEmpty)
        .toList();
    if (titleTexts.isNotEmpty) return titleTexts;
    return ['固定'];
  }

  /// 判断当前组是否需要在顶部展示提示标题
  bool _shouldShowStemWordGroupTitle(
      _SentencePyramidStemGroup group, List<_SentencePyramidStemAss> words,
      {required bool shouldShowSlotTitles}) {
    if (!shouldShowSlotTitles) return false;
    if (words.length != 1 || !words.first.isBlank) return true;
    return _isBlankFilledCorrectly(words.first);
  }

  Widget _buildStemWordsTextWidget(_SentencePyramidStemGroup group,
      {required bool shouldShowSlotTitles, bool isMeasureOnly = false}) {
    /// 当前组的词项列表
    List<_SentencePyramidStemAss> words = group.words;
    if (words.isEmpty) return const SizedBox.shrink();

    /// 当前题型的主题样式
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;

    /// 当前组顶部或空位内展示的提示标题
    List<String> titleTexts = _getStemWordGroupTitleTexts(group,
        shouldShowSlotTitles: shouldShowSlotTitles);

    /// 当前组是否仍需在顶部展示提示标题
    bool shouldShowTitleOnTop = _shouldShowStemWordGroupTitle(group, words,
        shouldShowSlotTitles: shouldShowSlotTitles);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (shouldShowTitleOnTop)
          Column(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(titleTexts.length, (index) {
              return AutoSizeText(
                titleTexts[index],
                minFontSize: 4,
                style: TextStyle(
                  fontSize: 14.wMin,
                  fontWeight: FontWeight.w400,
                  color: quizPlayStyle.cTextTertiary,
                ),
              );
            }),
          ),
        if (shouldShowTitleOnTop) SizedBox(height: 4.wMin),
        _buildStemWordsTextListWidget(
          words,
          blankHintTexts: shouldShowTitleOnTop ? const [] : titleTexts,
          isMeasureOnly: isMeasureOnly,
        ),
      ],
    );
  }

  Widget _buildStemWordsTextListWidget(
    List<_SentencePyramidStemAss> words, {
    List<String> blankHintTexts = const [],
    bool isMeasureOnly = false,
  }) {
    if (words.length == 1 && words[0].isBlank) {
      return _buildStemWordsSingBlankWidget(words[0],
          hintTexts: blankHintTexts, isMeasureOnly: isMeasureOnly);
    }
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
    return Container(
      height: 58.wMin,
      padding: EdgeInsets.symmetric(horizontal: 10.wMin),
      constraints: BoxConstraints(
        minWidth: 58.wMin,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10.wMin),
        border: Border.all(
          color: quizPlayStyle.cTextSecondary,
          width: (0.8).wMin,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        spacing: 8.wMin,
        children: List.generate(words.length, (index) {
          if (words[index].isBlank) {
            return _buildStemWordsSingBlankWidget(words[index],
                isMeasureOnly: isMeasureOnly);
          }
          return Text(
            words[index].ass?.text ?? '',
            style: TextStyle(
              fontSize: 32.wMin,
              fontWeight: FontWeight.w600,
              color: quizPlayStyle.cTextPrimary,
              backgroundColor: words[index].ass?.isRead == true
                  ? quizPlayStyle.cTextBrand.withValues(alpha: 0.8)
                  : Colors.transparent,
            ),
          );
        }),
      ),
    );
  }

  /// 构建填空位中的提示文本
  Widget _buildBlankHintWidget(List<String> hintTexts, Color textColor) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(hintTexts.length, (index) {
        return AutoSizeText(
          hintTexts[index],
          minFontSize: 4,
          maxLines: 1,
          style: TextStyle(
            fontSize: index == 0 ? 18.wMin : 12.wMin,
            fontWeight: index == 0 ? FontWeight.w500 : FontWeight.w400,
            color: textColor,
          ),
        );
      }),
    );
  }

  Widget _buildStemWordsSingBlankWidget(
    _SentencePyramidStemAss word, {
    List<String> hintTexts = const [],
    bool isMeasureOnly = false,
  }) {
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;

    Color bgColor = Colors.transparent;
    Color borderColor = quizPlayStyle.cBorderDefault;
    bool isCurrentPendingBlank = identical(word, _getCurrentPendingBlank());

    // 是否正确
    bool isCorrect = _isBlankFilledCorrectly(word);

    if (word.isError) {
      borderColor = quizPlayStyle.cSurfaceError;
    } else if (word.filledOption != null && isCorrect) {
      borderColor = quizPlayStyle.cSurfaceSuccess;
      bgColor = quizPlayStyle.cSurfaceSuccess.withValues(alpha: 0.12);
    } else if (word.isTouched) {
      borderColor = quizPlayStyle.cSurfaceBrand;
      bgColor = quizPlayStyle.cSurfaceBrand.withValues(alpha: 0.12);
    } else if (isCurrentPendingBlank) {
      borderColor = quizPlayStyle.cSurfaceBrand;
      bgColor = quizPlayStyle.cSurfaceBrand.withValues(alpha: 0.12);
    }

    Widget blankBody = ErrShakeWidget(
      shakeOffset: 5,
      scaleOneTime: false,
      shakeCount: 3,
      showAnimation: true,
      shakeDuration: const Duration(milliseconds: 300),
      shake: word.isError,
      scale: false,
      child: AnimatedScale(
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        scale: word.isTouched ? 1.04 : 1,
        child: DottedBorder(
          borderType: BorderType.RRect,
          dashPattern: [4.wMin, word.isComplete ? 0 : 2.wMin],
          color: borderColor,
          strokeWidth: 1.5.wMin,
          padding: EdgeInsets.zero,
          radius: Radius.circular(10.wMin),
          child: Container(
            key: isMeasureOnly ? null : word.key,
            height: 58.wMin,
            padding: EdgeInsets.symmetric(horizontal: 10.wMin),
            alignment: Alignment.center,
            constraints: BoxConstraints(
              minWidth: 150.wMin,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10.wMin),
              color: bgColor,
            ),
            child: isCorrect
                ? Text(
                    word.filledOption?.option?.text ?? '',
                    style: TextStyle(
                      fontSize: 32.wMin,
                      fontWeight: FontWeight.w600,
                      color: quizPlayStyle.cTextPrimary,
                      backgroundColor: word.ass?.isRead == true
                          ? quizPlayStyle.cTextBrand.withValues(alpha: 0.8)
                          : Colors.transparent,
                    ),
                  )
                : _buildBlankHintWidget(hintTexts, borderColor),
          ),
        ),
      ),
    );
    if (isMeasureOnly) return blankBody;
    return TestBoxWidget(
      id: '${widget.data?.type ?? 'unknown'}_blank_slot_${word.position}',
      label: word.correctAnswer?.text ?? '',
      child: blankBody,
    );
  }

  Widget _buildOptionListWidget() {
    return Container(
      margin: EdgeInsets.only(top: 32.wMin),
      child: Wrap(
        spacing: 10.wMin,
        runSpacing: 10.wMin,
        children: List.generate(optionList.length, (index) {
          return _buildOptionItemWidget(optionList[index]);
        }),
      ),
    );
  }

  Widget _buildOptionItemWidget(_SentencePyramidOption option) {
    return Stack(
      children: [
        Opacity(
          opacity: option.dragOffset != null ? 0.6 : 0,
          child: _buildOptionItemBodyWidget(option),
        ),
        TestBoxWidget(
          id: '${widget.data?.type ?? 'unknown'}_sentence_card_drag_${option.position}',
          label: option.option?.text ?? '',
          child: ErrShakeWidget(
            shakeOffset: 5,
            scaleOneTime: false,
            shakeCount: 3,
            showAnimation: true,
            shakeDuration: const Duration(milliseconds: 300),
            shake: option.isError,
            scale: false,
            child: GestureDetector(
              onTap: () async {
                if (option.isSelected || option.isAnimating) return;
                await _animateClickFillOption(option);
              },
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
                cleanEnterStatus();
                option.dragOffset = null;
                if (mounted) setState(() {});
              },
              key: option.key,
              child: AnimatedContainer(
                duration: option.isAnimating
                    ? const Duration(milliseconds: 180)
                    : Duration.zero,
                curve: Curves.easeOutCubic,
                transform: Matrix4.translationValues(
                  option.dragOffset?.dx ?? 0,
                  option.dragOffset?.dy ?? 0,
                  0,
                ),
                transformAlignment: Alignment.topLeft,
                child: _buildOptionItemBodyWidget(option),
              ),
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
    if (option.isError) {
      bgColor = quizPlayStyle.cSurfaceError.withValues(alpha: 0.2);
      borderColor = quizPlayStyle.cSurfaceError.withValues(alpha: 0.55);
    } else if (option.isSelected) {
      bgColor = quizPlayStyle.cSurfaceSuccess.withValues(alpha: 0.12);
      borderColor = quizPlayStyle.cSurfaceSuccess.withValues(alpha: 0.2);
      textColor = quizPlayStyle.cTextPrimary.withValues(alpha: 0.6);
    }

    return Container(
      height: 58.wMin,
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
            option.option?.text ?? '',
            style: TextStyle(
              fontSize: 32.wMin,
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

  /// 隐藏测量层对应的 key，只用于重新计算统一宽度。
  GlobalKey? measureKey;
  QuizModelStems? stem;
  List<_SentencePyramidStemGroup>? senAss;
  TipsVideoWidgetController? videoController;

  /// 当前音频是否正在播放，只用于音频按钮状态与字幕高亮。
  bool isAudioPlaying = false;

  /// 当前是否需要阻塞待填空位，避免自动播放期间继续作答。
  bool isBlockingPendingBlank = false;

  /// 是否有未完成的填空
  bool get hasUncompletedBlank =>
      senAss?.any((element) =>
          element.words.any((ass) => ass.isBlank && !ass.isComplete)) ??
      false;

  _SentencePyramidStem({
    this.key,
    this.measureKey,
    this.stem,
    this.senAss,
    this.videoController,
  });
}

class _SentencePyramidStemGroup {
  List<_SentencePyramidStemAss> words;
  QuizModelStemSlot? slot;

  _SentencePyramidStemGroup({
    required this.words,
    this.slot,
  });
}

class _SentencePyramidStemAss {
  /// 每个组的单词或短语
  AssBlankSubtitle? ass;
  GlobalKey? key;

  /// 当前的位置
  int? position;

  /// 是否是填空
  bool isBlank;

  /// 是否完成
  bool isComplete = false;

  /// 正确答案
  QuizModelOptions? correctAnswer;

  /// 填充的选项
  _SentencePyramidOption? filledOption;

  /// 是否被触碰
  bool isTouched = false;

  /// 是否处于错误反馈态
  bool isError = false;

  _SentencePyramidStemAss({
    this.ass,
    this.key,
    this.position,
    this.isBlank = false,
    this.correctAnswer,
  });
}

class _SentencePyramidOption {
  QuizModelOptions? option;
  GlobalKey? key;

  /// 当前的位置
  int? position;

  /// 拖动偏移量 为null说明未拖动
  Offset? dragOffset;

  /// 点击填充时是否正在执行吸附动画
  bool isAnimating = false;

  /// 是否处于错误反馈态
  bool isError = false;

  /// 已经被选择
  bool isSelected = false;

  _SentencePyramidOption({
    this.option,
    this.key,
    this.position,
  });
}

class _SentencePyramidTrailingSplit {
  /// 去掉尾标点后的内容分组。
  final _SentencePyramidStemGroup contentGroup;

  /// 独立拆出的尾标点分组。
  final _SentencePyramidStemGroup punctuationGroup;

  const _SentencePyramidTrailingSplit({
    required this.contentGroup,
    required this.punctuationGroup,
  });
}
