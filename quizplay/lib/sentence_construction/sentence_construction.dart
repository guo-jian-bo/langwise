import 'dart:async';
import 'dart:math';

import 'package:audio_player_ex/audio_player_ex.dart';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:quiz_play/component/errShakeWidget.dart';
import 'package:quiz_play/component/play_icon_button.dart';
import 'package:quiz_play/component/tap_scale_widget.dart';
import 'package:quiz_play/utils/config.dart';
import 'package:quiz_play/utils/karaoke_subtitles_utils.dart';
import 'package:ui_essentials/ui_essentials.dart';

import '../component/quiz_next_button_widget.dart';
import '../models/quiz_operation_steps_model.dart';
import '../models/quiz_play_style.dart';
import '../quiz_play.dart';
import '../utils/color_utils.dart';
import '../utils/language_text_utils.dart';
import '../utils/utils.dart';

class SentenceConstruction extends StatefulWidget {
  /// 当前题目数据
  final QuizModel? data;

  /// 外层题目生命周期回调
  final QuizPlayListener? listener;

  /// 句型拨盘
  const SentenceConstruction({super.key, this.data, this.listener});

  @override
  State<SentenceConstruction> createState() => _SentenceConstructionState();
}

class _SentenceConstructionState extends State<SentenceConstruction> {
  /// 结果飞入动画时长。
  static const Duration _resultFlyAnimationDuration = Duration(milliseconds: 500);

  /// 句型骨架里的占位符匹配规则。
  static final RegExp _stemPlaceholderRegExp = RegExp(r'{{\d+}}');

  /// 槽位文本匹配时用于裁掉词首词尾标点，避免 `apple.` 影响 `apple` 命中。
  static final RegExp _slotTrimEdgePunctuationRegex = RegExp(r'^[^\p{L}\p{N}]+|[^\p{L}\p{N}]+$', unicode: true);

  /// 拨盘虚拟循环重复次数；用于在 `CupertinoPicker.builder` 上模拟 loop。
  static const int _dialLoopRepeatCount = 200;

  /// 拨盘判题防抖时长；快速连续点击时仅对最后一次停稳结果判题。
  static const Duration _dialSelectionDebounceDuration = Duration(milliseconds: 200);

  /// 日志
  QuizLogModel logModel = QuizLogModel();
  QuizLogStepModel logStep = QuizLogStepModel();

  AudioPlayerEx audioPlayerEx = AudioPlayerEx(businessKey: QuizAudioErrorMonitor.instance.businessKey);
  StreamSubscription<QuizStateType>? stateController;
  StreamSubscription<Duration>? audioPositionSubscription;
  bool isDemo = true;

  QuizModelStems? stem;
  QuizModelConfig? quizModelConfig;

  /// 句子
  List<_ContentData> contentList = [];

  /// 正确的句子
  List<_ResultData> resultList = [];

  /// 已经被用户成功拼出过的结果 id 集合
  Set<String> matchedResultIdSet = {};

  /// 按首次答对先后顺序记录的结果 id 列表。
  List<String> matchedResultOrderIdList = [];

  /// 当前冲突的视觉空槽下标集合
  Set<int> conflictContentIndexSet = {};

  /// 当前这一刻是否正好命中的合法句
  _ResultData? currentMatchedResult;

  /// 当前媒资区正在展示的合法句
  _ResultData? currentDisplayResult;

  /// 当前仅用于题面槽位边框绿色反馈的合法句 id；飞入动画结束后会清空。
  String? _successHighlightResultId;

  /// 自动播放成功反馈的版本号，用于丢弃过期的串行播放任务。
  int successFeedbackVersion = 0;

  /// 当前是否正在播放答对提示音；这段时间内视频区保留展示但禁止点击。
  bool isPlayingBingoFeedback = false;

  /// 最近一次被用户主动修改的空槽下标
  int? lastChangedContentIndex;

  /// 是否正在执行程序化联动拨盘，避免重复触发 autoAlign
  bool isSyncingSelection = false;

  /// 联动拨盘结束后的解锁定时器
  Timer? selectionSyncTimer;

  /// 页面级 Stack 的定位 key，用于换算飞入动画的局部坐标。
  final GlobalKey _pageStackKey = GlobalKey();

  /// 题面骨架容器 key，作为飞入动画的起点。
  final GlobalKey _contentWidgetKey = GlobalKey();

  /// 底部完成顺序槽位 key 映射，作为飞入动画的终点。
  final Map<int, GlobalKey> _resultSlotKeyMap = {};

  /// 当前正在等待飞入完成的结果 id 集合；命中后先隐藏目标内容，等待动画落位再显示。
  final Set<String> _animatingResultIdSet = {};

  /// 当前正在执行的结果飞入动画数据。
  _ResultFlyAnimationData? _currentFlyAnimationData;

  /// 当前是否正处于“先滚动到结果，再执行成功动画”的锁交互阶段。
  bool _isRunningSuccessResultSequence = false;

  /// 当前飞入动画完成通知；用于串起“滚动结果 -> 飞入动画 -> 解锁交互”的时序。
  Completer<void>? _resultFlyAnimationCompleter;

  /// 结果飞入动画完成定时器。
  Timer? _resultFlyTimer;

  /// 冲突拨盘抖动复位定时器。
  Timer? _conflictShakeResetTimer;

  /// 当前需要执行错误抖动的拨盘下标集合。
  final Set<int> _shakingConflictContentIndexSet = {};

  /// 当前仍处于滚动中的拨盘下标集合；滚动结束前禁止点击音频播放按钮。
  final Set<int> _dialScrollingContentIndexSet = {};

  /// 当前正在执行循环归位的拨盘下标集合；用于拦截归位过程中再次触发的结束回调。
  final Set<int> _dialNormalizingContentIndexSet = {};

  /// 当前正在执行“删占位后重排”的拨盘下标集合；用于忽略内部 jump 产生的重复判题。
  final Set<int> _dialPlaceholderRebasingContentIndexSet = {};

  /// 拨盘判题防抖定时器；同一个拨盘只保留最后一次停稳结果的判题任务。
  final Map<int, Timer> _dialSelectionDebounceTimerMap = {};

  /// 图片区轻微放大复位定时器。
  Timer? _imageScaleResetTimer;

  /// 当前图片区是否处于轻微放大态。
  bool _isImageScaling = false;

  /// 当前题型测试 id 前缀。
  String get testType => widget.data?.type?.trim().isNotEmpty == true ? widget.data!.type!.trim() : 'unknown';

