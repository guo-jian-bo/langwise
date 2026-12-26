import 'dart:async';

import 'package:audio_player_ex/audio_player_ex.dart';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/material.dart';
import 'package:quiz_play/quiz_play.dart';
import 'package:ui_essentials/ui_essentials.dart';

import '../component/errShakeWidget.dart';
import '../component/play_icon_button.dart';
import '../component/quiz_next_button_widget.dart';
import '../models/quiz_operation_steps_model.dart';
import '../models/quiz_play_style.dart';
import '../utils/config.dart';
import '../utils/karaoke_subtitles_utils.dart';
import '../utils/utils.dart';

class PhraseDock extends StatefulWidget {
  /// 当前题目数据。
  final QuizModel? data;

  /// 外层题目生命周期回调。
  final QuizPlayListener? listener;

  /// 短语构句。
  const PhraseDock({super.key, this.data, this.listener});

  @override
  State<PhraseDock> createState() => _PhraseDockState();
}

class _PhraseDockState extends State<PhraseDock> {
  /// 成功结果飞入到底部结果区的动画时长。
  static const Duration _resultFlyAnimationDuration = Duration(milliseconds: 480);

  /// 题干错误抖动与错误态的最短展示时长。
  static const Duration _errorFeedbackDuration = Duration(milliseconds: 320);

  /// 日志模型。
  QuizLogModel logModel = QuizLogModel();

  /// 单步日志模型。
  QuizLogStepModel logStep = QuizLogStepModel();

  /// 错误次数。
  int errorCount = 0;

  /// 题型音频播放器。
  AudioPlayerEx audioPlayerEx =
      AudioPlayerEx(businessKey: QuizAudioErrorMonitor.instance.businessKey);

  /// 外层题目状态监听。
  StreamSubscription<QuizStateType>? stateController;

  /// 音频播放进度监听。
  StreamSubscription<Duration>? audioPositionSubscription;

  /// 当前是否是 demo 模式。
  bool isDemo = true;

  /// 页面级 Stack 的定位 key，用于计算飞入动画局部坐标。
  final GlobalKey _pageStackKey = GlobalKey();

  /// 顶部题干容器 key，作为飞入动画起点。
  final GlobalKey _contentWidgetKey = GlobalKey();

  /// 底部完成顺序槽位 key 映射，作为飞入动画终点。
  final Map<int, GlobalKey> _resultSlotKeyMap = {};

  /// 当前题型配置。
  QuizModelConfig? quizModelConfig;

  /// 当前题目渲染的主骨架题干。
  QuizModelStems? stem;

  /// 顶部题干 token 列表。
  List<_WordData> contentList = [];

  /// 所有合法结果句列表。
  List<_ResultData> resultList = [];

  /// 所有可拖动选项列表。
  List<_PhraseDockOption> optionList = [];

  /// 已经成功匹配过的结果 id 集合。
  Set<String> matchedResultIdSet = {};

  /// 按首次答对先后顺序记录的结果 id 列表。
  List<String> matchedResultOrderIdList = [];

  /// 当前正处于飞入隐藏阶段的结果 id 集合。
  final Set<String> _animatingResultIdSet = {};

  /// 当前媒资区与音频高亮对应的结果句。
  _ResultData? currentDisplayResult;

  /// 当前媒资区对应的结果下标。
  int currentMatchedIndex = -1;

  /// 当前题干是否显示成功态边框与背景。
  bool _isShowingContentSuccessStyle = false;

  /// 当前题干是否处于错误抖动中。
  bool _isShakingContent = false;

  /// 当前左侧媒资区是否处于轻微放大态。
  bool _isImageScaling = false;

  /// 成功提示音播放期间，禁用左侧视频区域点击。
  bool _isSuccessFeedbackPlaying = false;

  /// 当前执行中的飞入动画数据。
  _ResultFlyAnimationData? _currentFlyAnimationData;

  /// 当前飞入动画完成通知；用于串起“滚动结果 -> 飞入动画”的时序。
  Completer<void>? _resultFlyAnimationCompleter;

  /// 结果飞入动画结束定时器。
  Timer? _resultFlyTimer;

  /// 左侧媒资区轻微放大复位定时器。
  Timer? _imageScaleResetTimer;

  /// 当前自动播句后的清空版本号，用于丢弃过期任务。
  int _autoResetVersion = 0;

  /// 当前句子音频播放版本号，用于丢弃被中断的旧句音收尾。
  int _sentenceAudioPlayVersion = 0;

  /// 当前是否正在执行命中成功后的整段反馈链路。
  bool _isHandlingMatchedResult = false;

  /// 当前题型测试 id 前缀。
  String get testType =>
      widget.data?.type?.trim().isNotEmpty == true ? widget.data!.type!.trim() : 'unknown';

  /// 当前已经匹配成功的句子数量。
  int get matchedCount => matchedResultIdSet.length;

  /// 当前题型总共需要匹配的合法句数量。
  int get totalResultCount => resultList.length;

  /// 当前题型是否全部完成。
  bool get isAllMatched => totalResultCount > 0 && matchedCount == totalResultCount;

  /// 当前题型是否需要锁定后续拖拽。
  bool get isLockedAfterMatch => isAllMatched;

  /// 当前是否正在播放句子音频。
  bool get isSentenceAudioPlaying => resultList.any((item) => item.isPlaying);

  /// 当前是否需要临时锁定继续匹配的交互。
  bool get isMatchInteractionLocked => _isHandlingMatchedResult || isSentenceAudioPlaying;

  /// 读取选项原始文案；空字符串表示该选项本身就是“留空”答案。
  String _getOptionRawText(_PhraseDockOption? option) {
    return option?.option?.text ?? '';
  }

  /// 将服务端的空字符串选项转换为界面展示文案“空”。
  String _getOptionDisplayText(_PhraseDockOption? option) {
    String rawText = _getOptionRawText(option);
    if (rawText.isEmpty) return '空';
    return rawText;
  }

  /// 读取题干空位内实际展示的文案。
  String _getBlankFilledDisplayText(_WordData word) {
    String rawText = _getOptionRawText(word.filledOption);
    if (rawText.isEmpty && word.isExplicitEmptyOptionFilled) {
      return '空';
    }
    return rawText;
  }

