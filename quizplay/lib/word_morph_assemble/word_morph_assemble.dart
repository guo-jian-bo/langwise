import 'dart:async';

import 'package:audio_player_ex/audio_player_ex.dart';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/material.dart';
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

class WordMorphAssemble extends StatefulWidget {
  final QuizModel? data;
  final QuizPlayListener? listener;

  /// 构词拼回
  const WordMorphAssemble({super.key, this.data, this.listener});

  @override
  State<WordMorphAssemble> createState() => _WordMorphAssembleState();
}

class _WordMorphAssembleState extends State<WordMorphAssemble> {
  /// 构词占位符正则，如 `{{1}}`
  static final RegExp _stemPositionRegExp = RegExp(r'\{\{(\d+)\}\}');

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
  bool isDemo = true;

  QuizModelConfig? quizModelConfig;

  /// 当前需要填写的题干下标。
  int currentPendingStemIndex = -1;

  /// 当前左侧媒资区选中的题干下标。
  int selectedStemIndex = -1;

  /// 题干运行时解析结果
  List<_WordMorphAssembleData> stemList = [];

  /// 所有选项
  List<_WordMorphAssembleOption> optionList = [];

  /// 是否全部完成
  bool isAllComplete = false;

  /// 左侧媒资区轻微放大复位定时器。
  Timer? _imageScaleResetTimer;

  /// 左侧媒资区当前是否处于轻微放大态。
  bool _isImageScaling = false;

  /// 成功提示音播放期间，禁用左侧视频区域点击。
  bool _isSuccessFeedbackPlaying = false;

  /// 用于拦截音频按钮触发的父级题干点击事件。
  int? _suppressedStemTapIndex;