  @override
  void initState() {
    super.initState();
    logModel.exerciseId = widget.data?.uid;
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      isDemo = QuizPlayConfig.of(context).isDemo;
      stateListener();
      _listenPlayAudio();
      initData();
    });
  }

  @override
  void dispose() {
    try {
      selectionSyncTimer?.cancel();
      _resultFlyTimer?.cancel();
      _completeResultFlyAnimationCompleter();
      _conflictShakeResetTimer?.cancel();
      _imageScaleResetTimer?.cancel();
      for (final Timer timer in _dialSelectionDebounceTimerMap.values) {
        timer.cancel();
      }
      _dialSelectionDebounceTimerMap.clear();
      audioPositionSubscription?.cancel();
      for (int i = 0; i < contentList.length; i++) {
        contentList[i].controller?.dispose();
        contentList[i].controller = null;
      }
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
        if (mounted) setState(() {});
        await _stopSentenceAudio();
        await _stopSentenceVideo();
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

  /// 根据题目数据初始化骨架、合法答案、拨盘控制器与运行时状态。
  void initData() {
    logModel.startTime = DateTime.now();
    if (mounted) widget.listener?.onStep?.call(logModel);

    if (widget.data == null) return;
    quizModelConfig = widget.data?.config;
    List<QuizModelStems?> stems = widget.data!.stems ?? [];
    if (stems.isEmpty) return;
    matchedResultIdSet.clear();
    matchedResultOrderIdList.clear();
    conflictContentIndexSet.clear();
    currentMatchedResult = null;
    currentDisplayResult = null;
    _successHighlightResultId = null;
    lastChangedContentIndex = null;
    _resultFlyTimer?.cancel();
    _resultFlyTimer = null;
    _currentFlyAnimationData = null;
    _resultSlotKeyMap.clear();
    _animatingResultIdSet.clear();
    _shakingConflictContentIndexSet.clear();
    _dialScrollingContentIndexSet.clear();
    _isImageScaling = false;
    resultList.clear();
    contentList.clear();

    stem = _getPrimaryStem(stems);
    String? stemText = stem?.text;
    if (stemText == null) return;
    String currentPattern = _normalizeStemPattern(stemText);
    for (int i = 0; i < stems.length; i++) {
      QuizModelStems? element = stems[i];
      if (element == null) continue;
      if (_normalizeStemPattern(element.text) != currentPattern) continue;
      _ResultData? resultData = _buildResultData(element, i);
      if (resultData == null) continue;
      resultList.add(resultData);
    }
    Map<int, List<_OptionData>> blankOptionMap = _buildBlankOptionMap(stems: stems, currentStem: stem);
    audioPlayerEx.setAudioContext();
    List<AssBlankSubtitle> stemAssList = _buildStemAssList(stem);
    Map<int, QuizModelStemSlot> contentSlotMap = _buildContentSlotMap(
      currentStem: stem,
      stemAssList: stemAssList,
    );
    bool hasStemSlots = stem?.slots?.any((item) => item?.text?.trim().isNotEmpty == true) == true;
    for (int i = 0; i < stemAssList.length; i++) {
      int? position = _getStemPosition(stemAssList[i].text);
      List<_OptionData> optionList = position == null ? [] : (blankOptionMap[i] ?? getOptionList(position));
      optionList.shuffle();
      _ContentData contentData = _ContentData(
        contentIndex: i,
        ass: stemAssList[i],
        text: stemAssList[i].text,
        slot: contentSlotMap[i],
        hasStemSlots: hasStemSlots,
        isBlank: position != null,
        optionList: optionList,
      );
      contentData.isAutoFillBlank = contentData.isBlank && optionList.any((item) => item.autoAlign);
      contentData.hasPendingPlaceholder = contentData.isBlank && !contentData.isAutoFillBlank && optionList.isNotEmpty;
      if (contentData.isBlank && !contentData.isAutoFillBlank && optionList.isNotEmpty) {
        contentData.controller = _createDialController(contentData);
      }
      contentList.add(contentData);
    }
    _refreshSelectionState();
    if (mounted) setState(() {});

    logStep.startTime = DateTime.now();
  }

  /// 为 ASS 解析提供 position -> 文本 的对齐映射。
  List<TextOptionModel> _buildTextOptionModels() {
    List<QuizModelOptions?> options = widget.data?.options ?? [];
    List<TextOptionModel> resp = [];
    for (int i = 0; i < options.length; i++) {
      QuizModelOptions? option = options[i];
      if (option == null) continue;
      List<int?> positionList = option.positions ?? [];
      if (positionList.isEmpty) continue;
      for (int j = 0; j < positionList.length; j++) {
        int? position = positionList[j];
        if (position == null) continue;
        resp.add(TextOptionModel(position, option.text ?? ""));
      }
    }
    return resp;
  }

  /// 把 stem 的 text + textAss 统一解析成带时间轴的 token 列表。
  List<AssBlankSubtitle> _buildStemAssList(QuizModelStems? stemData) {
    if (stemData == null) return [];
    String contentText = stemData.text ?? '';
    if (contentText.isEmpty) return [];
    List<AssSubtitle> assSubtitles = KaraokeSubtitlesUtils.parseKaraokeSubtitles(stemData.textAss ?? "");
    return KaraokeSubtitlesUtils.convertAssToModel(contentText, assSubtitles, options: _buildTextOptionModels());
  }

  /// 从多条 stems 中选出当前题目要渲染的主骨架。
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

  /// 把一条合法 stem 转成运行时结果结构，顺便建立空槽答案映射。
  _ResultData? _buildResultData(QuizModelStems stemData, int stemIndex) {
    List<AssBlankSubtitle> stemAssList = _buildStemAssList(stemData);
    if (stemAssList.isEmpty) return null;
    bool isVideo = quizModelConfig?.stemIsVideo == true || quizModelConfig?.stemIsVideoText == true;
    String resultText = '';
    Map<int, int> answerOptionIndexMap = {};
    for (int i = 0; i < stemAssList.length; i++) {
      String appendText = stemAssList[i].text;
      int? position = _getStemPosition(stemAssList[i].text);
      if (position != null) {
        List<_OptionData> optionList = getOptionList(position);
        if (optionList.isEmpty) return null;
        appendText = optionList.first.text ?? '';
        answerOptionIndexMap[i] = optionList.first.index;
      }
      resultText = "$resultText${stemAssList[i].leftSpace}$appendText${stemAssList[i].rightSpace}";
    }
    return _ResultData(
      id: _buildResultId(stemData, stemIndex),
      stem: stemData,
      text: resultText.trim(),
      assList: stemAssList,
      answerOptionIndexMap: answerOptionIndexMap,
      videoController: isVideo ? TipsVideoWidgetController() : null,
    );
  }

  /// 为每条合法结果生成稳定的本地唯一 id。
  String _buildResultId(QuizModelStems stemData, int stemIndex) {
    return "${stemIndex}_${stemData.text ?? ''}";
  }

  /// 汇总同一骨架下每个视觉空槽可拨动的候选项。
  Map<int, List<_OptionData>> _buildBlankOptionMap({
    required List<QuizModelStems?> stems,
    QuizModelStems? currentStem,
  }) {
    String currentPattern = _normalizeStemPattern(currentStem?.text);
    Map<int, List<_OptionData>> resp = {};
    for (int i = 0; i < stems.length; i++) {
      String pattern = _normalizeStemPattern(stems[i]?.text);
      if (pattern.isEmpty || pattern != currentPattern) continue;
      List<AssBlankSubtitle> assList = _buildStemAssList(stems[i]);
      for (int j = 0; j < assList.length; j++) {
        int? position = _getStemPosition(assList[j].text);
        if (position == null) continue;
        List<_OptionData> currentOptions = getOptionList(position);
        if (currentOptions.isEmpty) continue;
        List<_OptionData> optionList = resp[j] ?? [];
        for (int k = 0; k < currentOptions.length; k++) {
          bool isExist = optionList.any((item) => item.index == currentOptions[k].index);
          if (isExist) continue;
          optionList.add(currentOptions[k]);
        }
        resp[j] = optionList;
      }
    }
    return resp;
  }

  /// 把不同编号的占位符统一归一成同一个骨架模式。
  String _normalizeStemPattern(String? text) {
    if (text == null || text.isEmpty) return '';
    return text.replaceAll(_stemPlaceholderRegExp, '{{}}');
  }

  /// 从 `{{N}}` 文本里解析出后端 position。
  int? _getStemPosition(String text) {
    if (!text.startsWith("{{") || !text.endsWith("}}")) return null;
    return int.tryParse(text.substring(2, text.length - 2));
  }

  /// 根据后端 position 找到该位置可使用的 options。
  List<_OptionData> getOptionList(int stemPosition) {
    List<QuizModelOptions?> options = widget.data?.options ?? [];
    if (options.isEmpty) return [];
    List<_OptionData> resp = [];

    for (int i = 0; i < options.length; i++) {
      QuizModelOptions? element = options[i];
      if (element == null) continue;
      List<int?> positionList = element.positions ?? [];
      if (positionList.isEmpty) continue;
      if (!positionList.contains(stemPosition)) continue;
      resp.add(_OptionData(
        text: element.text ?? '',
        index: i,
        autoAlign: element.autoAlign == true,
      ));
    }
    return resp;
  }

  /// 为当前主骨架的整句 token 挂上对应的 `slot`。
  Map<int, QuizModelStemSlot> _buildContentSlotMap({
    required QuizModelStems? currentStem,
    required List<AssBlankSubtitle> stemAssList,
  }) {
    List<QuizModelStemSlot?> slots = currentStem?.slots ?? [];
    if (slots.isEmpty || stemAssList.isEmpty) return {};
    List<_ContentSlotMatchToken> tokenList = _buildContentSlotMatchTokens(stemAssList);
    if (tokenList.isEmpty) return {};
    List<_ContentSlotMatchGroup> groupList = _matchContentSlotTokens(tokenList, slots);
    Map<int, QuizModelStemSlot> resp = {};
    for (int i = 0; i < groupList.length; i++) {
      QuizModelStemSlot? slot = groupList[i].slot;
      if (slot == null) continue;
      for (int j = 0; j < groupList[i].tokens.length; j++) {
        _ContentSlotMatchToken token = groupList[i].tokens[j];
        resp[token.contentIndex] = slot;
      }
    }
    return resp;
  }

  /// 把当前主骨架 token 序列转成槽位匹配所需的文本流。
  List<_ContentSlotMatchToken> _buildContentSlotMatchTokens(List<AssBlankSubtitle> stemAssList) {
    List<_ContentSlotMatchToken> resp = [];
    for (int i = 0; i < stemAssList.length; i++) {
      int? position = _getStemPosition(stemAssList[i].text);
      bool isBlank = position != null;
      String matchText = stemAssList[i].text;
      if (position != null) {
        List<_OptionData> optionList = getOptionList(position);
        if (optionList.isNotEmpty && optionList.first.text?.trim().isNotEmpty == true) {
          matchText = optionList.first.text ?? matchText;
        }
      }
      resp.add(_ContentSlotMatchToken(
        contentIndex: i,
        text: matchText,
        isBlank: isBlank,
      ));
    }
    return resp;
  }

  /// 按 `slots` 的 text 顺序，把槽位依次挂到整句 token 流上。
  List<_ContentSlotMatchGroup> _matchContentSlotTokens(List<_ContentSlotMatchToken> tokenList, List<QuizModelStemSlot?> slots) {
    if (tokenList.isEmpty) return [];
    List<QuizModelStemSlot> validSlots = [];
    List<QuizModelStemSlot> controlledSlots = [];
    for (int i = 0; i < slots.length; i++) {
      QuizModelStemSlot? slot = slots[i];
      String slotText = slot?.text?.trim() ?? "";
      if (slot == null || slotText.isEmpty) continue;
      if (slot.controlled == true) {
        controlledSlots.add(slot);
        continue;
      }
      validSlots.add(slot);
    }
    if (validSlots.isEmpty) {
      return _attachControlledContentSlots(
        _buildDefaultContentSlotGroups(tokenList),
        controlledSlots,
      );
    }

    List<_ContentSlotMatchGroup> result = [];
    int slotIndex = 0;
    int cursor = 0;
    while (cursor < tokenList.length) {
      QuizModelStemSlot? currentSlot = slotIndex < validSlots.length ? validSlots[slotIndex] : null;
      if (currentSlot != null) {
        _ContentSlotMatchResult? matchResult = _matchContentSlotAtCursor(
          tokenList,
          cursor,
          currentSlot,
        );
        if (matchResult != null && matchResult.tokens.isNotEmpty) {
          result.add(_ContentSlotMatchGroup(
            tokens: matchResult.tokens,
            slot: currentSlot,
          ));
          cursor = matchResult.nextCursor;
          slotIndex++;
          continue;
        }
      }

      result.add(_ContentSlotMatchGroup(
        tokens: [tokenList[cursor]],
        slot: null,
      ));
      cursor++;
    }
    if (result.isEmpty) {
      return _attachControlledContentSlots(
        _buildDefaultContentSlotGroups(tokenList),
        controlledSlots,
      );
    }
    return _attachControlledContentSlots(result, controlledSlots);
  }

  /// 尝试从当前 cursor 起匹配某一个 `slot`。
  _ContentSlotMatchResult? _matchContentSlotAtCursor(
    List<_ContentSlotMatchToken> tokenList,
    int cursor,
    QuizModelStemSlot slot,
  ) {
    String slotNorm = _normalizeSlotMatchText(slot.text ?? "");
    if (slotNorm.isEmpty) return null;
    if (cursor < 0 || cursor >= tokenList.length) return null;
    if (_isPurePunctuationSlotText(tokenList[cursor].text)) return null;

    List<String> builtWords = [];
    List<_ContentSlotMatchToken> group = [];
    for (int i = cursor; i < tokenList.length; i++) {
      _ContentSlotMatchToken token = tokenList[i];
      if (_isPurePunctuationSlotText(token.text)) {
        if (group.isEmpty) return null;
        group.add(token);
        continue;
      }

      String tokenNorm = _normalizeSlotMatchText(token.text);
      if (tokenNorm.isEmpty) return null;

      builtWords.add(tokenNorm);
      String nextNorm = builtWords.join(' ');
      if (!_isSlotPrefixMatch(slotNorm, nextNorm)) return null;

      group.add(token);
      if (nextNorm == slotNorm) {
        return _ContentSlotMatchResult(tokens: group, nextCursor: i + 1);
      }
    }
    return null;
  }

  /// 把受控槽位按顺序挂回未命中的分组，避免页面回落显示为“固定”。
  List<_ContentSlotMatchGroup> _attachControlledContentSlots(
    List<_ContentSlotMatchGroup> groupList,
    List<QuizModelStemSlot> controlledSlots,
  ) {
    if (groupList.isEmpty || controlledSlots.isEmpty) return groupList;
    List<_ContentSlotMatchGroup> resp = [];
    int controlledIndex = 0;
    for (int i = 0; i < groupList.length; i++) {
      _ContentSlotMatchGroup group = groupList[i];
      QuizModelStemSlot? currentSlot = controlledIndex < controlledSlots.length ? controlledSlots[controlledIndex] : null;
      if (group.slot != null || currentSlot == null) {
        resp.add(group);
        continue;
      }
      if (!_isContentSlotGroupExactMatch(group.tokens, currentSlot)) {
        resp.add(group);
        continue;
      }
      resp.add(_ContentSlotMatchGroup(
        tokens: group.tokens,
        slot: currentSlot,
      ));
      controlledIndex++;
    }
    return resp;
  }

  /// 判断当前分组文本是否与目标 `slot.text` 精确一致。
  bool _isContentSlotGroupExactMatch(List<_ContentSlotMatchToken> tokenList, QuizModelStemSlot slot) {
    if (tokenList.isEmpty) return false;
    String slotNorm = _normalizeSlotMatchText(slot.text ?? "");
    if (slotNorm.isEmpty) return false;
    List<String> groupWords = [];
    for (int i = 0; i < tokenList.length; i++) {
      if (_isPurePunctuationSlotText(tokenList[i].text)) continue;
      String tokenNorm = _normalizeSlotMatchText(tokenList[i].text);
      if (tokenNorm.isEmpty) continue;
      groupWords.add(tokenNorm);
    }
    if (groupWords.isEmpty) return false;
    return groupWords.join(' ') == slotNorm;
  }

  /// 为所有未命中的 token 构建默认单项分组。
  List<_ContentSlotMatchGroup> _buildDefaultContentSlotGroups(List<_ContentSlotMatchToken> tokenList) {
    return List.generate(tokenList.length, (index) {
      return _ContentSlotMatchGroup(
        tokens: [tokenList[index]],
        slot: null,
      );
    });
  }

  /// 判断文本是否仅由标点组成。
  bool _isPurePunctuationSlotText(String text) {
    String trimmedText = text.trim();
    if (trimmedText.isEmpty) return false;
    return KaraokeSubtitlesUtils.symbolRegex.hasMatch(trimmedText);
  }

  /// 统一槽位匹配使用的标准化文本。
  String _normalizeSlotMatchText(String text) {
    List<String> partList = text.toLowerCase().trim().split(' ');
    List<String> wordList = [];
    for (int i = 0; i < partList.length; i++) {
      String word = partList[i].trim().replaceAll(_slotTrimEdgePunctuationRegex, "");
      if (word.isEmpty) continue;
      wordList.add(word);
    }
    return wordList.join(' ');
  }

  /// 判断当前累计文本是否仍可能命中目标槽位文本。
  bool _isSlotPrefixMatch(String source, String target) {
    if (target.isEmpty) return false;
    if (source == target) return true;
    return source.startsWith('$target ');
  }

  /// 生成拨盘控制器使用的真实 options。
  List<int> _buildWheelOptions(_ContentData contentData) {
    if (contentData.optionList.isEmpty) return [];
    return List.generate(contentData.optionList.length, (index) => index);
  }

  /// 当前拨盘真实 option 数量，不包含初始占位项。
  int _getDialOptionCount(_ContentData contentData) {
    return _buildWheelOptions(contentData).length;
  }

  /// 当前拨盘是否还需要保留初始“待拨”占位项。
  bool _hasDialPlaceholder(_ContentData contentData) {
    return contentData.hasPendingPlaceholder && contentData.optionList.isNotEmpty;
  }

  /// 拨盘的单行高度。
  double _getDialItemExtent() {
    return 80.wMin;
  }

  /// 单个拨盘真实语义项数量；包含一个“待拨占位项”。
  int _getDialRealItemCount(_ContentData contentData) {
    return _getDialOptionCount(contentData) + (_hasDialPlaceholder(contentData) ? 1 : 0);
  }

  /// 当前拨盘虚拟循环总项数。
  int _getDialLoopingChildCount(_ContentData contentData) {
    if (_hasDialPlaceholder(contentData)) {
      return (_getDialOptionCount(contentData) * _dialLoopRepeatCount) + 1;
    }
    return _getDialRealItemCount(contentData) * _dialLoopRepeatCount;
  }

  /// 当前拨盘虚拟循环中段的起始绝对下标。
  int _getDialLoopingMiddleBaseIndex(_ContentData contentData) {
    if (_hasDialPlaceholder(contentData)) {
      return _getDialSinglePlaceholderAbsoluteIndex(contentData);
    }
    return _getDialRealItemCount(contentData) * (_dialLoopRepeatCount ~/ 2);
  }

  /// 初始化空态时，全局唯一“待拨”占位项的绝对下标。
  int _getDialSinglePlaceholderAbsoluteIndex(_ContentData contentData) {
    return _getDialOptionCount(contentData) * (_dialLoopRepeatCount ~/ 2);
  }

  /// 统一处理负数取模，确保返回值稳定落在 `[0, divisor)`。
  int _positiveModulo(int value, int divisor) {
    if (divisor <= 0) return 0;
    int remainder = value % divisor;
    return remainder < 0 ? remainder + divisor : remainder;
  }

  /// 判断某个绝对下标是否正好命中初始化空态的唯一占位项。
  bool _isDialPlaceholderAbsoluteIndex(
    _ContentData contentData,
    int absolutePickerIndex,
  ) {
    return _hasDialPlaceholder(contentData) && absolutePickerIndex == _getDialSinglePlaceholderAbsoluteIndex(contentData);
  }

  /// 把本地选项下标映射为 picker 的真实 item 下标；`0` 表示待拨占位项。
  int _dialLocalIndexToPickerIndex(_ContentData contentData, int localIndex) {
    if (_hasDialPlaceholder(contentData)) {
      return localIndex < 0 ? 0 : localIndex + 1;
    }
    return localIndex < 0 ? 0 : localIndex;
  }

  /// 把 picker 的真实 item 下标还原为本地选项下标；`0` 表示待拨。
  int _pickerIndexToDialLocalIndex(_ContentData contentData, int pickerIndex) {
    if (_hasDialPlaceholder(contentData)) {
      return pickerIndex <= 0 ? -1 : pickerIndex - 1;
    }
    return pickerIndex;
  }

  /// 把绝对 item 下标映射回当前拨盘的真实 picker item 下标。
  int _absolutePickerIndexToRealPickerIndex(_ContentData contentData, int absolutePickerIndex) {
    if (_hasDialPlaceholder(contentData)) {
      if (_isDialPlaceholderAbsoluteIndex(contentData, absolutePickerIndex)) {
        return 0;
      }
      int optionCount = _getDialOptionCount(contentData);
      if (optionCount <= 0) return 0;
      int optionSerialIndex = absolutePickerIndex > _getDialSinglePlaceholderAbsoluteIndex(contentData) ? absolutePickerIndex - 1 : absolutePickerIndex;
      return _positiveModulo(optionSerialIndex, optionCount) + 1;
    }
    return _positiveModulo(absolutePickerIndex, _getDialRealItemCount(contentData));
  }

  /// 为指定本地下标生成一个落在循环中段附近的初始绝对 item 下标。
  int _getDialInitialAbsolutePickerIndex(_ContentData contentData, int localIndex) {
    if (localIndex < 0) {
      return _getDialLoopingMiddleBaseIndex(contentData);
    }
    return _getNearestAbsolutePickerIndexByRealPickerIndex(
      contentData,
      _dialLocalIndexToPickerIndex(contentData, localIndex),
      anchorAbsolutePickerIndex: _getDialLoopingMiddleBaseIndex(contentData),
    );
  }

  /// 创建拨盘滚轮控制器；支持在删占位重排时显式指定新的绝对初始下标。
  FixedExtentScrollController _createDialController(
    _ContentData contentData, {
    int? initialAbsolutePickerIndex,
  }) {
    return FixedExtentScrollController(
      initialItem: initialAbsolutePickerIndex ?? _getDialInitialAbsolutePickerIndex(contentData, contentData.selectedIndex),
    );
  }

  /// 删除唯一占位项后，把旧循环体系里的绝对下标平移到新体系，保证视觉选中项不串位。
  int _rebaseDialAbsolutePickerIndexAfterRemovingPlaceholder(
    _ContentData contentData,
    int absolutePickerIndex,
  ) {
    if (!_hasDialPlaceholder(contentData)) {
      return absolutePickerIndex;
    }
    int placeholderAbsoluteIndex = _getDialSinglePlaceholderAbsoluteIndex(contentData);
    if (absolutePickerIndex > placeholderAbsoluteIndex) {
      return absolutePickerIndex - 1;
    }
    return absolutePickerIndex;
  }

  /// 根据当前绝对 item 下标，找到离它最近的目标 picker 绝对下标。
  int _getNearestAbsolutePickerIndexByRealPickerIndex(
    _ContentData contentData,
    int targetRealPickerIndex, {
    int? anchorAbsolutePickerIndex,
  }) {
    if (_hasDialPlaceholder(contentData)) {
      if (targetRealPickerIndex <= 0) {
        return _getDialSinglePlaceholderAbsoluteIndex(contentData);
      }
      int optionCount = _getDialOptionCount(contentData);
      if (optionCount <= 0) return 0;
      int placeholderAbsoluteIndex = _getDialSinglePlaceholderAbsoluteIndex(contentData);
      int targetLocalIndex = targetRealPickerIndex - 1;
      int anchorIndex = anchorAbsolutePickerIndex ?? _getDialInitialAbsolutePickerIndex(contentData, contentData.selectedIndex);
      int anchorOptionSerialIndex = anchorIndex > placeholderAbsoluteIndex ? anchorIndex - 1 : anchorIndex;
      int baseCycle = anchorOptionSerialIndex ~/ optionCount;
      int bestIndex = 0;
      int? bestDistance;
      for (int cycleOffset = -1; cycleOffset <= 1; cycleOffset++) {
        int candidateOptionSerialIndex = ((baseCycle + cycleOffset) * optionCount) + targetLocalIndex;
        int candidateIndex = candidateOptionSerialIndex >= placeholderAbsoluteIndex ? candidateOptionSerialIndex + 1 : candidateOptionSerialIndex;
        int candidateDistance = (candidateIndex - anchorIndex).abs();
        if (bestDistance == null || candidateDistance < bestDistance) {
          bestDistance = candidateDistance;
          bestIndex = candidateIndex;
        }
      }
      return bestIndex;
    }
    int realItemCount = _getDialRealItemCount(contentData);
    int anchorIndex = anchorAbsolutePickerIndex ?? _getDialInitialAbsolutePickerIndex(contentData, contentData.selectedIndex);
    int baseCycle = anchorIndex ~/ realItemCount;
    int bestIndex = (baseCycle * realItemCount) + targetRealPickerIndex;
    int bestDistance = (bestIndex - anchorIndex).abs();
    for (int cycleOffset = -1; cycleOffset <= 1; cycleOffset++) {
      int candidateIndex = ((baseCycle + cycleOffset) * realItemCount) + targetRealPickerIndex;
      int candidateDistance = (candidateIndex - anchorIndex).abs();
      if (candidateDistance < bestDistance) {
        bestDistance = candidateDistance;
        bestIndex = candidateIndex;
      }
    }
    return bestIndex;
  }

  /// 计算当前绝对 item 下标归位到循环中段后的目标位置。
  int _getNormalizedDialAbsolutePickerIndex(_ContentData contentData, int currentAbsoluteIndex) {
    if (_isDialPlaceholderAbsoluteIndex(contentData, currentAbsoluteIndex)) {
      return _getDialSinglePlaceholderAbsoluteIndex(contentData);
    }
    int normalizedRealPickerIndex = _absolutePickerIndexToRealPickerIndex(contentData, currentAbsoluteIndex);
    return _getNearestAbsolutePickerIndexByRealPickerIndex(
      contentData,
      normalizedRealPickerIndex,
      anchorAbsolutePickerIndex: _getDialLoopingMiddleBaseIndex(contentData),
    );
  }

  /// 把当前绝对 item 下标归位到循环中段，避免长时间滚动后逼近边界。
  void _normalizeDialControllerPosition(_ContentData contentData, int currentAbsoluteIndex) {
    if (contentData.controller == null) return;
    if (!contentData.controller!.hasClients) return;
    if (_dialNormalizingContentIndexSet.contains(contentData.contentIndex)) {
      return;
    }
    int targetAbsoluteIndex = _getNormalizedDialAbsolutePickerIndex(contentData, currentAbsoluteIndex);
    if (targetAbsoluteIndex == currentAbsoluteIndex) return;
    _dialNormalizingContentIndexSet.add(contentData.contentIndex);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        _dialNormalizingContentIndexSet.remove(contentData.contentIndex);
        return;
      }
      if (contentData.controller?.hasClients != true) {
        _dialNormalizingContentIndexSet.remove(contentData.contentIndex);
        return;
      }
      contentData.controller!.jumpToItem(targetAbsoluteIndex);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _dialNormalizingContentIndexSet.remove(contentData.contentIndex);
      });
    });
  }

  /// 读取当前拨盘停在中线附近的本地下标；滚动中也会跟随当前中心项更新。
  int _getDialPreviewLocalIndex(_ContentData contentData) {
    if (contentData.controller == null) return contentData.selectedIndex;
    if (!contentData.controller!.hasClients) return contentData.selectedIndex;
    return _pickerIndexToDialLocalIndex(contentData, _absolutePickerIndexToRealPickerIndex(contentData, contentData.controller!.selectedItem));
  }

  /// 统一处理拨盘滚动后的选中态、autoAlign 与页面状态刷新。
  void wheelControllerOnChanged(
    _ContentData contentData,
    int value, {
    bool shouldReplayConflictFeedback = false,
  }) {
    if (value < 0) {
      contentData.selectedIndex = value;
      _refreshSelectionState(shouldReplayConflictFeedback: shouldReplayConflictFeedback);
      if (mounted) setState(() {});
      return;
    }
    contentData.selectedIndex = value;
    if (!isSyncingSelection) {
      lastChangedContentIndex = contentData.contentIndex;
      if (quizModelConfig?.autoAlign == true) {
        _autoAlignSelection(contentData);
      } else {
        _syncAutoFillBlankSelections();
      }
    }
    _refreshSelectionState(shouldReplayConflictFeedback: shouldReplayConflictFeedback);
    if (mounted) setState(() {});
  }

  /// 更新某个拨盘的滚动态，用于在拨动期间禁用句子音频按钮。
  void _updateDialScrollingState(int contentIndex, bool isScrolling) {
    bool hasChanged = isScrolling ? _dialScrollingContentIndexSet.add(contentIndex) : _dialScrollingContentIndexSet.remove(contentIndex);
    if (!hasChanged) return;
    if (mounted) {
      setState(() {});
    }
  }

  /// 取消某个拨盘当前挂起的判题防抖任务。
  void _cancelDialSelectionDebounce(int contentIndex) {
    _dialSelectionDebounceTimerMap.remove(contentIndex)?.cancel();
  }

  /// 为某个拨盘安排延迟判题；快速连续点击时只会执行最后一次。
  void _scheduleDialSelectionCommit(_ContentData contentData, int settledAbsoluteIndex) {
    _cancelDialSelectionDebounce(contentData.contentIndex);
    _dialSelectionDebounceTimerMap[contentData.contentIndex] = Timer(_dialSelectionDebounceDuration, () {
      _dialSelectionDebounceTimerMap.remove(contentData.contentIndex);
      if (!mounted) return;
      if (_dialScrollingContentIndexSet.contains(contentData.contentIndex)) {
        int latestAbsoluteIndex = contentData.controller?.hasClients == true ? contentData.controller!.selectedItem : settledAbsoluteIndex;
        _scheduleDialSelectionCommit(contentData, latestAbsoluteIndex);
        return;
      }
      int latestAbsoluteIndex = contentData.controller?.hasClients == true ? contentData.controller!.selectedItem : settledAbsoluteIndex;
      int value = _pickerIndexToDialLocalIndex(contentData, _absolutePickerIndexToRealPickerIndex(contentData, latestAbsoluteIndex));
      wheelControllerOnChanged(contentData, value, shouldReplayConflictFeedback: true);
      _removeDialPlaceholderAfterSettle(
        contentData,
        latestAbsoluteIndex,
        value,
      );
    });
  }

  /// 拨盘首次稳定选中后移除初始占位，并把滚轮无感归位到新的循环体系。
  void _removeDialPlaceholderAfterSettle(
    _ContentData contentData,
    int settledAbsoluteIndex,
    int selectedLocalIndex,
  ) {
    if (!_hasDialPlaceholder(contentData) || selectedLocalIndex < 0) {
      _normalizeDialControllerPosition(contentData, settledAbsoluteIndex);
      return;
    }
    FixedExtentScrollController? previousController = contentData.controller;
    int targetAbsoluteIndex = _rebaseDialAbsolutePickerIndexAfterRemovingPlaceholder(
      contentData,
      settledAbsoluteIndex,
    );
    contentData.hasPendingPlaceholder = false;
    contentData.selectedIndex = selectedLocalIndex;
    _dialNormalizingContentIndexSet.add(contentData.contentIndex);
    _dialPlaceholderRebasingContentIndexSet.add(contentData.contentIndex);
    contentData.controller = _createDialController(
      contentData,
      initialAbsolutePickerIndex: targetAbsoluteIndex,
    );
    if (mounted) {
      setState(() {});
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      previousController?.dispose();
      if (!mounted) {
        _dialNormalizingContentIndexSet.remove(contentData.contentIndex);
        _dialPlaceholderRebasingContentIndexSet.remove(contentData.contentIndex);
        return;
      }
      if (contentData.controller?.hasClients != true) {
        _dialNormalizingContentIndexSet.remove(contentData.contentIndex);
        _dialPlaceholderRebasingContentIndexSet.remove(contentData.contentIndex);
        return;
      }
      _dialNormalizingContentIndexSet.remove(contentData.contentIndex);
      _dialPlaceholderRebasingContentIndexSet.remove(contentData.contentIndex);
      _normalizeDialControllerPosition(contentData, targetAbsoluteIndex);
    });
  }

  /// 统一监听拨盘滚动过程；滚动开始时禁用音频，停稳后恢复并提交最终选中结果。
  bool _handleDialScrollNotification(_ContentData contentData, ScrollNotification notification) {
    if (notification.depth != 0) return false;
    if (_dialNormalizingContentIndexSet.contains(contentData.contentIndex)) {
      if (notification is ScrollEndNotification) {
        _updateDialScrollingState(contentData.contentIndex, false);
      }
      return false;
    }
    if (notification is ScrollStartNotification) {
      _cancelDialSelectionDebounce(contentData.contentIndex);
      _updateDialScrollingState(contentData.contentIndex, true);
      return false;
    }
    if (notification is ScrollUpdateNotification || notification is OverscrollNotification) {
      _updateDialScrollingState(contentData.contentIndex, true);
      return false;
    }
    if (notification is ScrollEndNotification) {
      _updateDialScrollingState(contentData.contentIndex, false);
    }
    return false;
  }

  /// 根据当前用户刚修改的槽位，挑选最适合 autoAlign 的目标合法句。
  _ResultData? _findAutoAlignTargetResult(
    _ContentData contentData,
    int selectedOptionIndex,
  ) {
    List<_ResultData> candidateResultList = [];
    for (int i = 0; i < resultList.length; i++) {
      if (resultList[i].answerOptionIndexMap[contentData.contentIndex] == selectedOptionIndex) {
        candidateResultList.add(resultList[i]);
      }
    }
    if (candidateResultList.isEmpty) return null;
    _ResultData bestResult = candidateResultList.first;
    int bestScore = _calculateAutoAlignCompatibilityScore(bestResult, contentData);
    for (int i = 1; i < candidateResultList.length; i++) {
      _ResultData currentResult = candidateResultList[i];
      int currentScore = _calculateAutoAlignCompatibilityScore(currentResult, contentData);
      bool shouldReplace = currentScore > bestScore;
      if (!shouldReplace && currentScore == bestScore && currentDisplayResult?.id != bestResult.id && currentDisplayResult?.id == currentResult.id) {
        shouldReplace = true;
      }
      if (!shouldReplace) continue;
      bestResult = currentResult;
      bestScore = currentScore;
    }
    return bestResult;
  }

  /// 计算某条候选合法句与当前已选槽位的兼容得分；分数越高越应优先保留。
  int _calculateAutoAlignCompatibilityScore(
    _ResultData result,
    _ContentData changedContentData,
  ) {
    int score = 0;
    for (int i = 0; i < contentList.length; i++) {
      _ContentData item = contentList[i];
      if (!item.isBlank) continue;
      if (item.contentIndex == changedContentData.contentIndex) continue;
      int? selectedOptionIndex = item.selectedOption?.index;
      if (selectedOptionIndex == null) continue;
      if (result.answerOptionIndexMap[item.contentIndex] == selectedOptionIndex) {
        score += 1;
      }
    }
    return score;
  }

  /// autoAlign 模式下，把其他空槽自动拨到与当前选项兼容的合法句。
  void _autoAlignSelection(_ContentData contentData) {
    int? selectedOptionIndex = contentData.selectedOption?.index;
    if (selectedOptionIndex == null) return;
    _ResultData? targetResult = _findAutoAlignTargetResult(contentData, selectedOptionIndex);
    if (targetResult == null) return;
    _beginSelectionSync();
    for (int i = 0; i < contentList.length; i++) {
      _ContentData item = contentList[i];
      if (!item.isBlank || item.isAutoFillBlank) continue;
      int? optionIndex = targetResult.answerOptionIndexMap[item.contentIndex];
      if (optionIndex == null) continue;
      _setContentSelectionByOptionIndex(item, optionIndex);
    }
    _syncAutoFillBlankSelections();
  }

  /// 仅当所有手动拨盘都已对齐到合法句后，才回填纯填空槽位。
  void _syncAutoFillBlankSelections() {
    _ResultData? targetResult = _findMatchedResultByManualBlankSelection();
    if (targetResult == null) {
      _clearAutoFillBlankSelections();
      return;
    }
    for (int i = 0; i < contentList.length; i++) {
      _ContentData item = contentList[i];
      if (!item.isBlank || !item.isAutoFillBlank) continue;
      int? optionIndex = targetResult.answerOptionIndexMap[item.contentIndex];
      if (optionIndex == null) continue;
      _setContentSelectionByOptionIndex(item, optionIndex);
    }
  }

  /// 清空当前所有纯填空槽位的自动答案。
  void _clearAutoFillBlankSelections() {
    for (int i = 0; i < contentList.length; i++) {
      _ContentData item = contentList[i];
      if (!item.isBlank || !item.isAutoFillBlank) continue;
      item.selectedIndex = -1;
    }
  }

  /// 只有当所有手动拨盘都已选择且组合精确命中合法句时，才返回目标结果。
  _ResultData? _findMatchedResultByManualBlankSelection() {
    List<_ContentData> manualBlankList = _getManualBlankContentList();
    if (manualBlankList.isEmpty) return null;
    for (int i = 0; i < manualBlankList.length; i++) {
      if (manualBlankList[i].selectedOption == null) {
        return null;
      }
    }
    for (int i = 0; i < resultList.length; i++) {
      bool isMatch = true;
      for (int j = 0; j < manualBlankList.length; j++) {
        int? selectedOptionIndex = manualBlankList[j].selectedOption?.index;
        if (resultList[i].answerOptionIndexMap[manualBlankList[j].contentIndex] != selectedOptionIndex) {
          isMatch = false;
          break;
        }
      }
      if (isMatch) return resultList[i];
    }
    return null;
  }

  /// 标记进入程序化联动阶段，短时间内忽略二次联动触发。
  void _beginSelectionSync() {
    selectionSyncTimer?.cancel();
    isSyncingSelection = true;
    selectionSyncTimer = Timer(const Duration(milliseconds: 260), () {
      isSyncingSelection = false;
    });
  }

  /// 把指定空槽程序化切到目标 option。
  void _setContentSelectionByOptionIndex(_ContentData contentData, int optionIndex) {
    int localIndex = contentData.optionList.indexWhere((item) => item.index == optionIndex);
    if (localIndex < 0) return;
    contentData.selectedIndex = localIndex;
    _animateControllerToLocalIndex(contentData, localIndex);
  }

  /// 把“本地 option 下标”换算成当前滚轮附近的绝对 item 位置并滚过去。
  void _animateControllerToLocalIndex(_ContentData contentData, int localIndex) {
    if (contentData.controller == null) return;
    FixedExtentScrollController controller = contentData.controller!;
    int targetPickerIndex = _getNearestAbsolutePickerIndexByRealPickerIndex(
      contentData,
      _dialLocalIndexToPickerIndex(contentData, localIndex),
      anchorAbsolutePickerIndex: controller.hasClients ? controller.selectedItem : null,
    );
    if (!controller.hasClients) return;
    if (controller.selectedItem == targetPickerIndex) return;
    _updateDialScrollingState(contentData.contentIndex, true);
    unawaited(controller.animateToItem(targetPickerIndex, duration: const Duration(milliseconds: 200), curve: Curves.linear));
  }

  /// 刷新当前命中句、已完成集合、媒资展示结果和冲突空槽。
  void _refreshSelectionState({bool shouldReplayConflictFeedback = false}) {
    String? previousMatchedResultId = currentMatchedResult?.id;
    currentMatchedResult = _findCurrentMatchedResult();
    if (currentMatchedResult != null) {
      bool shouldReplaySuccessFeedback = previousMatchedResultId != currentMatchedResult!.id;
      bool isDisplayChanged = currentDisplayResult?.id != currentMatchedResult!.id;
      if (isDisplayChanged) {
        unawaited(_stopSentenceAudio());
        for (int i = 0; i < resultList.length; i++) {
          resultList[i].isPlaying = false;
        }
      }
      if (matchedResultIdSet.add(currentMatchedResult!.id)) {
        matchedResultOrderIdList.add(currentMatchedResult!.id);
      }
      currentDisplayResult = currentMatchedResult;
      if (shouldReplaySuccessFeedback) {
        unawaited(_runSuccessResultSequence(currentMatchedResult!));
      }
    } else if (previousMatchedResultId != null) {
      unawaited(_stopSentenceAudio());
      unawaited(_stopSentenceVideo());
    }
    for (int i = 0; i < resultList.length; i++) {
      resultList[i].isMatched = matchedResultIdSet.contains(resultList[i].id);
    }
    Set<int> nextConflictContentIndexSet = _buildConflictContentIndexSet();
    _triggerConflictShake(nextConflictContentIndexSet, shouldReplaySameConflict: shouldReplayConflictFeedback);
    conflictContentIndexSet = nextConflictContentIndexSet;
  }

  /// 启动一轮冲突抖动反馈。
  void _startConflictShake(Set<int> targetConflictContentIndexSet) {
    if (targetConflictContentIndexSet.isEmpty) {
      return;
    }
    unawaited(AssetAudioUtils.playErr(isPlay: !isDemo, volume: 0.2));
    _conflictShakeResetTimer?.cancel();
    _shakingConflictContentIndexSet.addAll(targetConflictContentIndexSet);
    if (mounted) {
      setState(() {});
    }
    _conflictShakeResetTimer = Timer(const Duration(milliseconds: 320), () {
      _shakingConflictContentIndexSet.removeAll(targetConflictContentIndexSet);
      if (mounted) {
        setState(() {});
      }
    });
  }

  /// 对冲突拨盘触发抖动反馈；用户重复提交同一组错误时也允许重新触发。
  void _triggerConflictShake(
    Set<int> nextConflictContentIndexSet, {
    bool shouldReplaySameConflict = false,
  }) {
    Set<int> targetConflictContentIndexSet = shouldReplaySameConflict ? nextConflictContentIndexSet : nextConflictContentIndexSet.difference(conflictContentIndexSet);
    if (targetConflictContentIndexSet.isEmpty) {
      return;
    }
    if (shouldReplaySameConflict) {
      _shakingConflictContentIndexSet.removeAll(targetConflictContentIndexSet);
      if (mounted) {
        setState(() {});
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _startConflictShake(targetConflictContentIndexSet);
      });
      return;
    }
    _startConflictShake(targetConflictContentIndexSet);
  }

  /// 预置底部结果项为“隐藏但占位”的已完成态，并在下一帧启动飞入动画。
  void _prepareResultFlyAnimation(_ResultData result, int targetSlotIndex) {
    _finishResultFlyAnimation(revealTarget: true);
    _successHighlightResultId = result.id;
    _animatingResultIdSet.add(result.id);
    _triggerImageScaleAnimation();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _startResultFlyAnimation(result, targetSlotIndex);
    });
  }

  /// 成功飞入结果时，让图片区做一次轻微放大回弹。
  void _triggerImageScaleAnimation() {
    _imageScaleResetTimer?.cancel();
    _isImageScaling = true;
    if (mounted) {
      setState(() {});
    }
    _imageScaleResetTimer = Timer(const Duration(milliseconds: 200), () {
      _isImageScaling = false;
      if (mounted) {
        setState(() {});
      }
    });
  }

  /// 启动从题面骨架飞入到底部结果项的过渡动画。
  void _startResultFlyAnimation(_ResultData result, int targetSlotIndex) {
    Rect? startRect = _getRectInPage(_contentWidgetKey);
    Rect? endRect = _getRectInPage(_getResultSlotKey(targetSlotIndex));
    if (startRect == null || endRect == null) {
      _animatingResultIdSet.remove(result.id);
      _successHighlightResultId = null;
      _completeResultFlyAnimationCompleter();
      if (mounted) setState(() {});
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
    if (mounted) setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_currentFlyAnimationData?.resultId != result.id) return;
      _currentFlyAnimationData = _currentFlyAnimationData?.copyWith(
        isAnimatingToTarget: true,
        isCurrentDisplay: currentDisplayResult?.id == result.id,
      );
      if (mounted) setState(() {});
      _resultFlyTimer?.cancel();
      _resultFlyTimer = Timer(_resultFlyAnimationDuration, () {
        _finishResultFlyAnimation(revealTarget: true);
      });
    });
  }

  /// 结束当前飞入动画，并控制底部目标结果是否立即显示。
  void _finishResultFlyAnimation({required bool revealTarget}) {
    String? currentResultId = _currentFlyAnimationData?.resultId;
    _resultFlyTimer?.cancel();
    _resultFlyTimer = null;
    _currentFlyAnimationData = null;
    _successHighlightResultId = null;
    if (revealTarget && currentResultId != null) {
      _animatingResultIdSet.remove(currentResultId);
    }
    _completeResultFlyAnimationCompleter();
    if (mounted) setState(() {});
  }

  /// 安全结束当前飞入动画等待器；重复调用时直接忽略。
  void _completeResultFlyAnimationCompleter() {
    if (_resultFlyAnimationCompleter?.isCompleted == false) {
      _resultFlyAnimationCompleter?.complete();
    }
    _resultFlyAnimationCompleter = null;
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

  /// 命中新句子后，先滚动到底部目标结果，再执行飞入成功动画，期间统一锁住题面和结果区交互。
  Future<void> _runSuccessResultSequence(_ResultData result) async {
    int? targetSlotIndex = _getMatchedResultOrderIndex(result.id);
    if (targetSlotIndex == null) return;
    _isRunningSuccessResultSequence = true;
    _animatingResultIdSet.add(result.id);
    if (mounted) {
      setState(() {});
    }
    try {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      await _scrollResultItemIntoView(targetSlotIndex);
      if (!mounted) return;
      _completeResultFlyAnimationCompleter();
      _resultFlyAnimationCompleter = Completer<void>();
      _prepareResultFlyAnimation(result, targetSlotIndex);
      unawaited(_playFirstMatchFeedback(result));
      Future<void>? animationFuture = _resultFlyAnimationCompleter?.future;
      if (animationFuture != null) {
        await animationFuture;
      }
    } finally {
      _isRunningSuccessResultSequence = false;
      if (mounted) {
        setState(() {});
      }
    }
  }

  /// 获取某条结果卡片的稳定 key。
  int? _getMatchedResultOrderIndex(String resultId) {
    int orderIndex = matchedResultOrderIdList.indexOf(resultId);
    if (orderIndex < 0) return null;
    return orderIndex;
  }

  /// 按首次答对顺序读取某个槽位上已完成的合法句。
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

  /// 获取某个完成顺序槽位的稳定 key。
  GlobalKey _getResultSlotKey(int slotIndex) {
    return _resultSlotKeyMap[slotIndex] ??= GlobalKey();
  }

  /// 把任意子组件的全局坐标换算到页面级 Stack 内部，供飞入动画使用。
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

  /// 根据当前所有空槽选择，判断是否已经精确命中某条合法句。
  _ResultData? _findCurrentMatchedResult() {
    List<_ContentData> blankList = _getBlankContentList();
    if (blankList.isEmpty) return null;
    for (int i = 0; i < blankList.length; i++) {
      if (blankList[i].selectedOption == null) return null;
    }
    for (int i = 0; i < resultList.length; i++) {
      bool isMatch = true;
      for (int j = 0; j < blankList.length; j++) {
        int? selectedOptionIndex = blankList[j].selectedOption?.index;
        if (resultList[i].answerOptionIndexMap[blankList[j].contentIndex] != selectedOptionIndex) {
          isMatch = false;
          break;
        }
      }
      if (isMatch) return resultList[i];
    }
    return null;
  }

  /// 计算当前应该标红的冲突空槽。
  Set<int> _buildConflictContentIndexSet() {
    List<_ContentData> selectedBlankList = _getSelectedBlankContentList();
    if (selectedBlankList.length < 2) return {};
    List<_ResultData> subset = resultList.where((result) {
      for (int i = 0; i < selectedBlankList.length; i++) {
        int? selectedOptionIndex = selectedBlankList[i].selectedOption?.index;
        if (result.answerOptionIndexMap[selectedBlankList[i].contentIndex] != selectedOptionIndex) {
          return false;
        }
      }
      return true;
    }).toList();
    if (subset.isNotEmpty) return {};
    if (lastChangedContentIndex == null) {
      return selectedBlankList.map((item) => item.contentIndex).toSet();
    }
    int? lastSelectedOptionIndex = _getSelectedOptionIndexByContentIndex(lastChangedContentIndex!);
    if (lastSelectedOptionIndex == null) {
      return selectedBlankList.map((item) => item.contentIndex).toSet();
    }
    List<_ResultData> withLast = resultList.where((result) => result.answerOptionIndexMap[lastChangedContentIndex!] == lastSelectedOptionIndex).toList();
    Set<int> resp = {};
    for (int i = 0; i < selectedBlankList.length; i++) {
      if (selectedBlankList[i].contentIndex == lastChangedContentIndex) {
        continue;
      }
      int? selectedOptionIndex = selectedBlankList[i].selectedOption?.index;
      bool isCompatible = withLast.any((result) => result.answerOptionIndexMap[selectedBlankList[i].contentIndex] == selectedOptionIndex);
      if (!isCompatible) {
        resp.add(selectedBlankList[i].contentIndex);
      }
    }
    return resp;
  }

  /// 读取某个视觉空槽当前选中的 option 全局 index。
  int? _getSelectedOptionIndexByContentIndex(int contentIndex) {
    for (int i = 0; i < contentList.length; i++) {
      if (contentList[i].contentIndex != contentIndex) continue;
      return contentList[i].selectedOption?.index;
    }
    return null;
  }

  /// 获取当前题面里的全部空槽。
  List<_ContentData> _getBlankContentList() {
    List<_ContentData> resp = [];
    for (int i = 0; i < contentList.length; i++) {
      if (contentList[i].isBlank) {
        resp.add(contentList[i]);
      }
    }
    return resp;
  }

  /// 获取当前题面里需要用户手动拨动的空槽。
  List<_ContentData> _getManualBlankContentList() {
    List<_ContentData> resp = [];
    for (int i = 0; i < contentList.length; i++) {
      if (!contentList[i].isBlank || contentList[i].isAutoFillBlank) continue;
      resp.add(contentList[i]);
    }
    return resp;
  }

  /// 获取当前已经有选中值的空槽。
  List<_ContentData> _getSelectedBlankContentList() {
    List<_ContentData> resp = [];
    for (int i = 0; i < contentList.length; i++) {
      if (!contentList[i].isBlank) continue;
      if (contentList[i].selectedOption == null) continue;
      resp.add(contentList[i]);
    }
    return resp;
  }

  /// 是否已经完成所有合法句的收集。
  bool get isAllMatched => resultList.isNotEmpty && matchedResultIdSet.length >= resultList.length;

  /// 当前上方展示的成功句是否允许播放。
  bool get canPlayCurrentSentence =>
      currentMatchedResult != null && currentDisplayResult != null && currentMatchedResult?.id == currentDisplayResult?.id && quizModelConfig?.isStemAudioPermitted != false;

  /// 当前是否仍有拨盘处于滚动中。
  bool get isDialScrolling => _dialScrollingContentIndexSet.isNotEmpty;

  /// 当前是否需要锁住题面滚动、拨盘和底部结果区滚动。
  bool get _shouldLockSentenceInteraction => _isRunningSuccessResultSequence;

  /// 首次拼出某条合法句时，先播放 bingo，再自动播放整句音频。
  Future<void> _playFirstMatchFeedback(_ResultData result) async {
    successFeedbackVersion += 1;
    int currentVersion = successFeedbackVersion;
    isPlayingBingoFeedback = true;
    if (mounted) setState(() {});
    try {
      await AssetAudioUtils.playBingo(isPlay: !isDemo);
      isPlayingBingoFeedback = false;
      if (mounted) setState(() {});
      if (!mounted) return;
      if (currentVersion != successFeedbackVersion) return;
      if (currentDisplayResult?.id != result.id) return;

      logStep.trigger = QuizLogTrigger.swipe;
      logStep.endTime = DateTime.now();
      logStep.details = QuizLogStepDetails(
        target: result.text ?? '',
        match: result.text ?? '',
      );
      logModel.steps.add(logStep.copyWith());
      if (mounted) widget.listener?.onStep?.call(logModel);
      logStep.startTime = DateTime.now();

      if (isAllMatched) {
        // 全部完成
        logModel.endTime = DateTime.now();
        widget.listener?.onLogMidwayReport?.call(logModel);
      }
      if (quizModelConfig?.isStemAudioPermitted == false) return;
      await _playSentenceAudio(result, forcePlay: true);
    } finally {
      isPlayingBingoFeedback = false;
      if (mounted) setState(() {});
    }
  }

  /// 响应上下按钮，让拨盘按当前滚动方向前进或后退一格。
  void _stepDial(_ContentData contentData, int delta) {
    if (_shouldLockSentenceInteraction) return;
    if (contentData.optionList.isEmpty || contentData.controller == null) {
      return;
    }
    FixedExtentScrollController controller = contentData.controller!;
    _cancelDialSelectionDebounce(contentData.contentIndex);
    _updateDialScrollingState(contentData.contentIndex, true);
    int currentAbsoluteIndex = controller.hasClients ? controller.selectedItem : _getDialInitialAbsolutePickerIndex(contentData, contentData.selectedIndex);
    int targetAbsoluteIndex = currentAbsoluteIndex + delta;
    unawaited(controller.animateToItem(targetAbsoluteIndex, duration: const Duration(milliseconds: 200), curve: Curves.linear));
  }

  /// 播放当前上方展示句的整句音频。
  void playCurrentSentenceAudio() async {
    if (!mounted) return;
    if (isDialScrolling) return;
    if (!canPlayCurrentSentence) return;
    if (isDemo) return;
    successFeedbackVersion += 1;
    _ResultData? result = currentDisplayResult;
    if (result == null) return;
    await _playSentenceAudio(result);
  }

  /// 播放指定结果句的整句音频；自动播放时可跳过当前可点击态校验。
  Future<void> _playSentenceAudio(_ResultData result, {bool forcePlay = false}) async {
    if (!mounted) return;
    if (isDemo) return;
    if (!forcePlay) {
      if (isDialScrolling) return;
      if (!canPlayCurrentSentence) return;
      if (currentDisplayResult?.id != result.id) return;
    }
    String audioPath = result.stem?.audioFileUrl ?? result.stem?.audioUrl ?? '';
    if (audioPath.isEmpty) return;
    final playSpeed = QuizPlayConfig.of(context).playSpeed;
    _clearSentenceHighlight();
    await _stopSentenceVideo();
    await audioPlayerEx.stop();
    result.isPlaying = true;
    if (mounted) setState(() {});
    try {
      await audioPlayerEx.playFileOrNetSync(
        filePath: result.stem?.audioFileUrl,
        url: result.stem?.audioUrl,
        playbackRate: playSpeed,
      );
    } catch (_) {
    } finally {
      result.isPlaying = false;
      _clearSentenceHighlight();
      if (mounted) setState(() {});
    }
  }

  /// 根据当前播放进度更新当前展示句的 token 高亮状态。
  void _updateSentenceHighlight(Duration duration) {
    _ResultData? result = currentDisplayResult;
    if (result == null) return;
    List<AssBlankSubtitle> assList = result.assList;
    if (assList.isEmpty) return;
    int mill = duration.inMilliseconds;
    for (int i = 0; i < assList.length; i++) {
      if (mill >= assList[i].startTime && mill <= assList[i].endTime) {
        assList[i].isRead = true;
      } else {
        assList[i].isRead = false;
      }
    }
    if (mounted) setState(() {});
  }

  /// 清空所有结果句的播放高亮状态。
  void _clearSentenceHighlight() {
    for (int i = 0; i < resultList.length; i++) {
      resultList[i].isPlaying = false;
      for (int j = 0; j < resultList[i].assList.length; j++) {
        resultList[i].assList[j].isRead = false;
      }
    }
  }

  /// 停止当前句子音频播放，并清空高亮。
  Future<void> _stopSentenceAudio() async {
    _clearSentenceHighlight();
    await audioPlayerEx.stop();
    if (mounted) setState(() {});
  }

  /// 停止当前句子视频播放，并清空播放态。
  Future<void> _stopSentenceVideo() async {
    List<Future<void>> stopVideoTasks = [];
    for (int i = 0; i < resultList.length; i++) {
      resultList[i].isPlaying = false;
      Future<void>? task = resultList[i].videoController?.stopAndReset();
      if (task != null) {
        stopVideoTasks.add(task);
      }
    }
    if (stopVideoTasks.isNotEmpty) {
      await Future.wait(stopVideoTasks);
    }
    if (mounted) setState(() {});
  }

  /// 获取当前展示句在指定 token 下标上的高亮状态。
  bool _isCurrentDisplayTokenRead(int contentIndex) {
    _ResultData? result = currentDisplayResult;
    if (result == null) return false;
    if (contentIndex < 0 || contentIndex >= result.assList.length) return false;
    return result.assList[contentIndex].isRead;
  }

  /// 获取当前展示句在指定空槽上的正确答案 option 全局下标。
  int? _getCurrentDisplayBlankOptionIndex(int contentIndex) {
    _ResultData? result = currentDisplayResult;
    if (result == null) return null;
    return result.answerOptionIndexMap[contentIndex];
  }

  /// 读取当前槽位在“已选择但非成败态”下应显示的业务边框色。
  Color _getSlotActiveBorderColor(
    _ContentData data,
    Color fallbackColor, {
    required bool hasValue,
  }) {
    if (!hasValue) return fallbackColor;
    return ColorUtils.parseColor(data.slot?.color)?.withValues(alpha: 0.6) ?? fallbackColor;
  }

  /// 当前 token 是否处于首次命中后的临时绿色边框反馈阶段。
  bool _shouldShowSuccessBorder(_ContentData data) {
    if (_successHighlightResultId == null) return false;
    if (currentMatchedResult?.id != _successHighlightResultId) return false;
    if (!data.isBlank) return true;
    if (conflictContentIndexSet.contains(data.contentIndex)) return false;
    return currentMatchedResult?.answerOptionIndexMap[data.contentIndex] == data.selectedOption?.index;
  }

  /// 当前 token 是否处于成功动画期间的临时绿色文字反馈阶段。
  bool _shouldShowSuccessText(_ContentData data) {
    return _shouldShowSuccessBorder(data);
  }

  /// 构建句子后的播放按钮；只有成功拨出至少一条句子后才可点击。
  Widget _buildSentencePlayButton() {
    bool canPlay = canPlayCurrentSentence && !isDialScrolling && !_shouldLockSentenceInteraction;
    return Opacity(
      opacity: canPlay ? 1 : 0.5,
      child: IgnorePointer(
        ignoring: !canPlay,
        child: PlayIconButton(
          playing: currentDisplayResult?.isPlaying ?? false,
          testId: '${testType}_play_audio_button',
          testLabel: currentDisplayResult?.stem?.text ?? '',
          onTap: () {
            playCurrentSentenceAudio();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (contentList.isEmpty || resultList.isEmpty) {
      return const SizedBox.shrink();
    }

    /// 当前题干是否配置为音频展示模式。
    bool isStemAudioDisplay = quizModelConfig?.stemIsAudio == true;
    bool isStemVideoDisplay = quizModelConfig?.stemIsVideo == true || quizModelConfig?.stemIsVideoText == true;
    bool isStemImageDisplay = quizModelConfig?.stemIsImage == true || quizModelConfig?.isImageText == true;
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
                  child: Column(
                    mainAxisAlignment: isStemVideoDisplay || isStemImageDisplay || isStemAudioDisplay ? MainAxisAlignment.spaceEvenly : MainAxisAlignment.center,
                    children: [
                      _buildImageWidget(),
                      _buildContentWidget(),
                    ],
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

  /// 中间媒资展示区；已成功后保持上一条命中的媒资，直到下一次成功。
  Widget _buildImageWidget() {
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
    QuizModelStems? currentStem = currentDisplayResult?.stem;
    bool hasConflict = conflictContentIndexSet.isNotEmpty;

    /// 当前题干是否配置为音频展示模式。
    bool isStemAudioDisplay = quizModelConfig?.stemIsAudio == true;
    bool isStemVideoDisplay = quizModelConfig?.stemIsVideo == true || quizModelConfig?.stemIsVideoText == true;
    bool isStemImageDisplay = quizModelConfig?.stemIsImage == true || quizModelConfig?.isImageText == true;

    if (!isStemAudioDisplay && !isStemImageDisplay && !isStemVideoDisplay) {
      return const SizedBox.shrink();
    }
    Widget mediaWidget = Container(
      width: 340.wMin,
      height: 340.wMin,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20.wMin),
        color: quizPlayStyle.cSurfaceLayerBase2,
        border: Border.all(
          color: quizPlayStyle.cBorderDefault,
          width: 1.wMin,
        ),
      ),
      child: Text(
        hasConflict ? "未形成匹配句" : "待拨出匹配句",
        style: TextStyle(
          fontSize: 28.wMin,
          color: hasConflict ? quizPlayStyle.cFeedbackErrorText : quizPlayStyle.cTextTertiary,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
    if (currentStem != null) {
      if (isStemVideoDisplay) {
        String videoPath = currentStem.video?.videoFileUrl ?? currentStem.video?.videoUrl ?? '';
        mediaWidget = IgnorePointer(
          ignoring: isPlayingBingoFeedback,
          child: TipsVideoWidget(
            key: ValueKey('${currentDisplayResult?.id}_${currentStem.video?.videoFileUrl ?? currentStem.video?.videoUrl ?? ''}_${currentStem.video?.startSeconds}_${currentStem.video?.endSeconds}'),
            width: 340.wMin,
            height: 340.wMin,
            controller: currentDisplayResult?.videoController,
            posterPath: currentStem.imageUrl ?? '',
            videoPath: videoPath,
            // 这个题型的视频只能由用户手动点击触发，禁止自动播放。
            autoPlayOnce: false,
            borderRadius: 20.wMin,
            glossList: currentStem.gloss,
            startSeconds: currentStem.video?.startSeconds,
            endSeconds: currentStem.video?.endSeconds,
            lines: currentStem.video?.lines,
            ass: currentStem.video?.ass,
            translateAss: currentStem.video?.chineseTranslateAss,
            centerPlayTestId: '${testType}_play_audio_button',
            centerPlayTestLabel: currentStem.text ?? '',
            overlayPlayTestId: '${testType}_play_audio_button',
            overlayPlayTestLabel: currentStem.text ?? '',
            glossTestId: '${testType}_gloss_button',
            glossTestLabel: '释义',
            glossCloseTestId: '${testType}_close_button',
            glossCloseTestLabel: '关闭',
            onWillPlay: () async {
              successFeedbackVersion += 1;
              await _stopSentenceAudio();
            },
          ),
        );
      } else if (isStemAudioDisplay) {
        bool canPlay = canPlayCurrentSentence && !isDialScrolling;
        mediaWidget = Opacity(
          opacity: canPlay ? 1 : 0.5,
          child: IgnorePointer(
            ignoring: !canPlay,
            child: TrumpetWidget(
              width: 340.wMin,
              height: 340.wMin,
              borderLight: true,
              borderRadius: 20.wMin,
              playing: currentDisplayResult?.isPlaying ?? false,
              scale: 1.01,
              onTap: () {
                playCurrentSentenceAudio();
              },
            ),
          ),
        );
      } else if (isStemImageDisplay) {
        mediaWidget = TipsImageWidget(
          path: currentStem.imageUrl ?? '',
          filePath: currentStem.imageFileUrl,
          glossList: currentStem.gloss,
          width: 340.wMin,
          height: 340.wMin,
          borderRadius: 20.wMin,
          showTrumpet: false,
          playing: false,
          glossTestId: '${testType}_gloss_button',
          glossTestLabel: '释义',
          glossCloseTestId: '${testType}_close_button',
          glossCloseTestLabel: '关闭',
        );
      }
    }

    if (currentStem == null && hasConflict) {
      mediaWidget = DottedBorder(
        radius: Radius.circular(20.wMin),
        borderType: BorderType.RRect,
        color: quizPlayStyle.cBorderDefault,
        dashPattern: [8.wMin, 5.wMin],
        strokeWidth: 1.5.wMin,
        padding: EdgeInsets.zero,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20.wMin),
          child: mediaWidget,
        ),
      );
    }
    return AnimatedScale(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      scale: _isImageScaling ? 1.04 : 1,
      child: mediaWidget,
    );
  }

  /// 题面骨架展示区。
  Widget _buildContentWidget() {
    List<_ContentRenderGroup> renderGroupList = _buildContentRenderGroupList();
    List<Widget> contentChildren = List.generate(renderGroupList.length, (index) {
      _ContentRenderGroup group = renderGroupList[index];
      if (group.items.length == 1) {
        _ContentData data = group.items.first;
        if (!data.isBlank) {
          return _buildFixedContentWidget(data);
        }
        if (data.isAutoFillBlank) {
          return _buildAutoFillBlankWidget(data);
        }
        return _buildDialWidget(data);
      }
      return _buildMergedFixedContentWidget(group);
    });
    bool hasSlotTitle = renderGroupList.any((group) => _getRenderGroupTitleTexts(group).isNotEmpty);
    List<Widget> titleChildren = List.generate(renderGroupList.length, (index) {
      return _buildContentTitleItemWidgetByGroup(renderGroupList[index]);
    });
    if (quizModelConfig?.isStemAudioPermitted == true) {
      contentChildren.add(Padding(
        padding: EdgeInsets.only(left: 16.wMin),
        child: _buildSentencePlayButton(),
      ));
    }

    return IgnorePointer(
      ignoring: _shouldLockSentenceInteraction,
      child: AnimatedContainer(
        key: _contentWidgetKey,
        duration: const Duration(milliseconds: 180),
        child: SingleChildScrollView(
          padding: EdgeInsets.all(16.wMin),
          scrollDirection: Axis.horizontal,
          physics: _shouldLockSentenceInteraction ? const NeverScrollableScrollPhysics() : null,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (hasSlotTitle)
                Row(
                  spacing: 10.wMin,
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: titleChildren,
                ),
              if (hasSlotTitle) SizedBox(height: 8.wMin),
              Row(
                spacing: 10.wMin,
                mainAxisSize: MainAxisSize.min,
                children: contentChildren,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 把相邻且属于同一 `slot` 的固定词合并为一个展示分组，避免多词槽位被拆开渲染。
  List<_ContentRenderGroup> _buildContentRenderGroupList() {
    List<_ContentRenderGroup> resp = [];
    for (int i = 0; i < contentList.length; i++) {
      _ContentData current = contentList[i];
      if (resp.isEmpty) {
        resp.add(_ContentRenderGroup(items: [current]));
        continue;
      }
      _ContentRenderGroup previousGroup = resp.last;
      _ContentData previousItem = previousGroup.items.last;
      bool canMerge = !previousItem.isBlank && !current.isBlank && previousItem.slot != null && identical(previousItem.slot, current.slot);
      if (canMerge) {
        previousGroup.items.add(current);
        continue;
      }
      resp.add(_ContentRenderGroup(items: [current]));
    }
    return resp;
  }

  /// 获取合并分组在标题区需要显示的文案。
  List<String> _getRenderGroupTitleTexts(_ContentRenderGroup group) {
    if (group.items.isEmpty) return [];
    return _getBlankSlotTitleTexts(group.items.first);
  }

  /// 构建合并固定词的分段高亮文本，让 ASS 播放高亮回到词级别。
  InlineSpan _buildMergedFixedContentTextSpan(_ContentRenderGroup group) {
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
    List<InlineSpan> children = [];
    for (int i = 0; i < group.items.length; i++) {
      _ContentData item = group.items[i];
      String currentText = item.text?.trim() ?? '';
      if (currentText.isEmpty) continue;
      if (children.isNotEmpty) {
        bool shouldInsertSpace = item.ass?.leftSpace.isNotEmpty == true || group.items[i - 1].ass?.rightSpace.isNotEmpty == true;
        if (shouldInsertSpace) {
          children.add(WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: SizedBox(width: 20.wMin),
          ));
        }
      }
      bool isRead = _isCurrentDisplayTokenRead(item.contentIndex);
      bool shouldShowSuccessText = _shouldShowSuccessText(item);
      children.add(TextSpan(
        text: currentText,
        style: TextStyle(
          fontSize: 48.wMin,
          color: isRead
              ? quizPlayStyle.cTextBrand
              : shouldShowSuccessText
                  ? quizPlayStyle.cSurfaceSuccess
                  : quizPlayStyle.cTextPrimary,
          fontWeight: FontWeight.w600,
          fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily ?? "",
        ),
      ));
    }
    return TextSpan(children: children);
  }

  /// 判断合并分组是否处于临时成功绿边反馈阶段。
  bool _shouldShowSuccessBorderForGroup(_ContentRenderGroup group) {
    return group.items.any(_shouldShowSuccessBorder);
  }

  /// 获取合并固定词分组的最小内容宽度。
  double _getMergedFixedContentWidth(_ContentRenderGroup group) {
    double totalWidth = 0;
    bool hasVisibleText = false;
    for (int i = 0; i < group.items.length; i++) {
      _ContentData item = group.items[i];
      String currentText = item.text?.trim() ?? '';
      if (currentText.isEmpty) continue;
      if (hasVisibleText) {
        bool shouldInsertSpace = item.ass?.leftSpace.isNotEmpty == true || group.items[i - 1].ass?.rightSpace.isNotEmpty == true;
        if (shouldInsertSpace) {
          totalWidth += 20.wMin;
        }
      }
      totalWidth += _measureContentTextWidth(
        currentText,
        style: TextStyle(
          fontSize: 48.wMin,
          fontWeight: FontWeight.w600,
          fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily ?? "",
        ),
      );
      hasVisibleText = true;
    }
    if (!hasVisibleText) return 100.wMin;
    return max(_getDialItemExtent(), totalWidth).toDouble();
  }

  /// 获取合并分组在标题与内容统一后的展示宽度。
  double _getRenderGroupItemWidth(_ContentRenderGroup group) {
    if (group.items.isEmpty) return 0;
    if (group.items.length == 1) {
      return _getRenderedContentItemWidth(group.items.first);
    }
    double titleWidth = _getSlotTitleWidth(group.items.first);
    return max(_getMergedFixedContentWidth(group), titleWidth).toDouble() + 40.wMin;
  }

  /// 构建合并分组在标题行里的占位。
  Widget _buildContentTitleItemWidgetByGroup(_ContentRenderGroup group) {
    List<String> titleTexts = _getRenderGroupTitleTexts(group);
    return Container(
      width: _getRenderGroupItemWidth(group),
      alignment: Alignment.bottomCenter,
      child: titleTexts.isEmpty ? null : _buildBlankSlotTitleWidget(titleTexts),
    );
  }

  /// 渲染多词合并后的固定词槽位。
  Widget _buildMergedFixedContentWidget(_ContentRenderGroup group) {
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
    Color defaultFixedBorderColor = ColorUtils.parseColor(group.items.first.slot?.color)?.withValues(alpha: 0.6) ?? quizPlayStyle.cBorderDefault;
    Color fixedBorderColor = _shouldShowSuccessBorderForGroup(group) ? quizPlayStyle.cSurfaceSuccess.withValues(alpha: 0.4) : defaultFixedBorderColor;
    return Container(
      alignment: Alignment.center,
      height: 324.wMin,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 100),
        width: _getRenderGroupItemWidth(group),
        height: _getDialItemExtent(),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18.wMin),
          border: Border.all(color: fixedBorderColor, width: 1.wMin),
        ),
        child: Text.rich(
          _buildMergedFixedContentTextSpan(group),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  /// 渲染固定词 token，并在播放过程中按时间轴高亮。
  Widget _buildFixedContentWidget(_ContentData data) {
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
    bool isRead = _isCurrentDisplayTokenRead(data.contentIndex);
    double itemWidth = _getRenderedContentItemWidth(data);
    bool shouldShowSuccessText = _shouldShowSuccessText(data);
    Color defaultFixedBorderColor = ColorUtils.parseColor(data.slot?.color)?.withValues(alpha: 0.6) ?? quizPlayStyle.cBorderDefault;
    Color fixedBorderColor = _shouldShowSuccessBorder(data) ? quizPlayStyle.cSurfaceSuccess.withValues(alpha: 0.4) : defaultFixedBorderColor;
    return Container(
      alignment: Alignment.center,
      height: 324.wMin,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 100),
        width: itemWidth,
        height: _getDialItemExtent(),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18.wMin),
          border: Border.all(color: fixedBorderColor, width: 1.wMin),
        ),
        child: Text(
          data.text ?? '',
          style: TextStyle(
            fontSize: 48.wMin,
            color: isRead
                ? quizPlayStyle.cTextBrand
                : shouldShowSuccessText
                    ? quizPlayStyle.cSurfaceSuccess
                    : quizPlayStyle.cTextPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  /// 渲染自动补全的纯填空槽位。
  Widget _buildAutoFillBlankWidget(_ContentData data) {
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
    double itemWidth = _getContentItemWidth(data);

    /// 当前纯填空位是否冲突。
    bool isConflicted = conflictContentIndexSet.contains(data.contentIndex);

    /// 当前纯填空位是否需要显示临时成功绿边。
    bool shouldShowSuccessBorder = _shouldShowSuccessBorder(data);

    /// 当前纯填空位是否需要显示临时成功绿字。
    bool shouldShowSuccessText = _shouldShowSuccessText(data);

    /// 当前纯填空位是否正处于音频播放高亮时段。
    bool isRead = _isCurrentDisplayTokenRead(data.contentIndex);

    /// 当前展示句在这个空槽上的正确答案 option 全局下标。
    int? currentDisplayBlankOptionIndex = _getCurrentDisplayBlankOptionIndex(data.contentIndex);

    /// 当前纯填空位是否需要显示播放高亮。
    bool shouldHighlightBlank = isRead && data.selectedOption?.index == currentDisplayBlankOptionIndex;

    /// 纯填空位边框颜色。
    Color blankBorderColor = _getSlotActiveBorderColor(
      data,
      quizPlayStyle.cBorderSubtle,
      hasValue: data.selectedOption != null,
    );

    /// 纯填空位背景颜色。
    Color blankBackgroundColor = quizPlayStyle.cSurfaceLayerElevated.withValues(alpha: 0.08);

    if (isConflicted) {
      blankBorderColor = quizPlayStyle.cSurfaceError.withValues(alpha: 0.4);
      blankBackgroundColor = quizPlayStyle.cSurfaceError.withValues(alpha: 0.1);
    } else if (shouldShowSuccessBorder) {
      blankBorderColor = quizPlayStyle.cSurfaceSuccess.withValues(alpha: 0.4);
      blankBackgroundColor = quizPlayStyle.cSurfaceSuccess.withValues(alpha: 0.1);
    }

    Widget blankBody = AnimatedContainer(
      duration: const Duration(milliseconds: 100),
      // margin: EdgeInsets.only(left: data.ass?.leftSpace.isNotEmpty == true ? 16.wMin : 0),
      width: itemWidth,
      height: _getDialItemExtent(),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16.wMin),
        color: blankBackgroundColor,
        border: Border.all(width: 1.wMin, color: blankBorderColor),
      ),
      child: Center(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 100),
          width: double.infinity,
          height: double.infinity,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16.wMin),
          ),
          child: ClipRect(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              layoutBuilder: (currentChild, previousChildren) {
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    ...previousChildren,
                    if (currentChild != null) currentChild,
                  ],
                );
              },
              transitionBuilder: (child, animation) {
                return AnimatedBuilder(
                  animation: animation,
                  child: child,
                  builder: (context, child) {
                    bool isLeaving = animation.status == AnimationStatus.reverse;
                    double offsetY = isLeaving ? (1 - animation.value) * 1.1 : (animation.value - 1) * 1.1;
                    return FractionalTranslation(
                      translation: Offset(0, offsetY),
                      child: child,
                    );
                  },
                );
              },
              child: data.selectedOption == null
                  ? SizedBox(
                      key: ValueKey('auto_fill_blank_empty_${data.contentIndex}'),
                    )
                  : Text(
                      key: ValueKey(
                        'auto_fill_blank_${data.contentIndex}_${data.selectedOption?.index}',
                      ),
                      data.selectedOption?.text ?? '',
                      style: TextStyle(
                        fontSize: 48.wMin,
                        color: shouldHighlightBlank
                            ? quizPlayStyle.cTextBrand
                            : shouldShowSuccessText
                                ? quizPlayStyle.cSurfaceSuccess
                                : quizPlayStyle.cTextPrimary,
                        fontWeight: FontWeight.w600,
                        fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily ?? "",
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
    return Container(
      height: 324.wMin,
      alignment: Alignment.center,
      child: ErrShakeWidget(
        shake: _shakingConflictContentIndexSet.contains(data.contentIndex),
        shakeOffset: 5,
        scaleOneTime: false,
        shakeCount: 3,
        showAnimation: true,
        shakeDuration: const Duration(milliseconds: 300),
        scale: false,
        child: blankBody,
      ),
    );
  }

  /// 拨盘
  Widget _buildDialWidget(_ContentData data) {
    if (data.optionList.isEmpty || data.controller == null) {
      return SizedBox.shrink();
    }
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
    double dialItemExtent = _getDialItemExtent();
    int loopingChildCount = _getDialLoopingChildCount(data);
    int previewSelectedIndex = _getDialPreviewLocalIndex(data);
    double itemWidth = _getContentItemWidth(data);
    double pickerWidth = (itemWidth - 40.wMin).clamp(_getOptionWidth(data.optionList), double.infinity).toDouble();
    _OptionData? previewSelectedOption = previewSelectedIndex >= 0 && previewSelectedIndex < data.optionList.length ? data.optionList[previewSelectedIndex] : null;

    /// 当前拨盘是否冲突。
    bool isConflicted = conflictContentIndexSet.contains(data.contentIndex);

    /// 当前拨盘是否属于当前命中的合法句。
    bool isSuccess = currentMatchedResult != null && !isConflicted && currentMatchedResult!.answerOptionIndexMap[data.contentIndex] == data.selectedOption?.index;

    /// 当前拨盘是否需要显示临时成功绿边。
    bool shouldShowSuccessBorder = _shouldShowSuccessBorder(data);

    /// 当前拨盘对应的词是否正在播放高亮。
    bool isRead = _isCurrentDisplayTokenRead(data.contentIndex);

    /// 当前展示句在这个空槽上的正确答案 option 全局下标。
    int? currentDisplayBlankOptionIndex = _getCurrentDisplayBlankOptionIndex(data.contentIndex);

    /// 当前拨盘中间选中框是否需要按播放进度高亮。
    bool shouldHighlightDialOverlay = isRead && previewSelectedOption?.index == currentDisplayBlankOptionIndex;

    /// 拨盘中间选中框边框颜色。
    Color dialOverlayBorderColor = _getSlotActiveBorderColor(
      data,
      quizPlayStyle.cBorderSubtle,
      hasValue: previewSelectedOption != null,
    );

    /// 拨盘中间选中框背景颜色。
    Color dialOverlayBackgroundColor = quizPlayStyle.cSurfaceLayerElevated.withValues(alpha: 0.04);

    /// 拨盘外层边框颜色。
    Color dialOuterBorderColor = quizPlayStyle.cBorderThin;

    if (isConflicted) {
      dialOuterBorderColor = quizPlayStyle.cSurfaceError.withValues(alpha: 0.4);
    } else if (shouldShowSuccessBorder) {
      dialOverlayBorderColor = quizPlayStyle.cSurfaceSuccess.withValues(alpha: 0.4);
      dialOverlayBackgroundColor = quizPlayStyle.cSurfaceSuccess.withValues(alpha: 0.1);
    }
    Widget dialBody = KeyedSubtree(
      key: data.dialBodyKey,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 100),
        // margin: EdgeInsets.only(left: data.ass?.leftSpace.isNotEmpty == true ? 16.wMin : 0),
        width: itemWidth,
        padding: EdgeInsets.symmetric(horizontal: 20.wMin),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24.wMin),
          border: Border.all(width: 1.wMin, color: dialOuterBorderColor),
          color: quizPlayStyle.cSurfaceLayerBase,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildDialIconWidget(
              image: "assets/images/icon_arrow_up.png",
              testId: '${testType}_dial_up_button_${data.contentIndex}',
              onTap: () {
                _stepDial(data, -1);
              },
            ),
            SizedBox(
              height: 200.wMin,
              width: pickerWidth,
              child: NotificationListener<ScrollNotification>(
                onNotification: (notification) {
                  return _handleDialScrollNotification(data, notification);
                },
                child: CupertinoPicker.builder(
                  key: ValueKey(
                    'dial_picker_${data.contentIndex}_${data.hasPendingPlaceholder}',
                  ),
                  scrollController: data.controller!,
                  itemExtent: dialItemExtent,
                  diameterRatio: 20,
                  squeeze: 1,
                  useMagnifier: false,
                  magnification: 1,
                  backgroundColor: Colors.transparent,
                  selectionOverlay: AnimatedContainer(
                    duration: const Duration(milliseconds: 100),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16.wMin),
                      color: dialOverlayBackgroundColor,
                      border: Border.all(width: 1.wMin, color: dialOverlayBorderColor),
                    ),
                  ),
                  onSelectedItemChanged: (index) {
                    if (_dialNormalizingContentIndexSet.contains(data.contentIndex) || _dialPlaceholderRebasingContentIndexSet.contains(data.contentIndex)) {
                      return;
                    }
                    _scheduleDialSelectionCommit(data, index);
                    if (mounted) {
                      setState(() {});
                    }
                  },
                  childCount: loopingChildCount,
                  itemBuilder: (context, index) {
                    if (_isDialPlaceholderAbsoluteIndex(data, index)) {
                      return Center(
                        child: Container(
                          width: double.infinity,
                          height: double.infinity,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16.wMin),
                          ),
                        ),
                      );
                    }
                    int optionIndex = _pickerIndexToDialLocalIndex(
                      data,
                      _absolutePickerIndexToRealPickerIndex(data, index),
                    );
                    String? text = data.optionList[optionIndex].text;
                    if (text == null) {
                      return const SizedBox.shrink();
                    }
                    bool shouldHighlightCurrentItem = shouldHighlightDialOverlay && optionIndex == previewSelectedIndex && data.optionList[optionIndex].index == currentDisplayBlankOptionIndex;
                    bool isSelectedSuccessItem = isSuccess && optionIndex == data.selectedIndex;
                    return AnimatedBuilder(
                      animation: data.controller!,
                      builder: (context, child) {
                        double currentPickerIndex = _dialLocalIndexToPickerIndex(data, data.selectedIndex).toDouble();
                        if (data.controller!.hasClients) {
                          currentPickerIndex = data.controller!.offset / dialItemExtent;
                        } else {
                          currentPickerIndex = _getDialInitialAbsolutePickerIndex(data, data.selectedIndex).toDouble();
                        }
                        double itemDistance = (index - currentPickerIndex).abs();
                        double shrinkProgress = itemDistance.clamp(0.0, 1.0).toDouble();
                        double fontSize = 48.wMin - ((48.wMin - 28.wMin) * shrinkProgress);
                        bool shouldShowSuccessText = _shouldShowSuccessText(data);
                        return Center(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 100),
                            width: double.infinity,
                            height: double.infinity,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16.wMin),
                            ),
                            child: Text(
                              data.optionList[optionIndex].text ?? '',
                              style: TextStyle(
                                fontSize: fontSize,
                                color: shouldHighlightCurrentItem
                                    ? quizPlayStyle.cTextBrand
                                    : isSelectedSuccessItem && shouldShowSuccessText
                                        ? quizPlayStyle.cSurfaceSuccess
                                        : quizPlayStyle.cTextPrimary,
                                fontWeight: FontWeight.w600,
                                fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily ?? "",
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ),
            _buildDialIconWidget(
              image: "assets/images/icon_arrow_down.png",
              testId: '${testType}_dial_down_button_${data.contentIndex}',
              onTap: () {
                _stepDial(data, 1);
              },
            ),
          ],
        ),
      ),
    );
    return IgnorePointer(
      ignoring: _shouldLockSentenceInteraction,
      child: Container(
        alignment: Alignment.center,
        child: ErrShakeWidget(
          shake: _shakingConflictContentIndexSet.contains(data.contentIndex),
          shakeOffset: 5,
          scaleOneTime: false,
          shakeCount: 3,
          showAnimation: true,
          shakeDuration: const Duration(milliseconds: 300),
          scale: false,
          child: dialBody,
        ),
      ),
    );
  }

  /// 获取选项最宽的文字宽度
  double _getOptionWidth(List<_OptionData> options) {
    if (options.isEmpty) return 80.wMin;
    double maxWidth = 0;
    for (int i = 0; i < options.length; i++) {
      String text = options[i].text ?? '';
      if (text.isEmpty) continue;
      maxWidth = max(
          maxWidth,
          _measureContentTextWidth(
            text,
            style: TextStyle(
              fontSize: 48.wMin,
              fontWeight: FontWeight.w600,
              fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily ?? "",
            ),
          ));
    }
    return ((maxWidth + 16.wMin).clamp(80.wMin, double.infinity)).toDouble();
  }

  /// 获取当前空槽用于展示的标题文案。
  List<String> _getBlankSlotTitleTexts(_ContentData data) {
    if (!data.hasStemSlots) return [];
    if (data.isBlank && !data.isAutoFillBlank && data.selectedOption == null) return ['待拨'];
    if (data.slot == null) return ['固定'];
    List<QuizModelGloss> titleList = LanguageTextUtils.getLearningLangText(context, data.slot?.languages);
    List<String> titleTexts = titleList.map((item) => item.text ?? '').where((item) => item.isNotEmpty).toList();
    if (titleTexts.isNotEmpty) return titleTexts;
    return ['固定'];
  }

  /// 获取固定词本体的展示宽度。
  double _getFixedContentWidth(_ContentData data) {
    String text = data.text ?? '';
    if (text.isEmpty) return 100.wMin;
    if (_isPurePunctuationContent(data)) {
      return (_measureContentTextWidth(
                text,
                style: TextStyle(
                  fontSize: 48.wMin,
                  fontWeight: FontWeight.w600,
                  fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily ?? "",
                ),
              ) +
              20.wMin)
          .clamp(44.wMin, double.infinity)
          .toDouble();
    }
    return max(
      _getDialItemExtent(),
      _measureContentTextWidth(
        text,
        style: TextStyle(
          fontSize: 48.wMin,
          fontWeight: FontWeight.w600,
          fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily ?? "",
        ),
      ),
    ).toDouble();
  }

  /// 判断当前固定词是否为纯标点；纯标点需要使用更紧凑的宽度。
  bool _isPurePunctuationContent(_ContentData data) {
    return _isPurePunctuationSlotText(data.text ?? '');
  }

  /// 测量某段文本在当前样式下的单行宽度。
  double _measureContentTextWidth(String text, {required TextStyle style}) {
    if (text.isEmpty) return 0;
    TextPainter textPainter = TextPainter(
      text: TextSpan(text: text, style: style),
      maxLines: 1,
      textDirection: Directionality.maybeOf(context) ?? TextDirection.ltr,
    )..layout();
    return textPainter.width;
  }

  /// 获取当前内容项标题文本本身所需的展示宽度。
  double _getSlotTitleWidth(_ContentData data) {
    List<String> titleTexts = _getBlankSlotTitleTexts(data);
    if (titleTexts.isEmpty) return 0;
    double maxWidth = 0;
    for (int i = 0; i < titleTexts.length; i++) {
      maxWidth = max(
          maxWidth,
          _measureContentTextWidth(
            titleTexts[i],
            style: TextStyle(
              fontSize: 12.wMin,
              fontWeight: FontWeight.w400,
              fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily ?? "",
            ),
          ));
    }
    return maxWidth;
  }

  /// 获取内容本体至少需要占据的宽度。
  double _getBaseContentItemWidth(_ContentData data) {
    if (!data.isBlank) return _getFixedContentWidth(data);
    double optionWidth = _getOptionWidth(data.optionList);
    if (data.isAutoFillBlank) return optionWidth;
    return optionWidth + 40.wMin;
  }

  /// 获取标题与内容统一后的最终宽度。
  double _getContentItemWidth(_ContentData data) {
    return max(_getBaseContentItemWidth(data), _getSlotTitleWidth(data)).toDouble();
  }

  /// 获取内容项在内容区真实渲染时占据的宽度。
  double _getRenderedContentItemWidth(_ContentData data) {
    double itemWidth = _getContentItemWidth(data);
    if (data.isBlank) return itemWidth;
    if (_isPurePunctuationContent(data)) return _getDialItemExtent();
    return itemWidth + 40.wMin;
  }

  /// 构建空槽上方的标题区域。
  Widget _buildBlankSlotTitleWidget(List<String> titleTexts) {
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(titleTexts.length, (index) {
        return AutoSizeText(
          titleTexts[index],
          minFontSize: 4,
          maxLines: 1,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 16.wMin,
            fontWeight: FontWeight.w400,
            color: quizPlayStyle.cTextTertiary,
          ),
        );
      }),
    );
  }

  /// 单个拨盘的上下按钮。
  Widget _buildDialIconWidget({
    required String image,
    Color? color,
    required String testId,
    void Function()? onTap,
  }) {
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
    return TapScaleWidget(
      onTap: onTap,
      testId: testId,
      testLabel: image.contains('up') ? '上移' : '下移',
      scale: 1,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(20.wMin),
        color: Colors.transparent,
        child: Image.asset(
          image,
          package: "quiz_play",
          height: 24.wMin,
          color: color ?? quizPlayStyle.cTextTertiary,
        ),
      ),
    );
  }

  /// 结果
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
          )),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        "已拼出 ${matchedResultIdSet.length}/${resultList.length}",
                        style: TextStyle(
                          fontSize: 24.wMin,
                          fontWeight: FontWeight.w500,
                          color: quizPlayStyle.cTextPrimary,
                        ),
                      ),
                      SizedBox(width: 24.wMin),
                      Text(
                        "把所有合法组合都拨出来",
                        style: TextStyle(
                          fontSize: 24.wMin,
                          fontWeight: FontWeight.w400,
                          color: quizPlayStyle.cTextSecondary,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 6.wMin),
                  IgnorePointer(
                    ignoring: _shouldLockSentenceInteraction,
                    child: ScrollConfiguration(
                      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
                      child: SingleChildScrollView(
                        padding: EdgeInsets.symmetric(vertical: 2.wMin),
                        scrollDirection: Axis.horizontal,
                        physics: _shouldLockSentenceInteraction ? const NeverScrollableScrollPhysics() : const BouncingScrollPhysics(),
                        child: Row(
                          children: List.generate(resultList.length, (index) {
                            return Padding(
                              padding: EdgeInsets.only(right: index == resultList.length - 1 ? 0 : 16.wMin),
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

  /// 页面级飞入结果层；动画结束前由它承接“题面 -> 结果区”的移动视觉。
  Widget _buildFlyingResultWidget() {
    if (_currentFlyAnimationData == null) return const SizedBox.shrink();
    Rect currentRect = _currentFlyAnimationData!.isAnimatingToTarget ? _currentFlyAnimationData!.endRect : _currentFlyAnimationData!.startRect;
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

  /// 底部单条完成顺序槽位；优先展示第 N 次答对的句子。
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
        child: _buildMatchedResultCard(result: result, isCurrentDisplay: isCurrentDisplay),
      ),
    );
  }

  /// 已命中结果卡片；飞入层与底部真实目标都复用这套 UI，保证落位后观感连续。
  Widget _buildMatchedResultCard({
    required _ResultData result,
    required bool isCurrentDisplay,
    Key? key,
  }) {
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;

    /// 已完成结果的边框透明度；当前展示中的句子更亮。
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
          padding: EdgeInsets.symmetric(horizontal: 18.wMin, vertical: 10.wMin),
          decoration: BoxDecoration(
            color: quizPlayStyle.cSurfaceSuccess.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14.wMin),
          ),
          child: Row(
            spacing: 8.wMin,
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 40.wMin,
                height: 40.wMin,
                child: Image.asset(
                  "assets/images/icon_success_min.png",
                  package: "quiz_play",
                ),
              ),
              Flexible(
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
            ],
          ),
        ),
      ),
    );
  }

  /// 未命中结果卡片，占位但不暴露答案文本。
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
          padding: EdgeInsets.symmetric(horizontal: 18.wMin, vertical: 10.wMin),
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
                width: 240.wMin,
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
}