  @override
  void initState() {
    super.initState();
    logModel.exerciseId = widget.data?.uid;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      isDemo = QuizPlayConfig.of(context).isDemo;
      stateListener();
      _listenPlayAudio();
      initData();
    });
  }

  @override
  void dispose() {
    try {
      _resultFlyTimer?.cancel();
      _imageScaleResetTimer?.cancel();
      audioPositionSubscription?.cancel();
      stateController?.cancel();
      audioPlayerEx.dispose();
    } catch (_) {}
    super.dispose();
  }

  /// 监听外层暂停事件，统一停止当前题型内部音频。
  void stateListener() {
    if (isDemo) return;
    if (!mounted) return;
    stateController = QuizPlayConfig.of(context).stateController?.stream.listen((state) async {
      if (state == QuizStateType.pauseAllState) {
        await _interruptSentenceAudioPlayback();
      }
    });
  }

  /// 监听句子音频播放进度，用于驱动当前展示句的逐词高亮。
  void _listenPlayAudio() {
    audioPositionSubscription?.cancel();
    if (isDemo) return;
    audioPositionSubscription = audioPlayerEx.onPositionChanged.listen((duration) {
      if (audioPlayerEx.isPlaying) {
        _updateSentenceHighlight(duration);
      }
    });
  }

  /// 根据 `stems + options + config` 初始化主骨架、合法句和可拖选项。
  void initData() {
    logModel.startTime = DateTime.now();
    if (mounted) {
      widget.listener?.onStep?.call(logModel);
    }
    if (widget.data == null) return;
    quizModelConfig = widget.data?.config;
    List<QuizModelStems?> stems = widget.data?.stems ?? [];
    if (stems.isEmpty) return;
    List<QuizModelOptions?> options = widget.data?.options ?? [];

    matchedResultIdSet.clear();
    matchedResultOrderIdList.clear();
    _animatingResultIdSet.clear();
    _resultSlotKeyMap.clear();
    _currentFlyAnimationData = null;
    _isShowingContentSuccessStyle = false;
    _isShakingContent = false;
    _isImageScaling = false;
    _autoResetVersion = 0;
    _sentenceAudioPlayVersion = 0;
    currentDisplayResult = null;
    currentMatchedIndex = -1;
    contentList.clear();
    resultList.clear();
    optionList.clear();
    _resultFlyTimer?.cancel();
    _completeResultFlyAnimationCompleter();

    stem = _getPrimaryStem(stems);
    if (stem == null) return;
    List<_WordData> stemWords = _buildContentWords(stem);
    if (stemWords.isEmpty) return;
    contentList = stemWords;

    for (int i = 0; i < stems.length; i++) {
      QuizModelStems? item = stems[i];
      if (item == null) continue;
      if (_normalizeStemPattern(item.text) != _normalizeStemPattern(stem?.text)) {
        continue;
      }
      _ResultData? resultData = _buildResultData(item, i);
      if (resultData == null) continue;
      resultList.add(resultData);
    }

    for (int i = 0; i < options.length; i++) {
      QuizModelOptions? option = options[i];
      if (option == null) continue;
      List<int> positions = option.positions?.whereType<int>().toList() ?? [];
      if (positions.isEmpty) continue;
      optionList.add(_PhraseDockOption(
        index: i,
        option: option,
        key: GlobalKey(),
        positions: positions,
      ));
    }

    optionList.shuffle();

    _refreshMatchedResultState();
    if (mounted) {
      setState(() {});
    }
    logStep.startTime = DateTime.now();
  }

  /// 从多条合法 stem 中选出当前题目要渲染的主骨架。
  QuizModelStems? _getPrimaryStem(List<QuizModelStems?> stems) {
    QuizModelStems? fallbackStem;
    Map<String, int> patternCountMap = {};
    Map<String, QuizModelStems?> patternStemMap = {};
    for (int i = 0; i < stems.length; i++) {
      QuizModelStems? currentStem = stems[i];
      if (currentStem == null) continue;
      fallbackStem ??= currentStem;
      String pattern = _normalizeStemPattern(currentStem.text);
      if (pattern.isEmpty) continue;
      patternStemMap[pattern] ??= currentStem;
      patternCountMap[pattern] = (patternCountMap[pattern] ?? 0) + 1;
    }
    String? bestPattern;
    int bestCount = 0;
    patternCountMap.forEach((pattern, count) {
      if (count > bestCount) {
        bestPattern = pattern;
        bestCount = count;
      }
    });
    if (bestPattern == null) return fallbackStem;
    return patternStemMap[bestPattern] ?? fallbackStem;
  }

  /// 把不同编号的占位符统一归一成同一骨架模式。
  String _normalizeStemPattern(String? text) {
    if (text == null || text.isEmpty) return '';
    return text.replaceAll(RegExp(r'\{\{\d+\}\}'), '{{}}');
  }

  /// 从 `{{N}}` 文本中解析后端 position。
  int? _getStemPosition(String text) {
    if (!text.startsWith("{{") || !text.endsWith("}}")) return null;
    return int.tryParse(text.substring(2, text.length - 2));
  }

  /// 为 ASS 解析提供 `position -> 文本` 的对齐映射。
  List<TextOptionModel> _buildTextOptionModels() {
    List<QuizModelOptions?> options = widget.data?.options ?? [];
    List<TextOptionModel> resp = [];
    for (int i = 0; i < options.length; i++) {
      QuizModelOptions? option = options[i];
      if (option == null) continue;
      List<int?> positionList = option.positions ?? [];
      for (int j = 0; j < positionList.length; j++) {
        int? position = positionList[j];
        if (position == null) continue;
        resp.add(TextOptionModel(position, option.text ?? ""));
      }
    }
    return resp;
  }

  /// 把 stem 的 `text + textAss` 统一解析成带时间轴的 token 列表。
  List<AssBlankSubtitle> _buildStemAssList(QuizModelStems? stemData) {
    if (stemData == null) return [];
    String contentText = stemData.text ?? '';
    if (contentText.isEmpty) return [];
    List<AssSubtitle> assSubtitles =
        KaraokeSubtitlesUtils.parseKaraokeSubtitles(stemData.textAss ?? "");
    List<TextOptionModel> textOptionModels = _buildTextOptionModels();
    return KaraokeSubtitlesUtils.convertAssToModel(contentText, assSubtitles,
        options: textOptionModels);
  }

  /// 把主骨架题干解析成顶部可编辑的 token 列表。
  List<_WordData> _buildContentWords(QuizModelStems? stemData) {
    List<AssBlankSubtitle> assList = _buildStemAssList(stemData);
    if (assList.isEmpty) return [];
    return List.generate(assList.length, (index) {
      int? position = _getStemPosition(assList[index].text);
      return _WordData(
        contentIndex: index,
        ass: assList[index],
        text: assList[index].text,
        isBlank: position != null,
        key: GlobalKey(),
        position: position,
      );
    });
  }

  /// 把一条合法 stem 转成运行时结果结构，并建立 `contentIndex -> optionIndex` 映射。
  _ResultData? _buildResultData(QuizModelStems stemData, int stemIndex) {
    List<AssBlankSubtitle> stemAssList = _buildStemAssList(stemData);
    if (stemAssList.isEmpty) return null;
    bool isVideo = quizModelConfig?.stemIsVideo == true || quizModelConfig?.stemIsVideoText == true;

    /// 只有真的拿到可播放地址时才初始化视频控制器，避免空视频资源把题目链路卡住。
    bool hasPlayableVideo = stemData.video?.hasPlayableSource == true;
    Map<int, int> answerOptionIndexMap = {};
    StringBuffer resultTextBuffer = StringBuffer();
    for (int i = 0; i < stemAssList.length; i++) {
      String appendText = stemAssList[i].text;
      int? position = _getStemPosition(stemAssList[i].text);
      if (position != null) {
        List<QuizModelOptions?> options = widget.data?.options ?? [];
        QuizModelOptions? matchedOption;
        int matchedIndex = -1;
        for (int j = 0; j < options.length; j++) {
          if (options[j]?.positions?.contains(position) != true) continue;
          matchedOption = options[j];
          matchedIndex = j;
          break;
        }
        if (matchedOption == null || matchedIndex < 0) return null;
        appendText = matchedOption.text ?? '';
        answerOptionIndexMap[i] = matchedIndex;
      }
      if (appendText.isEmpty) continue;
      resultTextBuffer
        ..write(stemAssList[i].leftSpace)
        ..write(appendText);
    }
    return _ResultData(
      id: '${stemIndex}_${stemData.text ?? ''}',
      stem: stemData,
      text: resultTextBuffer.toString().trim(),
      assList: stemAssList,
      answerOptionIndexMap: answerOptionIndexMap,
      videoController: isVideo && hasPlayableVideo ? TipsVideoWidgetController() : null,
    );
  }

  /// 构建当前顶部题干所有已填空位的答案映射。
  Map<int, int> _buildCurrentAnswerMap() {
    Map<int, int> resp = {};
    for (int i = 0; i < contentList.length; i++) {
      if (!contentList[i].isBlank) continue;
      int? optionIndex = contentList[i].filledOption?.index;
      if (optionIndex == null) continue;
      resp[contentList[i].contentIndex] = optionIndex;
    }
    return resp;
  }

  /// 根据填空快照，构建当时顶部题干的答案映射。
  Map<int, int> _buildAnswerMapFromSnapshot(Map<int, _BlankFillSnapshot> snapshot) {
    Map<int, int> resp = {};
    snapshot.forEach((contentIndex, blankSnapshot) {
      int? optionIndex = blankSnapshot.option?.index;
      if (optionIndex == null) return;
      resp[contentIndex] = optionIndex;
    });
    return resp;
  }

  /// 根据当前空位的 position，读取该空位对应的正确选项文本。
  String _getBlankTargetOptionText(_WordData blank) {
    int? position = blank.position;
    if (position == null) return '';
    List<QuizModelOptions?> options = widget.data?.options ?? [];
    for (int i = 0; i < options.length; i++) {
      if (options[i]?.positions?.contains(position) != true) continue;
      return options[i]?.text ?? '';
    }
    return '';
  }

  /// 根据候选合法句，读取当前空位应该填写的正确选项文本。
  String _getCandidateTargetOptionText(_WordData blank, List<_ResultData> candidateResults) {
    if (candidateResults.isEmpty) return _getBlankTargetOptionText(blank);
    int? optionIndex = candidateResults.first.answerOptionIndexMap[blank.contentIndex];
    if (optionIndex == null) return _getBlankTargetOptionText(blank);
    List<QuizModelOptions?> options = widget.data?.options ?? [];
    if (optionIndex < 0 || optionIndex >= options.length) {
      return _getBlankTargetOptionText(blank);
    }
    return options[optionIndex]?.text ?? '';
  }

  /// 判断指定全局选项下标对应的答案文案是否为空字符串。
  bool _isEmptyOptionIndex(int? optionIndex) {
    if (optionIndex == null) return false;
    List<QuizModelOptions?> options = widget.data?.options ?? [];
    if (optionIndex < 0 || optionIndex >= options.length) return false;
    return (options[optionIndex]?.text ?? '').isEmpty;
  }

  /// 判断目标合法句在某个空位上是否已被当前填写满足。
  bool _isBlankSatisfiedForResult(_ResultData result, int contentIndex, Map<int, int> currentMap) {
    int? currentValue = currentMap[contentIndex];
    int? resultValue = result.answerOptionIndexMap[contentIndex];
    if (currentValue == resultValue) return true;
    if (currentValue != null) return false;
    return _isEmptyOptionIndex(resultValue);
  }

  /// 判断当前答案映射是否与目标合法句完全一致。
  bool _isExactResultMatched(_ResultData result, Map<int, int> currentMap) {
    List<int> blankIndexes =
        contentList.where((item) => item.isBlank).map((item) => item.contentIndex).toList();
    for (int i = 0; i < blankIndexes.length; i++) {
      int contentIndex = blankIndexes[i];
      if (!_isBlankSatisfiedForResult(result, contentIndex, currentMap)) {
        return false;
      }
    }
    return true;
  }

  /// 判断当前答案映射是否仍然是目标合法句的兼容子集。
  bool _isResultSubsetCompatible(_ResultData result, Map<int, int> currentMap) {
    currentMap.forEach((contentIndex, optionIndex) {
      if (result.answerOptionIndexMap[contentIndex] != optionIndex) {
        throw _SubsetBreakSignal();
      }
    });
    return true;
  }

  /// 获取所有与当前部分填写兼容的合法句。
  List<_ResultData> _findCompatibleResults(Map<int, int> currentMap) {
    List<_ResultData> resp = [];
    for (int i = 0; i < resultList.length; i++) {
      try {
        if (_isResultSubsetCompatible(resultList[i], currentMap)) {
          resp.add(resultList[i]);
        }
      } on _SubsetBreakSignal {
        continue;
      }
    }
    return resp;
  }

  /// 查找当前是否已经精确命中某条合法句。
  _ResultData? _findCurrentMatchedResult(Map<int, int> currentMap) {
    for (int i = 0; i < resultList.length; i++) {
      if (_isExactResultMatched(resultList[i], currentMap)) {
        return resultList[i];
      }
    }
    return null;
  }

  /// 按当前 `matchedResultIdSet` 刷新结果项完成态。
  void _refreshMatchedResultState() {
    for (int i = 0; i < resultList.length; i++) {
      resultList[i].isMatched = matchedResultIdSet.contains(resultList[i].id);
    }
  }

  /// 清空顶部题干的触碰态与错误态。
  void _clearContentTouchedAndErrors() {
    for (int i = 0; i < contentList.length; i++) {
      contentList[i].isTouched = false;
      contentList[i].isError = false;
    }
  }

  /// 清空顶部题干的所有用户当前填空。
  void _resetCurrentSelections() {
    _clearContentTouchedAndErrors();
    for (int i = 0; i < contentList.length; i++) {
      if (!contentList[i].isBlank) continue;
      contentList[i].filledOption = null;
      contentList[i].isExplicitEmptyOptionFilled = false;
    }
    _refreshOptionSelectedState();
    if (mounted) {
      setState(() {});
    }
  }

  /// 根据目标合法句，把顶部题干填成该句对应的答案。
  void _fillContentByResult(
    _ResultData result, {
    bool showEmptyOptionText = false,
  }) {
    _clearContentTouchedAndErrors();
    for (int i = 0; i < contentList.length; i++) {
      if (!contentList[i].isBlank) continue;
      int? optionIndex = result.answerOptionIndexMap[contentList[i].contentIndex];
      if (optionIndex == null) {
        contentList[i].filledOption = null;
        contentList[i].isExplicitEmptyOptionFilled = false;
        continue;
      }
      contentList[i].filledOption = _getOptionByIndex(optionIndex);
      contentList[i].isExplicitEmptyOptionFilled =
          showEmptyOptionText && _isEmptyOptionIndex(optionIndex);
    }
    _refreshOptionSelectedState();
    if (mounted) {
      setState(() {});
    }
  }

  /// 根据全局 option 下标找到对应运行时选项。
  _PhraseDockOption? _getOptionByIndex(int optionIndex) {
    for (int i = 0; i < optionList.length; i++) {
      if (optionList[i].index == optionIndex) return optionList[i];
    }
    return null;
  }

  /// 刷新所有选项当前是否被顶部题干占用。
  void _refreshOptionSelectedState() {
    Set<int> selectedIndexes = {};
    for (int i = 0; i < contentList.length; i++) {
      int? optionIndex = contentList[i].filledOption?.index;
      if (optionIndex == null) continue;
      selectedIndexes.add(optionIndex);
    }
    for (int i = 0; i < optionList.length; i++) {
      optionList[i].isSelected = selectedIndexes.contains(optionList[i].index);
    }
  }

  /// 保存当前空位填充快照，便于错误时恢复。
  Map<int, _BlankFillSnapshot> _captureFilledOptionMap() {
    Map<int, _BlankFillSnapshot> resp = {};
    for (int i = 0; i < contentList.length; i++) {
      if (!contentList[i].isBlank) continue;
      resp[contentList[i].contentIndex] = _BlankFillSnapshot(
        option: contentList[i].filledOption,
        isExplicitEmptyOptionFilled: contentList[i].isExplicitEmptyOptionFilled,
      );
    }
    return resp;
  }

  /// 按快照恢复当前空位填充状态。
  void _restoreFilledOptionMap(Map<int, _BlankFillSnapshot> snapshot) {
    for (int i = 0; i < contentList.length; i++) {
      if (!contentList[i].isBlank) continue;
      _BlankFillSnapshot? blankSnapshot = snapshot[contentList[i].contentIndex];
      contentList[i].filledOption = blankSnapshot?.option;
      contentList[i].isExplicitEmptyOptionFilled =
          blankSnapshot?.isExplicitEmptyOptionFilled ?? false;
    }
    _refreshOptionSelectedState();
  }

  /// 把某个选项放入指定空位，同时从其他空位移除重复占用。
  void _assignOptionToBlank(_WordData blank, _PhraseDockOption option) {
    for (int i = 0; i < contentList.length; i++) {
      if (!contentList[i].isBlank) continue;
      if (contentList[i].contentIndex == blank.contentIndex) continue;
      if (contentList[i].filledOption?.index == option.index) {
        contentList[i].filledOption = null;
        contentList[i].isExplicitEmptyOptionFilled = false;
      }
    }
    blank.filledOption = option;
    blank.isExplicitEmptyOptionFilled = _getOptionRawText(option).isEmpty;
    _refreshOptionSelectedState();
  }

  /// 获取当前拖动选项命中的空位。
  _WordData? _getHoveredBlank(_PhraseDockOption option) {
    RenderBox? optionRenderBox = option.key?.currentContext?.findRenderObject() as RenderBox?;
    if (optionRenderBox == null) return null;
    Rect optionRect = optionRenderBox.localToGlobal(Offset.zero) & optionRenderBox.size;
    optionRect = optionRect.shift(option.dragOffset ?? Offset.zero);
    for (int i = 0; i < contentList.length; i++) {
      if (!contentList[i].isBlank) continue;
      RenderBox? blankRenderBox =
          contentList[i].key?.currentContext?.findRenderObject() as RenderBox?;
      if (blankRenderBox == null) continue;
      Rect blankRect = blankRenderBox.localToGlobal(Offset.zero) & blankRenderBox.size;
      if (optionRect.overlaps(blankRect)) {
        return contentList[i];
      }
    }
    return null;
  }

  /// 开始拖动选项。
  void _startDragOption(_PhraseDockOption option, DragStartDetails details) {
    if (isLockedAfterMatch) return;
    if (isMatchInteractionLocked) return;
    if (option.isAnimating) return;
    option.dragOffset = Offset.zero;
    _clearContentTouchedAndErrors();
    if (mounted) {
      setState(() {});
    }
  }

  /// 拖动选项时实时更新偏移与命中的空位高亮。
  void _dragOption(_PhraseDockOption option, DragUpdateDetails details) {
    if (isLockedAfterMatch) return;
    if (isMatchInteractionLocked) return;
    if (option.isAnimating) return;
    option.dragOffset = (option.dragOffset ?? Offset.zero) + details.delta;
    _clearContentTouchedAndErrors();
    _WordData? hoveredBlank = _getHoveredBlank(option);
    if (hoveredBlank != null) {
      hoveredBlank.isTouched = true;
    }
    if (mounted) {
      setState(() {});
    }
  }

  /// 结束拖动选项并尝试提交。
  Future<void> _endDragOption(_PhraseDockOption option, DragEndDetails details) async {
    if (isLockedAfterMatch) return;
    if (isMatchInteractionLocked) return;
    if (option.isAnimating) return;
    _WordData? hoveredBlank = _getHoveredBlank(option);
    if (hoveredBlank == null) {
      _clearContentTouchedAndErrors();
      option.dragOffset = null;
      if (mounted) {
        setState(() {});
      }
      return;
    }
    await _submitOptionToBlank(
      option: option,
      blank: hoveredBlank,
      trigger: QuizLogTrigger.drag,
    );
  }

  /// 将选项提交到指定空位，并根据是否命中合法句执行不同反馈。
  Future<void> _submitOptionToBlank({
    required _PhraseDockOption option,
    required _WordData blank,
    required String trigger,
  }) async {
    Map<int, _BlankFillSnapshot> snapshot = _captureFilledOptionMap();
    Map<int, int> previousMap = _buildAnswerMapFromSnapshot(snapshot);
    List<_ResultData> previousCompatibleResults = _findCompatibleResults(previousMap);
    _clearContentTouchedAndErrors();
    _assignOptionToBlank(blank, option);
    blank.isTouched = false;
    option.dragOffset = null;
    if (mounted) {
      setState(() {});
    }

    Map<int, int> currentMap = _buildCurrentAnswerMap();
    _ResultData? matchedResult = _findCurrentMatchedResult(currentMap);
    if (matchedResult != null) {
      await _handleMatchedResult(
        result: matchedResult,
        blank: blank,
        option: option,
        trigger: trigger,
      );
      return;
    }

    if (_findCompatibleResults(currentMap).isNotEmpty) {
      logStep.endTime = DateTime.now();
      logStep.trigger = trigger;
      logStep.details = QuizLogStepDetails(
        target: option.option?.text ?? '',
        match: option.option?.text ?? '',
      );
      logModel.steps.add(logStep.copyWith());
      if (mounted) {
        widget.listener?.onStep?.call(logModel);
      }
      logStep.startTime = DateTime.now();

      /// 保留上一条成功结果的左侧媒资，直到下一次真正匹配成功再替换。
      _clearSentenceHighlight();
      if (mounted) {
        setState(() {});
      }
      return;
    }

    _restoreFilledOptionMap(snapshot);
    await _handleDropError(
      blank: blank,
      option: option,
      trigger: trigger,
      targetText: _getCandidateTargetOptionText(blank, previousCompatibleResults),
    );
  }

  /// 处理成功命中合法句后的整套反馈链路，命中后自动播放整句音频。
  Future<void> _handleMatchedResult({
    required _ResultData result,
    required _WordData blank,
    required _PhraseDockOption option,
    required String trigger,
  }) async {
    _isHandlingMatchedResult = true;
    currentDisplayResult = result;
    currentMatchedIndex = resultList.indexWhere((item) => item.id == result.id);
    _fillContentByResult(
      result,
      showEmptyOptionText: true,
    );
    if (matchedResultIdSet.add(result.id)) {
      matchedResultOrderIdList.add(result.id);
    }
    _refreshMatchedResultState();
    _refreshOptionSelectedState();
    if (mounted) {
      setState(() {});
    }

    logStep.endTime = DateTime.now();
    logStep.trigger = trigger;
    logStep.details = QuizLogStepDetails(
      target: option.option?.text ?? '',
      match: option.option?.text ?? '',
    );
    logModel.steps.add(logStep.copyWith());
    if (mounted) {
      widget.listener?.onStep?.call(logModel);
    }
    logStep.startTime = DateTime.now();

    int? targetSlotIndex = _getMatchedResultOrderIndex(result.id);
    if (targetSlotIndex != null) {
      await WidgetsBinding.instance.endOfFrame;
      if (mounted) {
        await _scrollResultItemIntoView(targetSlotIndex);
      }
      _completeResultFlyAnimationCompleter();
      _resultFlyAnimationCompleter = Completer<void>();
      _prepareResultFlyAnimation(result, targetSlotIndex);
    }

    try {
      if (quizModelConfig?.stemIsText != true) {
        unawaited(result.videoController?.preload());
      }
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
      Future<void>? animationFuture = _resultFlyAnimationCompleter?.future;
      if (animationFuture != null) {
        await animationFuture;
      }
      int resetVersion = ++_autoResetVersion;
      await _playSentenceAudio(
        result,
        forcePlay: true,
        resetAfterPlay: !isAllMatched,
        resetVersion: resetVersion,
        showEmptyOptionText: true,
      );

      if (isAllMatched) {
        logModel.endTime = DateTime.now();
        widget.listener?.onLogMidwayReport?.call(logModel);
      }
    } finally {
      _isHandlingMatchedResult = false;
      if (mounted) {
        setState(() {});
      }
    }
  }

  /// 处理错误拖放反馈：题干抖动、目标空位报错、选项报错并播放错误音。
  Future<void> _handleDropError({
    required _WordData blank,
    required _PhraseDockOption option,
    required String trigger,
    required String targetText,
  }) async {
    blank.isError = true;
    option.isError = true;
    option.dragOffset = null;
    _isShakingContent = true;
    errorCount++;
    if (mounted) {
      widget.listener?.onErrorCount?.call(errorCount);
      setState(() {});
    }

    logStep.endTime = DateTime.now();
    logStep.trigger = trigger;
    logStep.details = QuizLogStepDetails(
      target: targetText,
      match: option.option?.text ?? '',
    );
    logModel.steps.add(logStep.copyWith());
    if (mounted) {
      widget.listener?.onStep?.call(logModel);
    }
    logStep.startTime = DateTime.now();

    await AssetAudioUtils.playErr(isPlay: !isDemo);
    await Future.delayed(_errorFeedbackDuration);
    blank.isError = false;
    blank.isTouched = false;
    option.isError = false;
    _isShakingContent = false;
    if (mounted) {
      setState(() {});
    }
  }

  /// 成功飞入结果时，让左侧媒资区做一次轻微放大回弹。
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

  /// 准备从题干飞入到底部结果区的动画。
  void _prepareResultFlyAnimation(_ResultData result, int targetSlotIndex) {
    _finishResultFlyAnimation(revealTarget: true);
    _isShowingContentSuccessStyle = true;
    _animatingResultIdSet.add(result.id);
    _triggerImageScaleAnimation();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _startResultFlyAnimation(result, targetSlotIndex);
    });
  }

  /// 启动结果飞入动画。
  void _startResultFlyAnimation(_ResultData result, int targetSlotIndex) {
    Rect? startRect = _getRectInPage(_contentWidgetKey);
    Rect? endRect = _getRectInPage(_getResultSlotKey(targetSlotIndex));
    if (startRect == null || endRect == null) {
      _animatingResultIdSet.remove(result.id);
      _isShowingContentSuccessStyle = false;
      _completeResultFlyAnimationCompleter();
      if (mounted) {
        setState(() {});
      }
      return;
    }
    _currentFlyAnimationData = _ResultFlyAnimationData(
      resultId: result.id,
      result: result,
      startRect: startRect,
      endRect: endRect,
      isAnimatingToTarget: false,
      isCurrentDisplay: currentDisplayResult?.id == result.id,
    );
    if (mounted) {
      setState(() {});
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_currentFlyAnimationData?.resultId != result.id) return;
      _currentFlyAnimationData = _currentFlyAnimationData?.copyWith(
        isAnimatingToTarget: true,
        isCurrentDisplay: currentDisplayResult?.id == result.id,
      );
      if (mounted) {
        setState(() {});
      }
      _resultFlyTimer?.cancel();
      _resultFlyTimer = Timer(_resultFlyAnimationDuration, () {
        _finishResultFlyAnimation(revealTarget: true);
      });
    });
  }

  /// 结束当前飞入动画，并控制底部真实结果是否显示。
  void _finishResultFlyAnimation({required bool revealTarget}) {
    String? currentResultId = _currentFlyAnimationData?.resultId;
    _resultFlyTimer?.cancel();
    _resultFlyTimer = null;
    _currentFlyAnimationData = null;
    _isShowingContentSuccessStyle = false;
    if (revealTarget && currentResultId != null) {
      _animatingResultIdSet.remove(currentResultId);
    }
    _completeResultFlyAnimationCompleter();
    if (mounted) {
      setState(() {});
    }
  }

  /// 安全结束当前飞入动画等待器；重复调用时直接忽略。
  void _completeResultFlyAnimationCompleter() {
    if (_resultFlyAnimationCompleter?.isCompleted == false) {
      _resultFlyAnimationCompleter?.complete();
    }
    _resultFlyAnimationCompleter = null;
  }

  /// 读取某条结果在首次答对顺序里的槽位下标。
  int? _getMatchedResultOrderIndex(String resultId) {
    int orderIndex = matchedResultOrderIdList.indexOf(resultId);
    if (orderIndex < 0) return null;
    return orderIndex;
  }

  /// 按首次答对顺序读取某个槽位上已完成的结果句。
  _ResultData? _getMatchedResultByOrderIndex(int orderIndex) {
    if (orderIndex < 0 || orderIndex >= matchedResultOrderIdList.length) return null;
    String resultId = matchedResultOrderIdList[orderIndex];
    for (int i = 0; i < resultList.length; i++) {
      if (resultList[i].id == resultId) {
        return resultList[i];
      }
    }
    return null;
  }

  /// 获取指定完成顺序槽位的稳定 key。
  GlobalKey _getResultSlotKey(int slotIndex) {
    return _resultSlotKeyMap[slotIndex] ??= GlobalKey();
  }

  /// 把底部目标结果滚动到可视区中央；成功反馈前先完成这个动作。
  Future<void> _scrollResultItemIntoView(int slotIndex) async {
    BuildContext? slotContext = _getResultSlotKey(slotIndex).currentContext;
    if (slotContext == null) return;
    try {
      await Scrollable.ensureVisible(
        slotContext,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        alignment: 0.5,
        alignmentPolicy: ScrollPositionAlignmentPolicy.explicit,
      );
    } catch (_) {}
  }

  /// 把子组件全局坐标换算到页面级 Stack 局部坐标。
  Rect? _getRectInPage(GlobalKey targetKey) {
    BuildContext? targetContext = targetKey.currentContext;
    BuildContext? pageContext = _pageStackKey.currentContext;
    if (targetContext == null || pageContext == null) return null;
    RenderBox? targetRenderBox = targetContext.findRenderObject() as RenderBox?;
    RenderBox? pageRenderBox = pageContext.findRenderObject() as RenderBox?;
    if (targetRenderBox == null || pageRenderBox == null) return null;
    Offset globalOffset = targetRenderBox.localToGlobal(Offset.zero);
    Offset localOffset = pageRenderBox.globalToLocal(globalOffset);
    return localOffset & targetRenderBox.size;
  }

  /// 根据播放进度更新当前展示句的 token 高亮。
  void _updateSentenceHighlight(Duration duration) {
    _ResultData? result = currentDisplayResult;
    if (result == null) return;
    int mill = duration.inMilliseconds;
    for (int i = 0; i < result.assList.length; i++) {
      if (mill >= result.assList[i].startTime && mill <= result.assList[i].endTime) {
        result.assList[i].isRead = true;
      } else {
        result.assList[i].isRead = false;
      }
    }
    if (mounted) {
      setState(() {});
    }
  }

  /// 清空所有句子的音频高亮状态。
  void _clearSentenceHighlight() {
    for (int i = 0; i < resultList.length; i++) {
      resultList[i].isPlaying = false;
      for (int j = 0; j < resultList[i].assList.length; j++) {
        resultList[i].assList[j].isRead = false;
      }
    }
  }

  /// 停止当前题目内所有结果句视频，避免旧视频残留播放态。
  Future<void> _stopAllResultVideos() async {
    List<Future<void>> stopVideoTasks = [];
    for (int i = 0; i < resultList.length; i++) {
      resultList[i].isVideoPlaying = false;
      Future<void>? task = resultList[i].videoController?.stopAndReset();
      if (task != null) {
        stopVideoTasks.add(task);
      }
    }
    if (stopVideoTasks.isNotEmpty) {
      await Future.wait(stopVideoTasks);
    }
    if (mounted) {
      setState(() {});
    }
  }

  /// 判断当前结果句是否具备可播放视频，避免空视频资源继续进入视频渲染和播放链路。
  bool _hasPlayableResultVideo(_ResultData result) {
    return result.videoController != null && result.stem?.video?.hasPlayableSource == true;
  }

  /// 判断当前结果句是否具备可展示图片，供空视频场景回退到静态图。
  bool _hasDisplayImage(_ResultData result) {
    return (result.stem?.imageFileUrl?.trim().isNotEmpty ?? false) ||
        (result.stem?.imageUrl?.trim().isNotEmpty ?? false);
  }

  /// 提前中断当前句音与结果视频播放；若题目尚未完成，则同步清空顶部当前填空。
  Future<void> _interruptSentenceAudioPlayback() async {
    _autoResetVersion++;
    _sentenceAudioPlayVersion++;
    await audioPlayerEx.stop();
    await _stopAllResultVideos();
    _clearSentenceHighlight();
    if (!isAllMatched) {
      _resetCurrentSelections();
      _isHandlingMatchedResult = false;
      return;
    }

    /// 句音被外部暂停打断后，需要立即释放命中反馈链路的临时锁。
    _isHandlingMatchedResult = false;
    if (mounted) {
      setState(() {});
    }
  }

  /// 在视频即将播放时中断句子音频；若题目尚未完成，则同步清空顶部当前填空。
  Future<void> _stopSentenceAudioBeforeVideoPlay() async {
    bool hadSentenceAudioPlaying = isSentenceAudioPlaying;
    _sentenceAudioPlayVersion++;
    await audioPlayerEx.stop();
    _clearSentenceHighlight();
    if (hadSentenceAudioPlaying && !isAllMatched) {
      _resetCurrentSelections();
      return;
    }
    if (mounted) {
      setState(() {});
    }
  }

  /// 播放指定结果句的整句音频，并在结束后按需要自动清空当前填空。
  Future<void> _playSentenceAudio(
    _ResultData result, {
    bool forcePlay = false,
    bool resetAfterPlay = false,
    int? resetVersion,
    bool showEmptyOptionText = false,
  }) async {
    if (!mounted) return;
    currentDisplayResult = result;
    currentMatchedIndex = resultList.indexWhere((item) => item.id == result.id);
    _fillContentByResult(
      result,
      showEmptyOptionText: showEmptyOptionText,
    );
    if (isDemo) return;
    if (quizModelConfig?.isStemAudioPermitted == false) {
      _finishSentenceAudioWithoutPlayback(
        resetAfterPlay: resetAfterPlay,
        resetVersion: resetVersion,
      );
      return;
    }
    if (!forcePlay && !result.isMatched) {
      _finishSentenceAudioWithoutPlayback(
        resetAfterPlay: resetAfterPlay,
        resetVersion: resetVersion,
      );
      return;
    }
    String audioPath = result.stem?.audioFileUrl ?? result.stem?.audioUrl ?? '';
    if (audioPath.isEmpty) {
      _finishSentenceAudioWithoutPlayback(
        resetAfterPlay: resetAfterPlay,
        resetVersion: resetVersion,
      );
      return;
    }
    final playSpeed = QuizPlayConfig.of(context).playSpeed;
    int currentAudioPlayVersion = ++_sentenceAudioPlayVersion;
    _clearSentenceHighlight();
    await _stopAllResultVideos();
    await audioPlayerEx.stop();
    result.isPlaying = true;
    if (mounted) {
      setState(() {});
    }
    try {
      await audioPlayerEx.playFileOrNetSync(
        filePath: result.stem?.audioFileUrl,
        url: result.stem?.audioUrl,
        playbackRate: playSpeed,
      );
    } catch (_) {
    } finally {
      bool shouldResetSelection = resetAfterPlay &&
          !isAllMatched &&
          resetVersion != null &&
          resetVersion == _autoResetVersion &&
          currentAudioPlayVersion == _sentenceAudioPlayVersion;
      result.isPlaying = false;
      _clearSentenceHighlight();
      if (resetAfterPlay && shouldResetSelection) {
        _resetCurrentSelections();
      }
      if (mounted) {
        setState(() {});
      }
    }
  }

  /// 当前无法实际播音时，仍按“播放已结束”收口需要的清空与刷新逻辑。
  void _finishSentenceAudioWithoutPlayback({
    required bool resetAfterPlay,
    int? resetVersion,
  }) {
    bool shouldResetSelection = resetAfterPlay &&
        !isAllMatched &&
        resetVersion != null &&
        resetVersion == _autoResetVersion;
    _clearSentenceHighlight();
    if (shouldResetSelection) {
      _resetCurrentSelections();
    }
    if (mounted) {
      setState(() {});
    }
  }

  /// 点击底部结果项后，把顶部题干切换为该结果句对应的填空并自动播放音频。
  void _handleResultItemTap(_ResultData result) {
    if (!result.isMatched) return;
    if (result.isPlaying || result.isVideoPlaying) return;
    int resetVersion = ++_autoResetVersion;
    unawaited(_playSentenceAudio(
      result,
      forcePlay: true,
      resetAfterPlay: !isAllMatched,
      resetVersion: resetVersion,
      showEmptyOptionText: true,
    ));
  }

  /// 获取当前展示句在指定 token 下标上的播放高亮状态。
  bool _isCurrentDisplayTokenRead(int contentIndex) {
    _ResultData? result = currentDisplayResult;
    if (result == null) return false;
    if (contentIndex < 0 || contentIndex >= result.assList.length) return false;
    return result.assList[contentIndex].isRead;
  }

  /// 获取当前展示句在指定空位上的正确答案全局 option 下标。
  int? _getCurrentDisplayBlankOptionIndex(int contentIndex) {
    return currentDisplayResult?.answerOptionIndexMap[contentIndex];
  }

  @override
  Widget build(BuildContext context) {
    if (contentList.isEmpty || resultList.isEmpty) {
      return const SizedBox.shrink();
    }
    return SizedBox(
      width: double.infinity,
      height: double.infinity,
      child: Stack(
        key: _pageStackKey,
        children: [
          Positioned.fill(
            child: Column(
              children: [
                Expanded(
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 120.wMin),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (quizModelConfig?.stemIsText != true) _buildImageWidget(),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _buildContentWidget(),
                              _buildOptionListWidget(),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                _buildResultWidget(),
              ],
            ),
          ),
          _buildFlyingResultWidget(),
        ],
      ),
    );
  }

  /// 左侧媒资展示区；未成功时显示空态，成功后显示当前结果媒资。
  Widget _buildImageWidget() {
    if (quizModelConfig?.stemIsText == true) return const SizedBox.shrink();
    _ResultData? result = currentDisplayResult;
    if (result == null || currentMatchedIndex < 0 || currentMatchedIndex >= resultList.length) {
      return AnimatedScale(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        scale: _isImageScaling ? 1.04 : 1,
        child: _buildEmptyImageWidget(),
      );
    }
    Widget mediaWidget;

    /// 视频题型下，如果当前结果没有可播视频，则自动回退到图片或空态，避免空地址初始化视频组件。
    bool isVideoDisplay =
        quizModelConfig?.stemIsVideo == true || quizModelConfig?.stemIsVideoText == true;
    bool hasPlayableVideo = _hasPlayableResultVideo(result);
    bool hasDisplayImage = _hasDisplayImage(result);
    if (isVideoDisplay && hasPlayableVideo) {
      mediaWidget = AbsorbPointer(
        absorbing: _isSuccessFeedbackPlaying,
        child: TipsVideoWidget(
          key: ValueKey(result.stem?.video?.videoFileUrl ?? result.stem?.video?.videoUrl ?? ''),
          posterPath: result.stem?.imageUrl ?? '',
          videoPath: result.stem?.video?.videoFileUrl ?? result.stem?.video?.videoUrl ?? "",
          autoPlayMuted: result.stem?.video?.isMute ?? false,
          glossList: result.stem?.gloss,
          isDemo: isDemo,
          width: 468.wMin,
          height: 468.wMin,
          borderRadius: 20.wMin,
          startSeconds: result.stem?.video?.startSeconds,
          endSeconds: result.stem?.video?.endSeconds,
          lines: result.stem?.video?.lines,
          ass: result.stem?.video?.chineseTranslateAss,
          // enableInternalTapToPlay: !isMatchInteractionLocked,
          controller: result.videoController,
          onWillPlay: () async {
            await _stopSentenceAudioBeforeVideoPlay();
          },
        ),
      );
    } else if (hasDisplayImage) {
      mediaWidget = TipsImageWidget(
        key: ValueKey(result.stem?.imageFileUrl ?? result.stem?.imageUrl ?? ''),
        path: result.stem?.imageUrl ?? '',
        filePath: result.stem?.imageFileUrl,
        glossList: result.stem?.gloss,
        width: 468.wMin,
        height: 468.wMin,
        borderRadius: 20.wMin,
        showTrumpet: false,
        playing: false,
        testId: '${testType}_sentence_card',
        testLabel: result.text ?? '',
      );
    } else {
      mediaWidget = _buildEmptyImageWidget();
    }
    return AnimatedScale(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      scale: _isImageScaling ? 1.04 : 1,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: mediaWidget,
      ),
    );
  }

  /// 左侧空态媒资区。
  Widget _buildEmptyImageWidget() {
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
        "待匹配合法句",
        style: TextStyle(
          fontSize: 28.wMin,
          fontWeight: FontWeight.w500,
          color: quizPlayStyle.cTextTertiary,
        ),
      ),
    );
  }

  /// 顶部题干展示区；正确时显示成功态，错误时整体抖动。
  Widget _buildContentWidget() {
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
    return ErrShakeWidget(
      shake: _isShakingContent,
      shakeOffset: 5,
      scaleOneTime: false,
      shakeCount: 3,
      showAnimation: true,
      shakeDuration: _errorFeedbackDuration,
      scale: false,
      child: AnimatedContainer(
        key: _contentWidgetKey,
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.all(16.wMin),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16.wMin),
          color: _isShowingContentSuccessStyle
              ? quizPlayStyle.cSurfaceSuccess.withValues(alpha: 0.12)
              : Colors.transparent,
          border: Border.all(
            color:
                _isShowingContentSuccessStyle ? quizPlayStyle.cSurfaceSuccess : Colors.transparent,
            width: 1.5.wMin,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Flexible(
              child: Text.rich(
                TextSpan(
                  style: TextStyle(
                    fontSize: 36.wMin,
                    fontWeight: FontWeight.w600,
                    color: quizPlayStyle.cTextPrimary,
                  ),
                  children: [
                    ...List.generate(contentList.length, (index) {
                      if (contentList[index].isBlank) {
                        return _buildContentBlankWidget(contentList[index]);
                      }
                      return _buildContentTextWidget(contentList[index]);
                    }),
                    _buildSentencePlayButtonSpan(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 题干句尾的句音播放按钮；通过 `WidgetSpan` 内联到文本末尾。
  InlineSpan _buildSentencePlayButtonSpan() {
    return WidgetSpan(
      alignment: PlaceholderAlignment.middle,
      child: _buildSentencePlayButton(),
    );
  }

  /// 题干句尾的句音播放按钮；只有已有成功句时才允许点击。
  Widget _buildSentencePlayButton() {
    if (quizModelConfig?.isStemAudioPermitted == false) return Container(width: 0);

    _ResultData? result = currentDisplayResult;
    bool canPlay = result?.isMatched == true;
    return Container(
      margin: EdgeInsets.only(left: 16.wMin),
      child: Opacity(
        opacity: canPlay ? 1 : 0.6,
        child: IgnorePointer(
          ignoring: !canPlay,
          child: PlayIconButton(
            playing: result?.isPlaying ?? false,
            testId: '${testType}_play_audio_button',
            testLabel: result?.text ?? '',
            onTap: () {
              if (result == null) return;
              int resetVersion = ++_autoResetVersion;
              unawaited(_playSentenceAudio(
                result,
                forcePlay: true,
                resetAfterPlay: !isAllMatched,
                resetVersion: resetVersion,
                showEmptyOptionText: true,
              ));
            },
          ),
        ),
      ),
    );
  }

  /// 渲染固定词 token，并按当前句音播放进度高亮。
  InlineSpan _buildContentTextWidget(_WordData word) {
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
    bool isRead = _isCurrentDisplayTokenRead(word.contentIndex);

    return TextSpan(
      children: [
        TextSpan(text: word.ass?.leftSpace ?? ''),
        TextSpan(
          text: word.text ?? '',
          style: TextStyle(
            backgroundColor:
                isRead ? quizPlayStyle.cTextBrand.withValues(alpha: 0.6) : Colors.transparent,
          ),
        ),
        TextSpan(text: word.ass?.rightSpace ?? ''),
      ],
    );
  }

  /// 渲染顶部题干里的空位。
  InlineSpan _buildContentBlankWidget(_WordData word) {
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
    String blankText = _getBlankFilledDisplayText(word);

    /// 题干未显式携带左右空格时，为填空槽位补一个基础空格，避免与相邻单词直接粘连。
    String? originalLeftSpace = word.ass?.leftSpace;
    String? originalRightSpace = word.ass?.rightSpace;
    String leftSpace = originalLeftSpace?.isNotEmpty == true ? originalLeftSpace! : ' ';
    String rightSpace = originalRightSpace?.isNotEmpty == true ? originalRightSpace! : ' ';
    bool isCorrect = word.filledOption != null &&
        _getCurrentDisplayBlankOptionIndex(word.contentIndex) == word.filledOption?.index;
    bool isRead = _isCurrentDisplayTokenRead(word.contentIndex) && isCorrect;
    Color bgColor = Colors.transparent;
    Color borderColor = quizPlayStyle.cBorderDefault;
    if (word.isError) {
      borderColor = quizPlayStyle.cSurfaceError;
      bgColor = quizPlayStyle.cSurfaceError.withValues(alpha: 0.12);
    } else if (word.filledOption != null && isCorrect) {
      borderColor = quizPlayStyle.cSurfaceSuccess;
      bgColor = quizPlayStyle.cSurfaceSuccess.withValues(alpha: 0.12);
    } else if (word.isTouched) {
      borderColor = quizPlayStyle.cSurfaceBrand;
      bgColor = quizPlayStyle.cSurfaceBrand.withValues(alpha: 0.12);
    }
    return TextSpan(
      children: [
        TextSpan(text: leftSpace),
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: TestBoxWidget(
            id: '${testType}_blank_slot_${word.position}',
            label: _getOptionDisplayText(word.filledOption),
            child: AnimatedScale(
              duration: const Duration(milliseconds: 120),
              curve: Curves.easeOut,
              scale: word.isTouched ? 1.04 : 1,
              child: DottedBorder(
                borderType: BorderType.RRect,
                dashPattern: [4.wMin, word.filledOption != null ? 0 : 2.wMin],
                color: borderColor,
                strokeWidth: 1.5.wMin,
                padding: EdgeInsets.zero,
                radius: Radius.circular(10.wMin),
                child: IntrinsicWidth(
                  child: Container(
                    key: word.key,
                    height: 58.wMin,
                    padding: EdgeInsets.symmetric(horizontal: 10.wMin),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10.wMin),
                      color: bgColor,
                    ),
                    constraints: BoxConstraints(minWidth: 150.wMin),
                    child: word.filledOption == null
                        ? const SizedBox.shrink()
                        : blankText.isEmpty
                            ? const SizedBox.shrink()
                            : Text(
                                blankText,
                                maxLines: 1,
                                style: TextStyle(
                                  fontSize: 32.wMin,
                                  fontWeight: FontWeight.w600,
                                  color: quizPlayStyle.cTextPrimary,
                                  backgroundColor: isRead
                                      ? quizPlayStyle.cTextBrand.withValues(alpha: 0.8)
                                      : Colors.transparent,
                                ),
                              ),
                  ),
                ),
              ),
            ),
          ),
        ),
        TextSpan(text: rightSpace),
      ],
    );
  }

  /// 选项托盘。
  Widget _buildOptionListWidget() {
    return Container(
      margin: EdgeInsets.only(top: 40.wMin),
      child: Wrap(
        spacing: 10.wMin,
        runSpacing: 10.wMin,
        children: List.generate(optionList.length, (index) {
          return _buildOptionItemWidget(optionList[index], index);
        }),
      ),
    );
  }

  /// 单个拖拽选项。
  Widget _buildOptionItemWidget(_PhraseDockOption option, int index) {
    bool isDisabled = isLockedAfterMatch || isMatchInteractionLocked;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 180),
      opacity: isAllMatched ? 0.6 : 1,
      child: Stack(
        children: [
          Opacity(
            opacity: option.dragOffset != null ? 0.6 : 0,
            child: _buildOptionItemBodyWidget(option),
          ),
          TestBoxWidget(
            id: '${testType}_sentence_card_drag_$index',
            label: _getOptionDisplayText(option),
            child: ErrShakeWidget(
              shakeOffset: 5,
              scaleOneTime: false,
              shakeCount: 3,
              showAnimation: true,
              shakeDuration: _errorFeedbackDuration,
              shake: option.isError,
              scale: false,
              child: IgnorePointer(
                ignoring: isDisabled,
                child: GestureDetector(
                  onPanStart: (details) {
                    _startDragOption(option, details);
                  },
                  onPanUpdate: (details) {
                    _dragOption(option, details);
                  },
                  onPanEnd: (details) async {
                    await _endDragOption(option, details);
                  },
                  onPanCancel: () {
                    _clearContentTouchedAndErrors();
                    option.dragOffset = null;
                    if (mounted) {
                      setState(() {});
                    }
                  },
                  key: option.key,
                  child: AnimatedContainer(
                    duration:
                        option.isAnimating ? const Duration(milliseconds: 180) : Duration.zero,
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
          ),
        ],
      ),
    );
  }

  /// 单个选项的主体样式。
  Widget _buildOptionItemBodyWidget(_PhraseDockOption option) {
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
    Color bgColor = quizPlayStyle.cSurfaceTertiary;
    Color borderColor = Colors.transparent;
    Color textColor = quizPlayStyle.cTextPrimary;
    if (option.isError) {
      bgColor = quizPlayStyle.cSurfaceError.withValues(alpha: 0.2);
      borderColor = quizPlayStyle.cSurfaceError.withValues(alpha: 0.55);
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
            _getOptionDisplayText(option),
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

  /// 底部结果区。
  Widget _buildResultWidget() {
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
    return AnimatedSize(
      duration: const Duration(milliseconds: 300),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.only(
          left: 90.wMin,
          right: 90.wMin,
          top: 10.wMin,
          bottom: 32.wMin + MediaQuery.of(context).padding.bottom,
        ),
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: quizPlayStyle.cBorderDefault,
              width: 1.wMin,
            ),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "已拼出 $matchedCount/${resultList.length}",
                    style: TextStyle(
                      fontSize: 24.wMin,
                      fontWeight: FontWeight.w500,
                      color: quizPlayStyle.cTextPrimary,
                    ),
                  ),
                  SizedBox(height: 6.wMin),
                  IgnorePointer(
                    ignoring: _isHandlingMatchedResult,
                    child: ScrollConfiguration(
                      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
                      child: SingleChildScrollView(
                        padding: EdgeInsets.symmetric(vertical: 2.wMin),
                        scrollDirection: Axis.horizontal,
                        physics: _isHandlingMatchedResult
                            ? const NeverScrollableScrollPhysics()
                            : const BouncingScrollPhysics(),
                        child: Row(
                          children: List.generate(resultList.length, (index) {
                            return Padding(
                              padding: EdgeInsets.only(
                                  right: index == resultList.length - 1 ? 0 : 16.wMin),
                              child: _buildResultSlotWidget(index),
                            );
                          }),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 10.wMin),
            QuizNextButtonWidget(
              testId: '${testType}_next_button',
              testLabel: '下一题',
              isDisabled: !isAllMatched,
              onTap: () {
                if (!isAllMatched) return;
                logModel.endTime = DateTime.now();
                logModel.isReport = false;
                widget.listener?.onFinish?.call(logModel);
              },
            ),
          ],
        ),
      ),
    );
  }

  /// 底部单条完成顺序槽位；优先展示第 N 次答对的结果句。
  Widget _buildResultSlotWidget(int index) {
    _ResultData? result = _getMatchedResultByOrderIndex(index);
    if (result == null) {
      return KeyedSubtree(
        key: _getResultSlotKey(index),
        child: _buildPendingResultCard(index: index),
      );
    }

    /// 当前结果是否正处于“飞入完成前隐藏真实内容”的过渡阶段。
    bool isAnimating = _animatingResultIdSet.contains(result.id);

    /// 这条结果是否正对应当前上方展示的媒资。
    bool isCurrentDisplay = currentDisplayResult?.id == result.id;
    return KeyedSubtree(
      key: _getResultSlotKey(index),
      child: Visibility(
        visible: !isAnimating,
        maintainState: true,
        maintainAnimation: true,
        maintainSize: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            _handleResultItemTap(result);
          },
          child: _buildMatchedResultCard(
            result: result,
            isCurrentDisplay: isCurrentDisplay,
          ),
        ),
      ),
    );
  }

  /// 已命中结果卡片；飞入层与底部真实目标共用这套 UI。
  Widget _buildMatchedResultCard({
    required _ResultData result,
    required bool isCurrentDisplay,
    Key? key,
  }) {
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
    double borderAlpha = isCurrentDisplay ? 0.6 : 0.2;
    return KeyedSubtree(
      key: key,
      child: DottedBorder(
        borderType: BorderType.RRect,
        radius: Radius.circular(12.wMin),
        dashPattern: const [5, 0],
        color: quizPlayStyle.cSurfaceSuccess.withValues(alpha: borderAlpha),
        strokeWidth: 0.8.wMin,
        padding: EdgeInsets.zero,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 14.wMin, vertical: 10.wMin),
          decoration: BoxDecoration(
            color: quizPlayStyle.cSurfaceSuccess.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14.wMin),
          ),
          child: AutoSizeText(
            result.text ?? '',
            minFontSize: 10,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 28.wMin,
              fontWeight: FontWeight.w500,
              color: quizPlayStyle.cTextPrimary,
            ),
          ),
        ),
      ),
    );
  }

  /// 未命中结果卡片，占位但不暴露答案文本，同时预留禁用的播放按钮。
  Widget _buildPendingResultCard({
    required int index,
    Key? key,
  }) {
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
    return KeyedSubtree(
      key: key,
      child: DottedBorder(
        borderType: BorderType.RRect,
        radius: Radius.circular(12.wMin),
        dashPattern: [5.wMin, 3.wMin],
        color: quizPlayStyle.cBorderSubtle,
        strokeWidth: 0.8.wMin,
        padding: EdgeInsets.zero,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 14.wMin, vertical: 10.wMin),
          decoration: BoxDecoration(
            color: quizPlayStyle.cSurfaceLayerBase,
            borderRadius: BorderRadius.circular(14.wMin),
          ),
          child: Row(
            spacing: 8.wMin,
            mainAxisSize: MainAxisSize.min,
            children: [
              DottedBorder(
                borderType: BorderType.Circle,
                radius: Radius.circular(16.wMin),
                dashPattern: [5.wMin, 3.wMin],
                color: quizPlayStyle.cBorderSubtle,
                strokeWidth: 0.8.wMin,
                padding: EdgeInsets.zero,
                child: SizedBox(
                  width: 40.wMin,
                  height: 40.wMin,
                  child: Center(
                    child: AutoSizeText(
                      "${index + 1}",
                      minFontSize: 4,
                      style: TextStyle(
                        fontSize: 24.wMin,
                        fontWeight: FontWeight.w500,
                        color: quizPlayStyle.cTextDisabled,
                      ),
                    ),
                  ),
                ),
              ),
              Container(
                width: 200.wMin,
                height: 18.wMin,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(99),
                  color: quizPlayStyle.cSurfaceLayerElevated,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 页面级飞入层。
  Widget _buildFlyingResultWidget() {
    if (_currentFlyAnimationData == null) return const SizedBox.shrink();
    Rect currentRect = _currentFlyAnimationData!.isAnimatingToTarget
        ? _currentFlyAnimationData!.endRect
        : _currentFlyAnimationData!.startRect;
    return AnimatedPositioned.fromRect(
      rect: currentRect,
      duration: _resultFlyAnimationDuration,
      curve: Curves.easeInOutCubic,
      child: IgnorePointer(
        child: SizedBox.expand(
          child: Center(
            child: AnimatedOpacity(
              duration: _resultFlyAnimationDuration,
              curve: Curves.easeInOutCubic,
              opacity: _currentFlyAnimationData!.isAnimatingToTarget ? 1 : 0,
              child: Material(
                color: Colors.transparent,
                child: _buildMatchedResultCard(
                  result: _currentFlyAnimationData!.result,
                  isCurrentDisplay: _currentFlyAnimationData!.isCurrentDisplay,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 当前合法结果句的运行时模型。
class _ResultData {
  /// 稳定的本地唯一 id。
  final String id;

  /// 对应的原始合法 stem。
  final QuizModelStems? stem;

  /// 把占位符替换成答案后的完整句子文本。
  final String? text;

  /// 该合法句对应的 ASS token 列表。
  final List<AssBlankSubtitle> assList;

  /// `contentIndex -> optionIndex` 的正确答案映射。
  final Map<int, int> answerOptionIndexMap;

  /// 当前这条结果是否已经成功匹配过。
  bool isMatched = false;

  /// 当前整句音频是否正在播放。
  bool isPlaying = false;

  /// 当前结果视频是否正在播放。
  bool isVideoPlaying = false;

  /// 结果句对应的视频控制器。
  final TipsVideoWidgetController? videoController;

  _ResultData({
    required this.id,
    this.stem,
    this.text,
    this.assList = const [],
    this.answerOptionIndexMap = const {},
    this.videoController,
  });
}

/// 顶部题干 token 的运行时模型。
class _WordData {
  /// 顶部 token 在当前骨架中的顺序下标。
  final int contentIndex;

  /// 当前 token 的 ASS 数据。
  final AssBlankSubtitle? ass;

  /// 当前 token 的原始文本。
  final String? text;

  /// 当前 token 是否是空位。
  final bool isBlank;

  /// 当前 token 的组件 key。
  final GlobalKey? key;

  /// 当前空位对应的后端 position。
  final int? position;

  /// 当前空位已填入的选项。
  _PhraseDockOption? filledOption;

  /// 当前空位是否由用户显式拖入了空字符串选项。
  bool isExplicitEmptyOptionFilled = false;

  /// 当前 token 是否处于触碰态。
  bool isTouched = false;

  /// 当前 token 是否处于错误态。
  bool isError = false;

  _WordData({
    required this.contentIndex,
    this.ass,
    this.text,
    this.isBlank = false,
    this.key,
    this.position,
  });
}

/// 空位填充状态快照；用于错误恢复时保留“空”选项的显式展示态。
class _BlankFillSnapshot {
  /// 当前空位已填入的选项。
  final _PhraseDockOption? option;

  /// 当前空位是否显式填入了空字符串选项。
  final bool isExplicitEmptyOptionFilled;

  _BlankFillSnapshot({
    this.option,
    this.isExplicitEmptyOptionFilled = false,
  });
}

/// 题型选项的运行时模型。
class _PhraseDockOption {
  /// 该选项在全局 options 数组中的下标。
  final int index;

  /// 原始选项数据。
  final QuizModelOptions? option;

  /// 选项组件 key。
  final GlobalKey? key;

  /// 当前选项可落入的所有 position。
  final List<int> positions;

  /// 当前拖拽偏移量；为 `null` 表示未处于拖拽中。
  Offset? dragOffset;

  /// 当前是否正在执行吸附动画。
  bool isAnimating = false;

  /// 当前是否处于错误反馈态。
  bool isError = false;

  /// 当前是否已被顶部题干使用。
  bool isSelected = false;

  _PhraseDockOption({
    required this.index,
    this.option,
    this.key,
    this.positions = const [],
  });
}

/// 页面级结果飞入动画的数据模型。
class _ResultFlyAnimationData {
  /// 当前飞入的结果 id。
  final String resultId;

  /// 当前飞入的结果数据。
  final _ResultData result;

  /// 动画起点矩形。
  final Rect startRect;

  /// 动画终点矩形。
  final Rect endRect;

  /// 当前是否已经开始朝终点移动。
  final bool isAnimatingToTarget;

  /// 当前飞入的结果是否也是当前媒资展示句。
  final bool isCurrentDisplay;

  const _ResultFlyAnimationData({
    required this.resultId,
    required this.result,
    required this.startRect,
    required this.endRect,
    required this.isAnimatingToTarget,
    required this.isCurrentDisplay,
  });

  /// 复制一份飞入动画数据，并允许按需覆盖字段。
  _ResultFlyAnimationData copyWith({
    bool? isAnimatingToTarget,
    bool? isCurrentDisplay,
  }) {
    return _ResultFlyAnimationData(
      resultId: resultId,
      result: result,
      startRect: startRect,
      endRect: endRect,
      isAnimatingToTarget: isAnimatingToTarget ?? this.isAnimatingToTarget,
      isCurrentDisplay: isCurrentDisplay ?? this.isCurrentDisplay,
    );
  }
}

/// 用于在子集兼容判断里提前中断遍历的哨兵异常。
class _SubsetBreakSignal implements Exception {}