  @override
  void initState() {
    super.initState();
    logModel.exerciseId = widget.data?.uid;
    initData();
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      isDemo = QuizPlayConfig.of(context).isDemo;
      stateListener();

      initDefaultStemData();

      _playInitialStemAudio();
    });
  }

  void stateListener() {
    if (isDemo) return;
    if (!mounted) return;
    stateController = QuizPlayConfig.of(context)
        .stateController
        ?.stream
        .listen((state) async {
      if (state == QuizStateType.pauseAllState) {
        audioPlayerEx.stop();
      }
    });
  }

  @override
  void dispose() {
    try {
      _imageScaleResetTimer?.cancel();
      stateController?.cancel();
      audioPlayerEx.dispose();
    } catch (_) {}
    super.dispose();
  }

  Future<void> initData() async {
    logModel.startTime = DateTime.now();
    if (mounted) widget.listener?.onStep?.call(logModel);

    if (widget.data == null) return;
    quizModelConfig = widget.data?.config;
    List<QuizModelStems?> stems = widget.data!.stems ?? [];
    if (stems.isEmpty) return;

    List<QuizModelOptions?> options = widget.data!.options ?? [];

    for (int i = 0; i < options.length; i++) {
      if (options[i] == null) continue;
      if ((options[i]?.positions ?? []).isEmpty) continue;
      int position = options[i]?.positions?.first ?? 0;
      optionList.add(_WordMorphAssembleOption(
        option: options[i],
        key: GlobalKey(),
        position: position,
      ));
    }

    optionList.shuffle();

    stemList = _buildStemList(stems: stems, options: options);
    if (mounted) setState(() {});
  }

  /// 把后端 `stems + options` 解析成页面运行时数据。
  List<_WordMorphAssembleData> _buildStemList(
      {required List<QuizModelStems?> stems,
      required List<QuizModelOptions?> options}) {
    bool isVideo = quizModelConfig?.stemIsVideo == true ||
        quizModelConfig?.stemIsVideoText == true;

    /// position 对应的正确词素文本。
    final Map<int, String> positionTextMap = _buildPositionTextMap(options);

    /// 所有题干中最完整的一条骨架，用于补齐透明占位，保证每行列数一致。
    final List<_WordMorphAssembleTextData> referenceWords =
        _normalizeReferenceWordsPosition(_buildReferenceWords(
            stems: stems, positionTextMap: positionTextMap));
    final List<_WordMorphAssembleData> resp = [];
    for (int i = 0; i < stems.length; i++) {
      final QuizModelStems? stem = stems[i];
      if (stem == null) continue;

      /// 当前题干是否真的存在可播放的视频资源。
      bool hasPlayableVideo = stem.video?.hasPlayableSource == true;
      final List<_WordMorphAssembleTextData> currentWords = _buildWords(
          text: stem.text, positionTextMap: positionTextMap, slots: stem.slots);
      resp.add(
        _WordMorphAssembleData(
            stem: stem,
            videoController: isVideo && hasPlayableVideo
                ? TipsVideoWidgetController()
                : null,
            words: _alignWordsToReference(
                words: currentWords, referenceWords: referenceWords)),
      );
    }
    return resp;
  }

  /// 汇总每个 position 对应的标准词素文本。
  Map<int, String> _buildPositionTextMap(List<QuizModelOptions?> options) {
    final Map<int, String> positionTextMap = {};
    for (int i = 0; i < options.length; i++) {
      final QuizModelOptions? option = options[i];
      if (option == null) continue;
      final String optionText = option.text ?? '';
      if (optionText.isEmpty) continue;
      final List<int?> positionList = option.positions ?? [];
      for (int j = 0; j < positionList.length; j++) {
        final int? position = positionList[j];
        if (position == null) continue;
        positionTextMap[position] ??= optionText;
      }
    }
    return positionTextMap;
  }

  /// 把一条如 `{{1}}nation{{2}}` 的题干拆成顺序片段。
  List<_WordMorphAssembleTextData> _buildWords(
      {required String? text,
      required Map<int, String> positionTextMap,
      List<QuizModelStemSlot?>? slots}) {
    final List<_WordMorphAssembleTextData> words = [];
    final String sourceText = text ?? '';
    if (sourceText.isEmpty) return words;
    int currentIndex = 0;
    final Iterable<RegExpMatch> matches =
        _stemPositionRegExp.allMatches(sourceText);
    for (final RegExpMatch match in matches) {
      final int start = match.start;
      final int end = match.end;
      if (start > currentIndex) {
        final String staticText = sourceText.substring(currentIndex, start);
        if (staticText.isNotEmpty) {
          words.add(_WordMorphAssembleTextData(
              text: staticText, isFillIn: false, key: GlobalKey()));
        }
      }
      final int? position = int.tryParse(match.group(1) ?? '');
      words.add(_WordMorphAssembleTextData(
          text: position == null ? '' : (positionTextMap[position] ?? ''),
          isFillIn: true,
          position: position,
          key: GlobalKey()));
      currentIndex = end;
    }
    if (currentIndex < sourceText.length) {
      final String staticText = sourceText.substring(currentIndex);
      if (staticText.isNotEmpty) {
        words.add(_WordMorphAssembleTextData(
            text: staticText, isFillIn: false, key: GlobalKey()));
      }
    }
    if (words.isEmpty) {
      words.add(_WordMorphAssembleTextData(
          text: sourceText, isFillIn: false, key: GlobalKey()));
    }
    _bindWordSlots(words: words, slots: slots);
    return words;
  }

  /// 当前题干是否存在可用的题干音频资源。
  bool hasStemAudio(_WordMorphAssembleData stem) {
    if (stem.stem?.audioFileUrl?.isNotEmpty == true) return true;
    if (stem.stem?.audioUrl?.isNotEmpty == true) return true;
    return false;
  }

  /// 按题干词素顺序向后消费 `slots`，并用 `slot.text` 精确绑定片段。
  void _bindWordSlots(
      {required List<_WordMorphAssembleTextData> words,
      List<QuizModelStemSlot?>? slots}) {
    if (words.isEmpty || (slots ?? []).isEmpty) return;
    int nextSlotIndex = 0;
    for (int i = 0; i < words.length; i++) {
      final int matchedSlotIndex = _findMatchedSlotIndex(
          word: words[i], slots: slots!, startIndex: nextSlotIndex);
      if (matchedSlotIndex < 0) continue;
      words[i].slot = slots[matchedSlotIndex];
      nextSlotIndex = matchedSlotIndex + 1;
    }
  }

  /// 从当前位置开始，顺序查找与当前词块文本一致的 `slot`。
  int _findMatchedSlotIndex(
      {required _WordMorphAssembleTextData word,
      required List<QuizModelStemSlot?> slots,
      required int startIndex}) {
    for (int i = startIndex; i < slots.length; i++) {
      if (_isMatchedWordSlotText(word: word, slot: slots[i])) return i;
    }
    return -1;
  }

  /// 判断词块真实文本是否与 `slot.text` 为同一词素。
  bool _isMatchedWordSlotText(
      {required _WordMorphAssembleTextData word, QuizModelStemSlot? slot}) {
    if (slot == null) return false;
    final String wordText = word.text ?? '';
    if (wordText.isEmpty) return false;
    return slot.text == wordText;
  }

  /// 找出所有题干里最完整的一行，作为统一列宽骨架。
  List<_WordMorphAssembleTextData> _buildReferenceWords(
      {required List<QuizModelStems?> stems,
      required Map<int, String> positionTextMap}) {
    List<_WordMorphAssembleTextData> referenceWords = [];
    for (int i = 0; i < stems.length; i++) {
      final List<_WordMorphAssembleTextData> currentWords = _buildWords(
          text: stems[i]?.text,
          positionTextMap: positionTextMap,
          slots: stems[i]?.slots);
      if (currentWords.length < referenceWords.length) continue;
      if (currentWords.length == referenceWords.length &&
          _countFillInWords(currentWords) <=
              _countFillInWords(referenceWords)) {
        continue;
      }
      referenceWords = currentWords;
    }
    return referenceWords;
  }

  /// 给参考骨架中的填空补齐 position，保证列级联动时一定有稳定编号。
  List<_WordMorphAssembleTextData> _normalizeReferenceWordsPosition(
      List<_WordMorphAssembleTextData> referenceWords) {
    int fallbackPosition = 0;
    for (int i = 0; i < referenceWords.length; i++) {
      if (!referenceWords[i].isFillIn) continue;
      referenceWords[i].position ??= ++fallbackPosition;
    }
    return referenceWords;
  }

  /// 按统一骨架补齐透明占位，保证每行的片段数完全一致。
  List<_WordMorphAssembleTextData> _alignWordsToReference(
      {required List<_WordMorphAssembleTextData> words,
      required List<_WordMorphAssembleTextData> referenceWords}) {
    if (referenceWords.isEmpty) return words;
    final List<_WordMorphAssembleTextData> alignedWords = [];
    int currentIndex = 0;
    for (int i = 0; i < referenceWords.length; i++) {
      final _WordMorphAssembleTextData referenceWord = referenceWords[i];
      final _WordMorphAssembleTextData? currentWord =
          currentIndex < words.length ? words[currentIndex] : null;
      if (_isSameWordStructure(currentWord, referenceWord)) {
        final _WordMorphAssembleTextData matchedWord = currentWord!;
        if (matchedWord.isFillIn) {
          matchedWord.position ??= referenceWord.position;
        }
        alignedWords.add(matchedWord);
        currentIndex++;
        continue;
      }
      alignedWords.add(_buildTransparentWord(referenceWord));
    }
    return alignedWords;
  }

  /// 判断当前片段是否和统一骨架中的同列片段一致。
  bool _isSameWordStructure(_WordMorphAssembleTextData? currentWord,
      _WordMorphAssembleTextData referenceWord) {
    if (currentWord == null) return false;
    if (currentWord.isFillIn != referenceWord.isFillIn) return false;
    if (currentWord.isFillIn) {
      return currentWord.position == referenceWord.position;
    }
    return currentWord.text == referenceWord.text;
  }

  /// 生成透明占位片段，用于补齐缺失列。
  _WordMorphAssembleTextData _buildTransparentWord(
      _WordMorphAssembleTextData referenceWord) {
    return _WordMorphAssembleTextData(
      text: referenceWord.text,
      key: GlobalKey(),
      isTransparent: true,
      isFillIn: referenceWord.isFillIn,
      position: referenceWord.position,
      slot: referenceWord.slot,
    );
  }

  /// 统计题干中的真实填空数量，用于选择最完整骨架。
  int _countFillInWords(List<_WordMorphAssembleTextData> words) {
    return words.where((element) => element.isFillIn).length;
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

  /// 获取初始化时允许自动播放的题干下标，仅允许第一句且其本身无填空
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

  /// 页面初始化时自动播放当前选中的题干音频。
  void _playInitialStemAudio() {
    if (selectedStemIndex < 0) return;
    if (selectedStemIndex >= stemList.length) return;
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

  /// 切换左侧媒资区当前选中的题干。
  void _selectStem(int index) {
    if (index < 0) return;
    if (index >= stemList.length) return;
    selectedStemIndex = index;
    if (mounted) {
      setState(() {});
    }
  }

  /// 标记本次点击来自题干内的音频按钮，避免外层卡片点击同步触发视频播放。
  void _markSuppressStemTap(int index) {
    _suppressedStemTapIndex = index;
    Future.delayed(const Duration(milliseconds: 80), () {
      if (_suppressedStemTapIndex != index) return;
      _suppressedStemTapIndex = null;
    });
  }

  /// 消费一次由音频按钮带来的父级题干点击。
  bool _consumeSuppressedStemTap(int index) {
    if (_suppressedStemTapIndex != index) return false;
    _suppressedStemTapIndex = null;
    return true;
  }

  /// 滚动到当前待填空位
  void _scrollToCurrentPendingBlank() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      _WordMorphAssembleTextData? targetBlank = _getCurrentPendingBlank();
      BuildContext? blankContext = targetBlank?.key.currentContext;
      if (blankContext == null) return;
      if (Scrollable.maybeOf(blankContext) == null) return;
      await Scrollable.ensureVisible(
        blankContext,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        alignment: 0.5,
      );
    });
  }

  /// 获取当前强制填充的首个未完成填空
  _WordMorphAssembleTextData? _getCurrentPendingBlank() {
    if (stemList.any((element) => element.isBlockingPendingBlank)) return null;
    if (currentPendingStemIndex < 0) return null;
    if (currentPendingStemIndex >= stemList.length) return null;
    if (stemList[currentPendingStemIndex].isBlockingPendingBlank) return null;
    List<_WordMorphAssembleTextData> words =
        stemList[currentPendingStemIndex].words;
    for (int i = 0; i < words.length; i++) {
      if (!words[i].isFillIn) continue;
      if (words[i].isTransparent) continue;
      if (words[i].isComplete) continue;
      return words[i];
    }
    return null;
  }

  /// 根据目标填空返回同列所有待填充空位
  List<_WordMorphAssembleTextData> _getMatchedBlankByTarget(
      _WordMorphAssembleTextData? targetBlank) {
    if (targetBlank == null) return [];
    int? position = targetBlank.position;
    if (position == null) return [targetBlank];
    final List<_WordMorphAssembleTextData> matchedBlanks = [];
    for (int i = 0; i < stemList.length; i++) {
      final List<_WordMorphAssembleTextData> words = stemList[i].words;
      for (int j = 0; j < words.length; j++) {
        final _WordMorphAssembleTextData word = words[j];
        if (!word.isFillIn) continue;
        if (word.isTransparent) continue;
        if (word.isComplete) continue;
        if (word.position != position) continue;
        matchedBlanks.add(word);
      }
    }
    return matchedBlanks;
  }

  /// 判断当前拖拽选项是否命中强制填充的首个空位
  bool _isOptionTouchCurrentBlank(_WordMorphAssembleOption option) {
    _WordMorphAssembleTextData? targetBlank = _getCurrentPendingBlank();
    if (targetBlank == null) return false;
    RenderBox? optionRenderBox =
        option.key?.currentContext?.findRenderObject() as RenderBox?;
    RenderBox? blankRenderBox =
        targetBlank.key.currentContext?.findRenderObject() as RenderBox?;
    if (optionRenderBox == null || blankRenderBox == null) return false;
    Rect optionRect = (option.dragOffset ?? Offset.zero) & optionRenderBox.size;
    Offset blankOffsetInOption = optionRenderBox
        .globalToLocal(blankRenderBox.localToGlobal(Offset.zero));
    Rect blankRect = blankOffsetInOption & blankRenderBox.size;
    return optionRect.overlaps(blankRect);
  }

  /// 获取点击填充时选项需要移动到目标填空的偏移量
  Offset? _getClickFillTargetOffset(_WordMorphAssembleOption option) {
    _WordMorphAssembleTextData? targetBlank = _getCurrentPendingBlank();
    if (targetBlank == null) return null;
    RenderBox? optionRenderBox =
        option.key?.currentContext?.findRenderObject() as RenderBox?;
    RenderBox? blankRenderBox =
        targetBlank.key.currentContext?.findRenderObject() as RenderBox?;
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
  Future<void> _animateClickFillOption(_WordMorphAssembleOption option) async {
    if (option.isSelected || option.isAnimating) return;
    _WordMorphAssembleTextData? targetBlank = _getCurrentPendingBlank();
    if (targetBlank == null) return;
    bool isCorrect = option.position == targetBlank.position;
    if (!isCorrect) {
      await _submitOption(option, trigger: QuizLogTrigger.click);
      return;
    }
    Offset? targetOffset = _getClickFillTargetOffset(option);
    if (targetOffset == null) return;
    List<_WordMorphAssembleTextData> matchedBlanks =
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
  Future<void> _submitOption(_WordMorphAssembleOption option,
      {required String trigger}) async {
    if (option.isSelected) return;
    _WordMorphAssembleTextData? targetBlank = _getCurrentPendingBlank();
    if (targetBlank == null) return;
    List<_WordMorphAssembleTextData> matchedBlanks =
        _getMatchedBlankByTarget(targetBlank);
    if (matchedBlanks.isEmpty) return;
    bool isCorrect = option.position == targetBlank.position;

    logStep.startTime = DateTime.now();
    logStep.trigger = trigger;
    logStep.details = QuizLogStepDetails(
      target: option.option?.text ?? '',
      match: targetBlank.text ?? '',
    );

    for (int i = 0; i < matchedBlanks.length; i++) {
      matchedBlanks[i].isTouched = false;
      matchedBlanks[i].filledAnswer =
          isCorrect ? option.option?.text ?? '' : null;
      matchedBlanks[i].isError = false;
    }

    option.dragOffset = null;
    option.isSelected = isCorrect;
    if (mounted) setState(() {});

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

      /// 当前完成句子是否真的具备可自动播放的音频资源。
      bool canAutoPlayCompletedStemAudio = isCompletedStem &&
          !stemList[completedStemIndex].hasUncompletedBlank &&
          hasStemAudio(stemList[completedStemIndex]) &&
          quizModelConfig?.isStemAudioPermitted == true;
      if (isCompletedStem &&
          !stemList[completedStemIndex].hasUncompletedBlank) {
        _selectStem(completedStemIndex);
      }
      if (mounted) setState(() {});
      if (!isCompletedStem || stemList[completedStemIndex].hasUncompletedBlank) {
        _scrollToCurrentPendingBlank();
      }
      _triggerImageScaleAnimation();
      _isSuccessFeedbackPlaying = true;
      if (mounted) {
        setState(() {});
      }
      try {
        await AssetAudioUtils.playBingo(isPlay: !isDemo);
      } finally {
        _isSuccessFeedbackPlaying = false;
        if (mounted) {
          setState(() {});
        }
      }
      if (isCompletedStem &&
          !stemList[completedStemIndex].hasUncompletedBlank) {
        /// 正确反馈结束后，先立即推进到下一句待填空，再并行播放当前完成句的音频。
        if (_moveToNextPendingStem() && mounted) {
          setState(() {});
          _scrollToCurrentPendingBlank();
        }
        if (canAutoPlayCompletedStemAudio) {
          unawaited(playStemAudio(completedStemIndex,
              shouldMoveToNextPendingOnComplete: false,
              shouldUpdateSelectedStemIndex: true,
              shouldBlockPendingBlank: false));
        }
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
        matchedBlanks[i].filledAnswer = null;
        matchedBlanks[i].isError = false;
      }
      option.dragOffset = null;
      option.isError = false;
      option.isSelected = false;
      if (mounted) setState(() {});
    }

    _checkAllComplete();
    if (isAllComplete) {
      logModel.endTime = DateTime.now();
      widget.listener?.onLogMidwayReport?.call(logModel);
    }
  }

  /// 正确填充后，让左侧媒资区做一次轻微放大回弹。
  void _triggerImageScaleAnimation() {
    _imageScaleResetTimer?.cancel();
    _isImageScaling = true;
    if (mounted) {
      setState(() {});
    }
    _imageScaleResetTimer = Timer(const Duration(milliseconds: 300), () {
      _isImageScaling = false;
      if (mounted) {
        setState(() {});
      }
    });
  }

  void _clearStemHighlight() {
    for (int i = 0; i < stemList.length; i++) {
      stemList[i].isAudioPlaying = false;
      stemList[i].isBlockingPendingBlank = false;
    }
  }

  /// 播放指定句子音频
  Future<void> playStemAudio(int index,
      {bool shouldMoveToNextPendingOnComplete = false,
      bool shouldUpdateSelectedStemIndex = true,
      bool shouldBlockPendingBlank = true}) async {
    if (!mounted) return;
    if (isDemo) {
      if (shouldMoveToNextPendingOnComplete) {
        if (_moveToNextPendingStem() && mounted) {
          setState(() {});
          _scrollToCurrentPendingBlank();
        }
      }
      return;
    }
    if (quizModelConfig?.isStemAudioPermitted != true) {
      if (shouldMoveToNextPendingOnComplete) {
        if (_moveToNextPendingStem() && mounted) {
          setState(() {});
          _scrollToCurrentPendingBlank();
        }
      }
      return;
    }
    if (stemList.isEmpty) {
      if (shouldMoveToNextPendingOnComplete) {
        if (_moveToNextPendingStem() && mounted) {
          setState(() {});
          _scrollToCurrentPendingBlank();
        }
      }
      return;
    }
    if (index < 0) {
      if (shouldMoveToNextPendingOnComplete) {
        if (_moveToNextPendingStem() && mounted) {
          setState(() {});
          _scrollToCurrentPendingBlank();
        }
      }
      return;
    }
    if (index >= stemList.length) {
      if (shouldMoveToNextPendingOnComplete) {
        if (_moveToNextPendingStem() && mounted) {
          setState(() {});
          _scrollToCurrentPendingBlank();
        }
      }
      return;
    }
    _WordMorphAssembleData stem = stemList[index];
    if (!hasStemAudio(stem)) {
      if (shouldMoveToNextPendingOnComplete) {
        if (_moveToNextPendingStem() && mounted) {
          setState(() {});
          _scrollToCurrentPendingBlank();
        }
      }
      return;
    }
    if (!mounted) return;

    for (var element in stemList) {
      element.videoController?.stopAndReset();
    }

    final playSpeed = QuizPlayConfig.of(context).playSpeed;
    _clearStemHighlight();
    if (shouldUpdateSelectedStemIndex) {
      selectedStemIndex = index;
    }
    stem.isAudioPlaying = true;
    stem.isBlockingPendingBlank = shouldBlockPendingBlank;
    if (mounted) {
      setState(() {});
    }
    await audioPlayerEx
        .playFileOrNetSync(
      filePath: stem.stem?.audioFileUrl,
      url: stem.stem?.audioUrl,
      playbackRate: playSpeed,
    )
        .then((_) {
      stem.isAudioPlaying = false;
      stem.isBlockingPendingBlank = false;
      if (shouldMoveToNextPendingOnComplete) {
        _moveToNextPendingStem();
      }
      if (mounted) {
        setState(() {});
        if (shouldMoveToNextPendingOnComplete) {
          _scrollToCurrentPendingBlank();
        }
      }
    }).catchError((e) {
      stem.isAudioPlaying = false;
      stem.isBlockingPendingBlank = false;
      if (shouldMoveToNextPendingOnComplete) {
        _moveToNextPendingStem();
      }
      if (mounted) {
        setState(() {});
        if (shouldMoveToNextPendingOnComplete) {
          _scrollToCurrentPendingBlank();
        }
      }
    });
  }

  /// 播放选项音频
  void playOptionAudio(_WordMorphAssembleOption option) async {
    if (!mounted) return;
    if (isDemo) return;
    if (quizModelConfig?.isOptionAudioPermitted == false) return;
    if (option.option?.audioFileUrl == null &&
        option.option?.audioUrl == null) {
      return;
    }
    if (!mounted) return;
    final playSpeed = QuizPlayConfig.of(context).playSpeed;

    SingletonPlayFileOrNet.playFileOrNet(
      filePath: option.option?.audioFileUrl,
      url: option.option?.audioUrl,
      playbackRate: playSpeed,
      isMain: false,
    ).catchError((e) {});
  }

  /// 清除进入范围的状态
  void cleanEnterStatus() {
    for (int i = 0; i < stemList.length; i++) {
      if (!stemList[i].hasUncompletedBlank) continue;
      List<_WordMorphAssembleTextData> words = stemList[i].words;
      if (words.isEmpty) continue;
      for (int j = 0; j < words.length; j++) {
        _WordMorphAssembleTextData word = words[j];
        if (word.isTransparent) continue;
        if (!word.isFillIn) continue;
        if (word.isComplete) continue;
        word.isTouched = false;
      }
    }
    if (mounted) setState(() {});
  }

  /// 获取当前拖拽选项命中的最佳填空，并返回同 position 的全部可联动空位。
  List<_WordMorphAssembleTextData> getMatchedBlank(
      _WordMorphAssembleOption option) {
    if (!_isOptionTouchCurrentBlank(option)) return [];
    return _getMatchedBlankByTarget(_getCurrentPendingBlank());
  }

  /// 开始拖动选项
  void _startDragOption(
      _WordMorphAssembleOption option, DragStartDetails details) {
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
  void _dragOption(_WordMorphAssembleOption option, DragUpdateDetails details) {
    if (option.isSelected || option.isAnimating) return;

    option.dragOffset = (option.dragOffset ?? Offset.zero) + details.delta;

    cleanEnterStatus();
    if (mounted) setState(() {});
    List<_WordMorphAssembleTextData> matchedBlanks = getMatchedBlank(option);
    if (matchedBlanks.isEmpty) return;
    for (int i = 0; i < matchedBlanks.length; i++) {
      matchedBlanks[i].isTouched = true;
    }
    if (mounted) setState(() {});
  }

  /// 结束拖动选项
  Future<void> _endDragOption(
      _WordMorphAssembleOption option, DragEndDetails details) async {
    if (option.isSelected || option.isAnimating) return;
    List<_WordMorphAssembleTextData> matchedBlanks = getMatchedBlank(option);
    if (matchedBlanks.isEmpty) {
      cleanEnterStatus();
      option.dragOffset = null;
      if (mounted) setState(() {});
      return;
    }
    playOptionAudio(option);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SizedBox(
        width: double.infinity,
        height: double.infinity,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              spacing: 80.wMin,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (quizModelConfig?.stemIsText != true) _buildImageWidget(),
                Container(
                  constraints: BoxConstraints(maxWidth: 1300.wMin),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: _buildStemListWidget(),
                  ),
                ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 80.wMin,
              children: [
                if (quizModelConfig?.stemIsText != true)
                  SizedBox(width: 400.wMin),
                Container(
                  constraints: BoxConstraints(maxWidth: 1300.wMin),
                  child: _buildOptionListWidget(),
                ),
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

  Widget _buildImageWidget() {
    if (quizModelConfig?.stemIsText == true) return const SizedBox.shrink();
    if (stemList.isEmpty) return Container();
    if (selectedStemIndex < 0) return Container();
    if (selectedStemIndex >= stemList.length) return Container();
    _WordMorphAssembleData stem = stemList[selectedStemIndex];

    /// 当前左侧句子是否真的具备可播放的视频资源。
    bool hasPlayableVideo = stem.stem?.video?.hasPlayableSource == true &&
        stem.videoController != null;

    if (quizModelConfig?.stemIsVideo == true ||
        quizModelConfig?.stemIsVideoText == true) {
      if (!hasPlayableVideo) {
        return AnimatedScale(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          scale: _isImageScaling ? 1.04 : 1,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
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
              onPlay: () {},
            ),
          ),
        );
      }
      return AnimatedScale(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        scale: _isImageScaling ? 1.04 : 1,
        child: AbsorbPointer(
          absorbing: _isSuccessFeedbackPlaying,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: TipsVideoWidget(
              key: ValueKey(stem.stem?.video?.videoUrl ?? ""),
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
              controller: stem.videoController,
              onWillPlay: () async {
                await audioPlayerEx.stop();
                _clearStemHighlight();
              },
            ),
          ),
        ),
      );
    }

    return AnimatedScale(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      scale: _isImageScaling ? 1.04 : 1,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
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
          testLabel: stem.words
              .map((item) => item.text ?? '')
              .where((item) => item.isNotEmpty)
              .join(' '),
        ),
      ),
    );
  }

  Widget _buildStemListWidget() {
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(vertical: 32.wMin),
      child: Column(
        spacing: 16.wMin,
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.generate(stemList.length, (index) {
          return _buildStemItemWidget(stemList[index], index);
        }),
      ),
    );
  }

  Widget _buildStemItemWidget(_WordMorphAssembleData stem, int index) {
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
    bool isSelected = selectedStemIndex == index;
    bool isPendingStem = currentPendingStemIndex == index;
    bool isCompletedStem = !stem.hasUncompletedBlank;
    bool showPlayButton =
        quizModelConfig?.isStemAudioPermitted == true && hasStemAudio(stem);
    bool canPlayStemAudio = showPlayButton && isCompletedStem;
    bool shouldDimStem = !isSelected && !isCompletedStem && !isPendingStem;
    Color bgColor = quizPlayStyle.cSurfaceThin;
    Color borderColor = quizPlayStyle.cBorderSubtle;

    if (isSelected) {
      bgColor = quizPlayStyle.cSurfaceSuccess.withValues(alpha: 0.2);
      borderColor = quizPlayStyle.cSurfaceSuccess.withValues(alpha: 0.6);
    } else if (isCompletedStem) {
      bgColor = quizPlayStyle.cSurfaceSuccess.withValues(alpha: 0.12);
      borderColor = quizPlayStyle.cSurfaceSuccess.withValues(alpha: 0.2);
    }

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
      opacity: shouldDimStem ? 0.6 : 1,
      child: TestBoxWidget(
        id: '${widget.data?.type ?? 'unknown'}_sentence_card_$index',
        label: stem.words
            .map((item) => item.text ?? '')
            .where((item) => item.isNotEmpty)
            .join(' '),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: !isCompletedStem
              ? null
              : () async {
                  if (_consumeSuppressedStemTap(index)) return;
                  _selectStem(index);
                  if (quizModelConfig?.stemIsText == true ||
                      !canPlayStemAudio) {
                    return;
                  }
                  await playStemAudio(index,
                      shouldMoveToNextPendingOnComplete: false,
                      shouldUpdateSelectedStemIndex: true,
                      shouldBlockPendingBlank: false);
                },
          child: DottedBorder(
            borderType: BorderType.RRect,
            dashPattern: [5.wMin, !stem.hasUncompletedBlank ? 0 : 3.wMin],
            color: borderColor,
            strokeWidth: 1.wMin,
            padding: EdgeInsets.zero,
            radius: Radius.circular(24.wMin),
            child: Container(
              padding: EdgeInsets.all(16.wMin),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24.wMin),
                color: bgColor,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    margin: EdgeInsets.only(bottom: 4.wMin),
                    child: _buildStemItemNumberWidget(stem, index),
                  ),
                  SizedBox(width: 10.wMin),
                  _buildStemItemWordsWidget(stem, index),
                  if (showPlayButton) SizedBox(width: 10.wMin),
                  if (showPlayButton)
                    Container(
                      margin: EdgeInsets.only(bottom: 4.wMin),
                      child: _buildStemItemPlayButton(stem, index),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// 构建词块左侧状态位：未完成显示编号，已完成显示成功图标。
  Widget _buildStemItemNumberWidget(_WordMorphAssembleData stem, int index) {
    if (!stem.hasUncompletedBlank) {
      return Container(
        width: 48.wMin,
        height: 48.wMin,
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
    return DottedBorder(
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
    );
  }

  /// 构建词块尾部播放按钮，未完成时保持禁用态。
  Widget _buildStemItemPlayButton(_WordMorphAssembleData stem, int index) {
    bool canPlay = !stem.hasUncompletedBlank;
    return Opacity(
      opacity: canPlay ? 1 : 0.6,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (_) {
          _markSuppressStemTap(index);
        },
        child: PlayIconButton(
          size: 48.wMin,
          playing: stem.isAudioPlaying,
          testId: '${widget.data?.type ?? 'unknown'}_play_audio_button_$index',
          testLabel: stem.words
              .map((item) => item.text ?? '')
              .where((item) => item.isNotEmpty)
              .join(' '),
          onTap: !canPlay
              ? null
              : () {
                  playStemAudio(index,
                      shouldMoveToNextPendingOnComplete: false,
                      shouldUpdateSelectedStemIndex: true,
                      shouldBlockPendingBlank: false);
                },
        ),
      ),
    );
  }

  Widget _buildStemItemWordsWidget(_WordMorphAssembleData stem, int senIndex) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: 12.wMin,
      children: List.generate(stem.words.length, (index) {
        if (stem.words[index].isFillIn) {
          return _buildStemItemWordsBlankWidget(stem.words[index]);
        }
        return _buildStemItemWordsTextWidget(stem.words[index]);
      }),
    );
  }

  /// 获取当前词块的标题文本，只使用 `categoryName`，没有则不显示。
  List<String> _getStemWordTitleTexts(_WordMorphAssembleTextData word) {
    final List<QuizModelGloss> titleGlossList =
        LanguageTextUtils.getLearningLangText(context, word.slot?.categoryName);
    return titleGlossList
        .map((item) => item.text ?? '')
        .where((item) => item.isNotEmpty)
        .toList();
  }

  /// 判断词块提示是否需要展示到顶部。
  bool _shouldShowStemWordTitleOnTop(_WordMorphAssembleTextData word) {
    if (!word.isFillIn) return true;
    return word.isComplete && word.filledAnswer != null;
  }

  /// 构建词块顶部标题。
  Widget _buildStemWordTitleWidget(List<String> titleTexts) {
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(titleTexts.length, (index) {
        return AutoSizeText(
          titleTexts[index],
          minFontSize: 4,
          maxLines: 1,
          style: TextStyle(
            fontSize: 16.wMin,
            fontWeight: FontWeight.w400,
            color: quizPlayStyle.cTextTertiary,
          ),
        );
      }),
    );
  }

  /// 构建填空位内的提示标题。
  Widget _buildStemBlankHintWidget(List<String> hintTexts, Color textColor) {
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

  /// 判断当前词素列是否已经完成，用于控制透明补位何时跟随扩宽。
  bool _isStemBlankPositionComplete(_WordMorphAssembleTextData word) {
    if (word.position == null) {
      return word.isComplete && word.filledAnswer != null;
    }
    for (int i = 0; i < stemList.length; i++) {
      final List<_WordMorphAssembleTextData> words = stemList[i].words;
      for (int j = 0; j < words.length; j++) {
        if (!words[j].isFillIn) continue;
        if (words[j].isTransparent) continue;
        if (words[j].position != word.position) continue;
        if (words[j].isComplete && words[j].filledAnswer != null) {
          return true;
        }
      }
    }
    return false;
  }

  /// 包装单个词块的顶部标题和主体内容。
  Widget _buildStemWordItemWidget({
    required _WordMorphAssembleTextData word,
    required Widget child,
  }) {
    final List<String> titleTexts = _getStemWordTitleTexts(word);
    final bool shouldShowTitleOnTop = _shouldShowStemWordTitleOnTop(word);
    final Widget content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (titleTexts.isNotEmpty)
          Visibility(
            visible: shouldShowTitleOnTop,
            maintainAnimation: true,
            maintainSize: true,
            maintainState: true,
            child: _buildStemWordTitleWidget(titleTexts),
          ),
        if (titleTexts.isNotEmpty) SizedBox(height: 4.wMin),
        child,
      ],
    );
    if (!word.isTransparent) return content;
    return Opacity(opacity: 0, child: content);
  }

  Widget _buildStemItemWordsTextWidget(_WordMorphAssembleTextData word) {
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
    return _buildStemWordItemWidget(
      word: word,
      child: Container(
        height: 58.wMin,
        padding: EdgeInsets.symmetric(horizontal: 10.wMin),
        constraints: BoxConstraints(
          minWidth: 100.wMin,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10.wMin),
          border: Border.all(
            color: quizPlayStyle.cTextSecondary,
            width: (0.8).wMin,
          ),
        ),
        child: AutoSizeText(
          word.text ?? '',
          maxLines: 4,
          style: TextStyle(
            fontSize: 36.wMin,
            fontWeight: FontWeight.w600,
            color: quizPlayStyle.cTextPrimary,
          ),
        ),
      ),
    );
  }

  Widget _buildStemItemWordsBlankWidget(_WordMorphAssembleTextData word) {
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;

    /// 是否完成
    bool isComplete = word.isComplete && word.filledAnswer != null;
    bool isPositionComplete = _isStemBlankPositionComplete(word);
    bool isCurrentPendingBlank = identical(word, _getCurrentPendingBlank());
    List<String> titleTexts = _getStemWordTitleTexts(word);
    bool shouldShowTitleOnTop = _shouldShowStemWordTitleOnTop(word);

    Color bgColor = Colors.transparent;
    Color borderColor = quizPlayStyle.cBorderDefault;

    // 是否正确
    bool isCorrect = word.filledAnswer == word.text;

    if (word.isError) {
      borderColor = quizPlayStyle.cSurfaceError;
    } else if (word.filledAnswer != null && isCorrect) {
      borderColor = quizPlayStyle.cSurfaceSuccess;
      bgColor = quizPlayStyle.cSurfaceSuccess.withValues(alpha: 0.12);
    } else if (word.isTouched) {
      borderColor = quizPlayStyle.cSurfaceBrand;
      bgColor = quizPlayStyle.cSurfaceBrand.withValues(alpha: 0.12);
    } else if (isCurrentPendingBlank) {
      borderColor = quizPlayStyle.cSurfaceBrand;
      bgColor = quizPlayStyle.cSurfaceBrand.withValues(alpha: 0.12);
    }

    final Widget blankBody = ErrShakeWidget(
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
            key: word.key,
            height: 58.wMin,
            padding: EdgeInsets.symmetric(horizontal: 10.wMin),
            alignment: Alignment.center,
            constraints: BoxConstraints(
              minWidth: 100.wMin,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10.wMin),
              color: bgColor,
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (isPositionComplete)
                  Opacity(
                    opacity: isComplete ? 1 : 0,
                    child: Text(
                      word.text ?? '',
                      maxLines: 4,
                      style: TextStyle(
                        fontSize: 36.wMin,
                        fontWeight: FontWeight.w600,
                        color: quizPlayStyle.cTextPrimary,
                      ),
                    ),
                  ),
                if (!isComplete)
                  _buildStemBlankHintWidget(
                    shouldShowTitleOnTop ? const [] : titleTexts,
                    borderColor,
                  ),
              ],
            ),
          ),
        ),
      ),
    );

    return TestBoxWidget(
      id: '${widget.data?.type ?? 'unknown'}_blank_slot_${word.position}',
      label: word.text ?? '',
      child: _buildStemWordItemWidget(
        word: word,
        child: blankBody,
      ),
    );
  }

  /// 选项列表
  Widget _buildOptionListWidget() {
    return Wrap(
      spacing: 10.wMin,
      runSpacing: 10.wMin,
      children: List.generate(optionList.length, (index) {
        return _buildOptionItemWidget(optionList[index]);
      }),
    );
  }

  Widget _buildOptionItemWidget(_WordMorphAssembleOption option) {
    return Stack(
      children: [
        Opacity(
          opacity: option.dragOffset != null ? 0.6 : 0,
          child: _buildOptionItemBodyWidget(option),
        ),
        TestBoxWidget(
          id: '${widget.data?.type ?? 'unknown'}_word_morph_drag_${option.position}',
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

  Widget _buildOptionItemBodyWidget(_WordMorphAssembleOption option) {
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

class _WordMorphAssembleData {
  /// 当前题干数据
  QuizModelStems? stem;

  /// 当前题干拆分后的词素片段列表
  List<_WordMorphAssembleTextData> words;

  /// 当前题干音频是否正在播放。
  bool isAudioPlaying = false;

  /// 当前播放是否需要阻断待填空逻辑
  bool isBlockingPendingBlank = false;

  /// 视频播放控制器
  TipsVideoWidgetController? videoController;

  /// 是否仍有真实填空未完成。
  bool get hasUncompletedBlank => words.any((element) =>
      element.isFillIn && !element.isTransparent && !element.isComplete);

  String get stemText => words.map((element) => element.text ?? '').join('');

  _WordMorphAssembleData({
    this.stem,
    required this.words,
    this.videoController,
  });
}

class _WordMorphAssembleTextData {
  /// 当前文字 或 正确答案
  String? text;

  /// 当前片段节点 key
  GlobalKey key;

  /// 是否被触碰
  bool isTouched = false;

  /// 是否是透明空白
  bool isTransparent;

  /// 是否是填题
  bool isFillIn;

  /// 是否完成
  bool isComplete = false;

  /// 填充的选项
  String? filledAnswer;

  /// 当前位置
  int? position;

  /// 当前词块对应的词素槽位
  QuizModelStemSlot? slot;

  /// 是否处于错误反馈态
  bool isError = false;

  _WordMorphAssembleTextData({
    this.text,
    required this.key,
    this.isTransparent = false,
    this.isFillIn = false,
    this.position,
    this.slot,
  });
}

class _WordMorphAssembleOption {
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

  _WordMorphAssembleOption({
    this.option,
    this.key,
    this.position,
  });
}