class _ContentData {
  /// 当前 token 在题面骨架中的下标。
  int contentIndex;

  /// 当前 token 对应的 ASS 解析结果。
  AssBlankSubtitle? ass;

  /// 当前 token 文本；固定词直接展示，空槽时保留原占位串。
  String? text;

  /// 当前 token 所匹配到的槽位配置；未命中时为 `null`。
  QuizModelStemSlot? slot;

  /// 当前主骨架是否配置了可参与匹配的 `slots`。
  bool hasStemSlots;

  /// 是否为空槽。
  bool isBlank;

  /// 当前空槽是否为自动补全的纯填空位。
  bool isAutoFillBlank = false;

  /// 当前选中的本地下标，`-1` 表示待拨。
  int selectedIndex = -1;

  /// 当前空槽可用的候选项列表。
  List<_OptionData> optionList;

  /// 当前空槽对应的滚轮控制器。
  FixedExtentScrollController? controller;

  /// 当前拨盘主体的稳定 key，用于在抖动动画前后保留滚轮子树状态。
  final GlobalKey dialBodyKey = GlobalKey();

  /// 当前拨盘是否仍需保留初始“待拨”占位项。
  bool hasPendingPlaceholder = false;

  /// 当前空槽选中的候选项。
  _OptionData? get selectedOption {
    if (selectedIndex < 0 || selectedIndex >= optionList.length) return null;
    return optionList[selectedIndex];
  }

  _ContentData({
    required this.contentIndex,
    this.ass,
    this.text,
    this.slot,
    this.hasStemSlots = false,
    this.isBlank = false,
    this.optionList = const [],
  });
}

class _ContentRenderGroup {
  /// 当前展示分组包含的连续内容项。
  final List<_ContentData> items;

  _ContentRenderGroup({
    required this.items,
  });
}

class _ContentSlotMatchToken {
  /// 当前 token 在题面骨架中的视觉顺序下标。
  final int contentIndex;

  /// 当前 token 用于匹配槽位的文本。
  final String text;

  /// 当前 token 是否为空槽。
  final bool isBlank;

  const _ContentSlotMatchToken({
    required this.contentIndex,
    required this.text,
    required this.isBlank,
  });
}

class _ContentSlotMatchGroup {
  /// 当前命中的 token 分组。
  final List<_ContentSlotMatchToken> tokens;

  /// 当前分组最终命中的槽位。
  final QuizModelStemSlot? slot;

  const _ContentSlotMatchGroup({
    required this.tokens,
    this.slot,
  });
}

class _ContentSlotMatchResult {
  /// 当前命中的 token 分组。
  final List<_ContentSlotMatchToken> tokens;

  /// 当前分组匹配完成后的下一个 cursor。
  final int nextCursor;

  const _ContentSlotMatchResult({
    required this.tokens,
    required this.nextCursor,
  });
}

class _OptionData {
  /// 展示给用户的 option 文本。
  String? text;

  /// option 在原始 options 数组中的全局下标。
  int index;

  /// 当前 option 是否会把所属视觉坑位标记为纯填空位。
  bool autoAlign;

  _OptionData({
    this.text,
    required this.index,
    this.autoAlign = false,
  });
}

class _ResultData {
  /// 本地唯一 id，用于去重与状态跟踪。
  String id;

  /// 对应的原始合法 stem。
  QuizModelStems? stem;

  /// 把占位符替换成答案后的完整句子文本。
  String? text;

  /// 该合法句对应的 ASS token 列表。
  List<AssBlankSubtitle> assList;

  /// `视觉空槽下标 -> option 全局下标` 的正确答案映射。
  Map<int, int> answerOptionIndexMap;

  /// 是否已经匹配成功
  bool isMatched = false;

  /// 当前整句音频是否正在播放。
  bool isPlaying = false;

  /// 视频控制器
  TipsVideoWidgetController? videoController;

  _ResultData({
    required this.id,
    this.stem,
    this.text,
    this.assList = const [],
    this.answerOptionIndexMap = const {},
    this.videoController,
  });
}

class _ResultFlyAnimationData {
  /// 当前飞入动画对应的结果 id。
  String resultId;

  /// 当前飞入动画对应的结果数据。
  _ResultData result;

  /// 动画起点矩形。
  Rect startRect;

  /// 动画终点矩形。
  Rect endRect;

  /// 是否已经开始向目标矩形过渡。
  bool isAnimatingToTarget;

  /// 当前结果是否仍是顶部展示句，用于保持边框亮度一致。
  bool isCurrentDisplay;

  _ResultFlyAnimationData({
    required this.resultId,
    required this.result,
    required this.startRect,
    required this.endRect,
    required this.isAnimatingToTarget,
    required this.isCurrentDisplay,
  });

  /// 基于旧对象复制一份新的动画状态。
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
