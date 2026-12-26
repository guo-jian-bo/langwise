import 'dart:async';

import 'package:audio_player_ex/audio_player_ex.dart';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:quiz_play/component/play_icon_button.dart';
import 'package:quiz_play/component/tap_scale_widget.dart';
import 'package:ui_essentials/ui_essentials.dart';

import '../component/quiz_next_button_widget.dart';
import '../models/quiz_operation_steps_model.dart';
import '../models/quiz_play_style.dart';
import '../quiz_play.dart';
import '../utils/config.dart';
import '../utils/language_text_utils.dart';
import '../utils/utils.dart';

class WordMorphSwap extends StatefulWidget {
  /// 构词换件题目数据。
  final QuizModel? data;

  /// 外层题目生命周期回调。
  final QuizPlayListener? listener;

  /// 构词换件。
  const WordMorphSwap({super.key, this.data, this.listener});

  @override
  State<WordMorphSwap> createState() => _WordMorphSwapState();
}

class _WordMorphSwapState extends State<WordMorphSwap> {
  /// 占位符正则，匹配 `{{1}}` 这种后端 position 标记。
  static final RegExp _stemPositionRegExp = RegExp(r'\{\{(\d+)\}\}');

  /// 拨盘虚拟循环重复次数；用于在 `CupertinoPicker.builder` 上模拟 loop。
  static const int _dialLoopRepeatCount = 200;

  /// 拨盘判题防抖时长；快速连续点击时仅对最后一次停稳结果判题。
  static const Duration _dialSelectionDebounceDuration = Duration(milliseconds: 200);

  /// 结果飞入动画时长。
  static const Duration _resultFlyAnimationDuration = Duration(milliseconds: 420);

  /// 题目整体日志。
  QuizLogModel logModel = QuizLogModel();

  /// 当前步骤日志。
  QuizLogStepModel logStep = QuizLogStepModel();

  /// 题干音频播放器。
  AudioPlayerEx audioPlayerEx =
      AudioPlayerEx(businessKey: QuizAudioErrorMonitor.instance.businessKey);

  /// 外层全局暂停事件监听。
  StreamSubscription<QuizStateType>? stateController;

  /// 当前是否为 demo 模式。
  bool isDemo = true;

  /// 当前题型配置。
  QuizModelConfig? quizModelConfig;

  /// 当前主骨架对应的 stem。
  QuizModelStems? stem;

  /// 题面运行时片段列表。
  List<_ContentData> contentList = [];

  /// 当前题目的所有合法词形。
  List<_ResultData> resultList = [];

  /// 已经成功拨出过的合法词形 id 集合。
  Set<String> matchedResultIdSet = {};

  /// 按首次答对先后顺序记录的结果 id 列表。
  List<String> matchedResultOrderIdList = [];

  /// 当前冲突的视觉空槽下标集合。
  Set<int> conflictContentIndexSet = {};

  /// 当前时刻正好命中的合法词形。
  _ResultData? currentMatchedResult;

  /// 当前媒资区正在展示的合法词形。
  _ResultData? currentDisplayResult;

  /// 最近一次被用户主动修改的空槽下标。
  int? lastChangedContentIndex;

  /// 是否正处于程序化联动拨盘阶段。
  bool isSyncingSelection = false;

  /// 联动拨盘结束后的解锁定时器。
  Timer? selectionSyncTimer;

  /// 当前仍处于滚动中的拨盘下标集合；滚动结束前不立即提交判题。
  final Set<int> _dialScrollingContentIndexSet = {};

  /// 当前正在执行循环归位的拨盘下标集合；用于拦截归位过程中的重复回调。
  final Set<int> _dialNormalizingContentIndexSet = {};

  /// 当前正在执行“删占位后重排”的拨盘下标集合；用于忽略内部 jump 产生的重复判题。
  final Set<int> _dialPlaceholderRebasingContentIndexSet = {};

  /// 拨盘判题防抖定时器；同一个拨盘只保留最后一次停稳结果的判题任务。
  final Map<int, Timer> _dialSelectionDebounceTimerMap = {};

  /// 自动播放成功反馈的版本号，用于丢弃过期的串行播放任务。
  int successFeedbackVersion = 0;

  /// 页面级 Stack 的定位 key，用于换算飞入动画的局部坐标。
  final GlobalKey _pageStackKey = GlobalKey();

  /// 构词骨架容器 key，作为飞入动画的起点。
  final GlobalKey _contentWidgetKey = GlobalKey();

  /// 底部完成顺序槽位 key 映射，作为飞入动画的终点。
  final Map<int, GlobalKey> _resultSlotKeyMap = {};

  /// 当前正在等待飞入完成的结果 id 集合；命中后先隐藏目标内容，等待动画落位再显示。
  final Set<String> _animatingResultIdSet = {};

  /// 当前正在执行的结果飞入动画数据。
  _ResultFlyAnimationData? _currentFlyAnimationData;

  /// 当前飞入动画完成通知；用于串起“滚动结果 -> 飞入动画”的时序。
  Completer<void>? _resultFlyAnimationCompleter;

  /// 当前是否正处于“先滚动到结果，再执行成功动画”的锁交互阶段。
  bool _isRunningSuccessResultSequence = false;

  /// 结果飞入动画完成定时器。
  Timer? _resultFlyTimer;

  /// 图片区轻微放大复位定时器。
  Timer? _imageScaleResetTimer;

  /// 当前图片区是否处于轻微放大态。
  bool _isImageScaling = false;

  /// 成功提示音播放期间，禁用视频区域点击。
  bool _isSuccessFeedbackPlaying = false;

  /// 当前题型测试 id 前缀。
  String get testType =>
      widget.data?.type?.trim().isNotEmpty == true ? widget.data!.type!.trim() : 'unknown';

  @override
  void initState() {
    super.initState();
    logModel.exerciseId = widget.data?.uid;
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      isDemo = QuizPlayConfig.of(context).isDemo;
      stateListener();
      initData();
    });
  }

  @override
  void dispose() {
    try {
      selectionSyncTimer?.cancel();
      _resultFlyTimer?.cancel();
      _imageScaleResetTimer?.cancel();
      for (final Timer timer in _dialSelectionDebounceTimerMap.values) {
        timer.cancel();
      }
      _dialSelectionDebounceTimerMap.clear();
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
        await _stopWordAudio();
        await _stopWordVideo();
      }
    });
  }

  /// 根据服务端 `stems + options + config` 初始化运行时数据。
  void initData() {
    logModel.startTime = DateTime.now();
    if (mounted) widget.listener?.onStep?.call(logModel);
    if (widget.data == null) return;
    quizModelConfig = widget.data?.config;
    List<QuizModelStems?> stems = widget.data?.stems ?? [];
    if (stems.isEmpty) return;

    matchedResultIdSet.clear();
    matchedResultOrderIdList.clear();
    conflictContentIndexSet.clear();
    currentMatchedResult = null;
    currentDisplayResult = null;
    lastChangedContentIndex = null;
    _resultFlyTimer?.cancel();
    _resultFlyTimer = null;
    _currentFlyAnimationData = null;
    _resultSlotKeyMap.clear();
    _animatingResultIdSet.clear();
    _isImageScaling = false;
    _dialScrollingContentIndexSet.clear();
    _dialNormalizingContentIndexSet.clear();
    _dialPlaceholderRebasingContentIndexSet.clear();
    for (final Timer timer in _dialSelectionDebounceTimerMap.values) {
      timer.cancel();
    }
    _dialSelectionDebounceTimerMap.clear();
    contentList.clear();
    resultList.clear();
    _completeResultFlyAnimationCompleter();

    stem = _getPrimaryStem(stems);
    String currentPattern = _normalizeStemPattern(stem?.text);
    if (currentPattern.isEmpty) return;
    QuizModelStems? slotReferenceStem =
        _getSlotReferenceStem(stems: stems, currentPattern: currentPattern);

    for (int i = 0; i < stems.length; i++) {
      QuizModelStems? item = stems[i];
      if (item == null) continue;
      if (_normalizeStemPattern(item.text) != currentPattern) continue;
      _ResultData? resultData = _buildResultData(item, i);
      if (resultData == null) continue;
      resultList.add(resultData);
    }
    if (resultList.isEmpty) return;

    Map<int, List<_OptionData>> blankOptionMap =
        _buildBlankOptionMap(stems: stems, currentStem: stem);
    List<_StemSegmentData> segmentList = _parseStemSegments(stem?.text);
    List<_StemSegmentData> slotReferenceSegmentList = _parseStemSegments(slotReferenceStem?.text);
    for (int i = 0; i < segmentList.length; i++) {
      _StemSegmentData segment = segmentList[i];
      _StemSegmentData slotReferenceSegment =
          i < slotReferenceSegmentList.length ? slotReferenceSegmentList[i] : segment;
      _ContentData contentData = _ContentData(
        contentIndex: i,
        text: segment.text,
        resolvedText: _getSegmentResolvedText(slotReferenceSegment),
        isBlank: segment.isBlank,
        position: segment.position,
        optionList: segment.isBlank ? (blankOptionMap[i] ?? []) : const [],
      );
      if (contentData.isBlank && contentData.optionList.isNotEmpty) {
        contentData.hasPendingPlaceholder =
            contentData.isBlank && contentData.optionList.isNotEmpty;
        contentData.controller = _createDialController(contentData);
      }
      contentList.add(contentData);
    }
    _bindContentSlots(contentList: contentList, slots: slotReferenceStem?.slots);

    _refreshSelectionState(triggerFeedback: false);
    _ResultData? initialMatchedResult = currentMatchedResult;
    if (currentMatchedResult != null) {
      _animatingResultIdSet.add(currentMatchedResult!.id);
      Future.delayed(Duration(milliseconds: 200), () {
        unawaited(_playWordAudio(currentMatchedResult!, forcePlay: true));
      });
    }
    if (mounted) setState(() {});
    if (initialMatchedResult != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (currentMatchedResult?.id != initialMatchedResult.id) return;
        Future.delayed(const Duration(milliseconds: 220), () {
          if (!mounted) return;
          if (currentMatchedResult?.id != initialMatchedResult.id) return;
          int? targetSlotIndex = _getMatchedResultOrderIndex(initialMatchedResult.id);
          if (targetSlotIndex == null) return;
          _prepareResultFlyAnimation(
            initialMatchedResult,
            targetSlotIndex,
            preserveTargetHidden: true,
          );
        });
      });
    }
    logStep.startTime = DateTime.now();
  }

  /// 选出当前题目里出现次数最多的主骨架。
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

  /// 选出当前主骨架下 `slots` 信息最完整的参考 stem，用于驱动词素标题展示。
  QuizModelStems? _getSlotReferenceStem(
      {required List<QuizModelStems?> stems, required String currentPattern}) {
    QuizModelStems? fallbackStem;
    QuizModelStems? bestStem;
    int bestSlotCount = -1;
    for (int i = 0; i < stems.length; i++) {
      QuizModelStems? currentStem = stems[i];
      if (currentStem == null) continue;
      if (_normalizeStemPattern(currentStem.text) != currentPattern) continue;
      fallbackStem ??= currentStem;
      int currentSlotCount = _countValidStemSlots(currentStem.slots);
      if (currentSlotCount <= bestSlotCount) continue;
      bestSlotCount = currentSlotCount;
      bestStem = currentStem;
    }
    return bestStem ?? fallbackStem;
  }

  /// 统计当前 stem 中可用于标题展示的有效 `slots` 数量。
  int _countValidStemSlots(List<QuizModelStemSlot?>? slots) {
    if ((slots ?? []).isEmpty) return 0;
    return slots!.where((slot) => slot != null).length;
  }

  /// 把不同 position 编号的骨架统一归一成同一个模式。
  String _normalizeStemPattern(String? text) {
    if (text == null || text.isEmpty) return '';
    return text.replaceAll(_stemPositionRegExp, '{{}}');
  }

  /// 把一条如 `re{{1}}act{{2}}` 的题干拆成顺序片段。
  List<_StemSegmentData> _parseStemSegments(String? text) {
    List<_StemSegmentData> resp = [];
    String sourceText = text ?? '';
    if (sourceText.isEmpty) return resp;
    int currentIndex = 0;
    Iterable<RegExpMatch> matches = _stemPositionRegExp.allMatches(sourceText);
    for (final RegExpMatch match in matches) {
      int start = match.start;
      int end = match.end;
      if (start > currentIndex) {
        String fixedText = sourceText.substring(currentIndex, start);
        if (fixedText.isNotEmpty) {
          resp.add(_StemSegmentData(text: fixedText));
        }
      }
      int? position = int.tryParse(match.group(1) ?? '');
      resp.add(_StemSegmentData(text: match.group(0) ?? '', position: position, isBlank: true));
      currentIndex = end;
    }
    if (currentIndex < sourceText.length) {
      String fixedText = sourceText.substring(currentIndex);
      if (fixedText.isNotEmpty) {
        resp.add(_StemSegmentData(text: fixedText));
      }
    }
    if (resp.isEmpty) {
      resp.add(_StemSegmentData(text: sourceText));
    }
    return resp;
  }

  /// 获取当前片段用于绑定 `slot` 的真实词素文本。
  String _getSegmentResolvedText(_StemSegmentData segment) {
    if (!segment.isBlank) return segment.text;
    return _getSingleOptionByPosition(segment.position)?.text ?? '';
  }

  /// 把一条合法 stem 转成运行时结果结构，并建立视觉空槽答案映射。
  _ResultData? _buildResultData(QuizModelStems stemData, int stemIndex) {
    List<_StemSegmentData> segmentList = _parseStemSegments(stemData.text);
    if (segmentList.isEmpty) return null;
    StringBuffer composedTextBuffer = StringBuffer();
    Map<int, int> answerOptionIndexMap = {};
    for (int i = 0; i < segmentList.length; i++) {
      _StemSegmentData segment = segmentList[i];
      if (!segment.isBlank) {
        composedTextBuffer.write(segment.text);
        continue;
      }
      _OptionData? optionData = _getSingleOptionByPosition(segment.position);
      if (optionData == null) return null;
      composedTextBuffer.write(optionData.text ?? '');
      answerOptionIndexMap[i] = optionData.index;
    }
    String composedText = composedTextBuffer.toString();
    String displayText = (stemData.altText ?? '').trim();
    if (displayText.isEmpty) {
      displayText = composedText;
    }
    bool isVideo = quizModelConfig?.stemIsVideo == true || quizModelConfig?.stemIsVideoText == true;

    return _ResultData(
      id: _buildResultId(stemData, stemIndex),
      stem: stemData,
      text: displayText,
      composedText: composedText,
      answerOptionIndexMap: answerOptionIndexMap,
      videoController: isVideo ? TipsVideoWidgetController() : null,
    );
  }

  /// 为每条合法结果生成稳定的本地唯一 id。
  String _buildResultId(QuizModelStems stemData, int stemIndex) {
    return '${stemIndex}_${stemData.text ?? ''}';
  }

  /// 汇总同一骨架下每个视觉空槽可拨动的候选项。
  Map<int, List<_OptionData>> _buildBlankOptionMap(
      {required List<QuizModelStems?> stems, QuizModelStems? currentStem}) {
    String currentPattern = _normalizeStemPattern(currentStem?.text);
    Map<int, List<_OptionData>> resp = {};
    for (int i = 0; i < stems.length; i++) {
      QuizModelStems? item = stems[i];
      if (item == null) continue;
      if (_normalizeStemPattern(item.text) != currentPattern) continue;
      List<_StemSegmentData> segmentList = _parseStemSegments(item.text);
      for (int j = 0; j < segmentList.length; j++) {
        _StemSegmentData segment = segmentList[j];
        if (!segment.isBlank) continue;
        _OptionData? optionData = _getSingleOptionByPosition(segment.position);
        if (optionData == null) continue;
        List<_OptionData> optionList = resp[j] ?? [];
        bool isExist = optionList.any((option) => option.index == optionData.index);
        if (!isExist) {
          optionList.add(optionData);
        }
        resp[j] = optionList;
      }
    }
    return resp;
  }

  /// 根据后端 position 找到对应的唯一 option。
  _OptionData? _getSingleOptionByPosition(int? stemPosition) {
    if (stemPosition == null) return null;
    List<QuizModelOptions?> options = widget.data?.options ?? [];
    for (int i = 0; i < options.length; i++) {
      QuizModelOptions? option = options[i];
      if (option == null) continue;
      List<int?> positionList = option.positions ?? [];
      if (!positionList.contains(stemPosition)) continue;
      return _OptionData(text: option.text ?? '', index: i);
    }
    return null;
  }

  /// 按题干词素顺序向后消费 `slots`，并用 `slot.text` 精确绑定内容片段。
  void _bindContentSlots(
      {required List<_ContentData> contentList, List<QuizModelStemSlot?>? slots}) {
    if (contentList.isEmpty || (slots ?? []).isEmpty) return;
    int nextSlotIndex = 0;
    for (int i = 0; i < contentList.length; i++) {
      int matchedSlotIndex = _findMatchedContentSlotIndex(
          data: contentList[i], slots: slots!, startIndex: nextSlotIndex);
      if (matchedSlotIndex < 0) continue;
      contentList[i].slot = slots[matchedSlotIndex];
      nextSlotIndex = matchedSlotIndex + 1;
    }
  }

  /// 从当前位置开始，顺序查找与当前片段真实文本一致的 `slot`。
  int _findMatchedContentSlotIndex(
      {required _ContentData data,
      required List<QuizModelStemSlot?> slots,
      required int startIndex}) {
    for (int i = startIndex; i < slots.length; i++) {
      if (_isMatchedContentSlotText(data: data, slot: slots[i])) return i;
    }
    return -1;
  }

  /// 判断片段真实文本是否与 `slot.text` 为同一词素。
  bool _isMatchedContentSlotText({required _ContentData data, QuizModelStemSlot? slot}) {
    if (slot == null) return false;
    String contentText = data.resolvedText ?? '';
    if (contentText.isEmpty) return false;
    return slot.text == contentText;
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
    if (remainder < 0) {
      return remainder + divisor;
    }
    return remainder;
  }

  /// 判断某个绝对下标是否正好命中初始化空态的唯一占位项。
  bool _isDialPlaceholderAbsoluteIndex(
    _ContentData contentData,
    int absolutePickerIndex,
  ) {
    return _hasDialPlaceholder(contentData) &&
        absolutePickerIndex == _getDialSinglePlaceholderAbsoluteIndex(contentData);
  }

  /// 把本地选项下标映射为 picker 的真实 item 下标；`0` 表示待拨占位项。
  int _dialLocalIndexToPickerIndex(_ContentData contentData, int localIndex) {
    if (_hasDialPlaceholder(contentData)) {
      if (localIndex < 0) {
        return 0;
      }
      return localIndex + 1;
    }
    if (localIndex < 0) {
      return 0;
    }
    return localIndex;
  }

  /// 把 picker 的真实 item 下标还原为本地选项下标；`0` 表示待拨。
  int _pickerIndexToDialLocalIndex(_ContentData contentData, int pickerIndex) {
    if (_hasDialPlaceholder(contentData)) {
      if (pickerIndex <= 0) {
        return -1;
      }
      return pickerIndex - 1;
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
      if (optionCount <= 0) {
        return 0;
      }
      int optionSerialIndex =
          absolutePickerIndex > _getDialSinglePlaceholderAbsoluteIndex(contentData)
              ? absolutePickerIndex - 1
              : absolutePickerIndex;
      return _positiveModulo(optionSerialIndex, optionCount) + 1;
    }
    return _positiveModulo(
      absolutePickerIndex,
      _getDialRealItemCount(contentData),
    );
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
      initialItem: initialAbsolutePickerIndex ??
          _getDialInitialAbsolutePickerIndex(
            contentData,
            contentData.selectedIndex,
          ),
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
      if (optionCount <= 0) {
        return 0;
      }
      int placeholderAbsoluteIndex = _getDialSinglePlaceholderAbsoluteIndex(contentData);
      int targetLocalIndex = targetRealPickerIndex - 1;
      int anchorIndex = anchorAbsolutePickerIndex ??
          _getDialInitialAbsolutePickerIndex(
            contentData,
            contentData.selectedIndex,
          );
      int anchorOptionSerialIndex =
          anchorIndex > placeholderAbsoluteIndex ? anchorIndex - 1 : anchorIndex;
      int baseCycle = anchorOptionSerialIndex ~/ optionCount;
      int bestIndex = 0;
      int? bestDistance;
      for (int cycleOffset = -1; cycleOffset <= 1; cycleOffset++) {
        int candidateOptionSerialIndex =
            ((baseCycle + cycleOffset) * optionCount) + targetLocalIndex;
        int candidateIndex = candidateOptionSerialIndex >= placeholderAbsoluteIndex
            ? candidateOptionSerialIndex + 1
            : candidateOptionSerialIndex;
        int candidateDistance = (candidateIndex - anchorIndex).abs();
        if (bestDistance == null || candidateDistance < bestDistance) {
          bestDistance = candidateDistance;
          bestIndex = candidateIndex;
        }
      }
      return bestIndex;
    }
    int realItemCount = _getDialRealItemCount(contentData);
    int anchorIndex = anchorAbsolutePickerIndex ??
        _getDialInitialAbsolutePickerIndex(
          contentData,
          contentData.selectedIndex,
        );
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
    int normalizedRealPickerIndex = _absolutePickerIndexToRealPickerIndex(
      contentData,
      currentAbsoluteIndex,
    );
    return _getNearestAbsolutePickerIndexByRealPickerIndex(
      contentData,
      normalizedRealPickerIndex,
      anchorAbsolutePickerIndex: _getDialLoopingMiddleBaseIndex(contentData),
    );
  }

  /// 把当前绝对 item 下标归位到循环中段，避免长时间滚动后逼近边界。
  void _normalizeDialControllerPosition(_ContentData contentData, int currentAbsoluteIndex) {
    if (contentData.controller == null) {
      return;
    }
    if (!contentData.controller!.hasClients) {
      return;
    }
    if (_dialNormalizingContentIndexSet.contains(contentData.contentIndex)) {
      return;
    }
    int targetAbsoluteIndex = _getNormalizedDialAbsolutePickerIndex(
      contentData,
      currentAbsoluteIndex,
    );
    if (targetAbsoluteIndex == currentAbsoluteIndex) {
      return;
    }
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

  /// 统一处理拨盘滚动后的选中态、autoAlign 与页面状态刷新。
  void wheelControllerOnChanged(_ContentData contentData, int value) {
    if (value < 0) {
      contentData.selectedIndex = value;
      _refreshSelectionState();
      if (mounted) setState(() {});
      return;
    }
    contentData.selectedIndex = value;
    if (!isSyncingSelection) {
      lastChangedContentIndex = contentData.contentIndex;
      if (quizModelConfig?.autoAlign == true) {
        _autoAlignSelection(contentData);
      }
    }
    _refreshSelectionState();
    if (mounted) setState(() {});
  }

  /// 更新某个拨盘的滚动态，用于区分“滚动中”和“停稳后”的判题时机。
  void _updateDialScrollingState(int contentIndex, bool isScrolling) {
    bool hasChanged = false;
    if (isScrolling) {
      hasChanged = _dialScrollingContentIndexSet.add(contentIndex);
    } else {
      hasChanged = _dialScrollingContentIndexSet.remove(contentIndex);
    }
    if (hasChanged && mounted) {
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
    _dialSelectionDebounceTimerMap[contentData.contentIndex] =
        Timer(_dialSelectionDebounceDuration, () {
      _dialSelectionDebounceTimerMap.remove(contentData.contentIndex);
      if (!mounted) {
        return;
      }
      if (_dialScrollingContentIndexSet.contains(contentData.contentIndex)) {
        int latestAbsoluteIndex = contentData.controller?.hasClients == true
            ? contentData.controller!.selectedItem
            : settledAbsoluteIndex;
        _scheduleDialSelectionCommit(contentData, latestAbsoluteIndex);
        return;
      }
      int latestAbsoluteIndex = contentData.controller?.hasClients == true
          ? contentData.controller!.selectedItem
          : settledAbsoluteIndex;
      int value = _pickerIndexToDialLocalIndex(
        contentData,
        _absolutePickerIndexToRealPickerIndex(
          contentData,
          latestAbsoluteIndex,
        ),
      );
      wheelControllerOnChanged(contentData, value);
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

  /// 统一监听拨盘滚动过程；滚动开始时挂起判题，停稳后恢复并提交最终选中结果。
  bool _handleDialScrollNotification(_ContentData contentData, ScrollNotification notification) {
    if (notification.depth != 0) {
      return false;
    }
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

  /// autoAlign 模式下，把其他空槽自动拨到与当前选项兼容的合法词形。
  void _autoAlignSelection(_ContentData contentData) {
    int? selectedOptionIndex = contentData.selectedOption?.index;
    if (selectedOptionIndex == null) return;
    _ResultData? targetResult;
    for (int i = 0; i < resultList.length; i++) {
      if (resultList[i].answerOptionIndexMap[contentData.contentIndex] == selectedOptionIndex) {
        targetResult = resultList[i];
        break;
      }
    }
    if (targetResult == null) return;
    _beginSelectionSync();
    for (int i = 0; i < contentList.length; i++) {
      _ContentData item = contentList[i];
      if (!item.isBlank) continue;
      int? optionIndex = targetResult.answerOptionIndexMap[item.contentIndex];
      if (optionIndex == null) continue;
      _setContentSelectionByOptionIndex(item, optionIndex);
    }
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
    if (!controller.hasClients) {
      return;
    }
    if (controller.selectedItem == targetPickerIndex) {
      return;
    }
    _updateDialScrollingState(contentData.contentIndex, true);
    unawaited(controller.animateToItem(
      targetPickerIndex,
      duration: const Duration(milliseconds: 200),
      curve: Curves.linear,
    ));
  }

  /// 刷新当前命中词形、已完成集合、媒资展示结果和冲突空槽。
  void _refreshSelectionState({bool triggerFeedback = true}) {
    String? previousMatchedResultId = currentMatchedResult?.id;
    currentMatchedResult = _findCurrentMatchedResult();
    if (currentMatchedResult != null) {
      bool isFirstMatched = !matchedResultIdSet.contains(currentMatchedResult!.id);
      bool isDisplayChanged = currentDisplayResult?.id != currentMatchedResult!.id;
      if (isDisplayChanged) {
        unawaited(_stopWordAudio());
        for (int i = 0; i < resultList.length; i++) {
          resultList[i].isPlaying = false;
        }
      }
      if (matchedResultIdSet.add(currentMatchedResult!.id)) {
        matchedResultOrderIdList.add(currentMatchedResult!.id);
      }
      currentDisplayResult = currentMatchedResult;
      if (isFirstMatched && triggerFeedback) {
        unawaited(_runSuccessResultSequence(currentMatchedResult!));
      } else if (triggerFeedback && previousMatchedResultId != currentMatchedResult!.id) {
        unawaited(_playWordAudio(currentMatchedResult!, forcePlay: true));
      }
    } else if (previousMatchedResultId != null) {
      unawaited(_stopWordAudio());
      unawaited(_stopWordVideo());
    }
    for (int i = 0; i < resultList.length; i++) {
      resultList[i].isMatched = matchedResultIdSet.contains(resultList[i].id);
    }
    conflictContentIndexSet = _buildConflictContentIndexSet();
  }

  /// 预置底部结果项为“隐藏但占位”的已完成态，并在下一帧启动飞入动画。
  void _prepareResultFlyAnimation(_ResultData result, int targetSlotIndex,
      {bool preserveTargetHidden = false}) {
    _finishResultFlyAnimation(revealTarget: !preserveTargetHidden);
    _animatingResultIdSet.add(result.id);
    _triggerImageScaleAnimation();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _startResultFlyAnimation(result, targetSlotIndex);
    });
  }

  /// 启动从构词骨架飞入到底部结果项的过渡动画。
  void _startResultFlyAnimation(_ResultData result, int targetSlotIndex) {
    Rect? startRect = _getRectInPage(_contentWidgetKey);
    Rect? endRect = _getRectInPage(_getResultSlotKey(targetSlotIndex));
    if (startRect == null || endRect == null) {
      _animatingResultIdSet.remove(result.id);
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
    if (revealTarget && currentResultId != null) {
      _animatingResultIdSet.remove(currentResultId);
    }
    _completeResultFlyAnimationCompleter();
    if (mounted) setState(() {});
  }

  /// 成功飞入结果时，让图片区做一次轻微放大回弹。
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

  /// 按首次答对顺序读取某个槽位上已完成的结果词形。
  _ResultData? _getMatchedResultByOrderIndex(int orderIndex) {
    if (orderIndex < 0 || orderIndex >= matchedResultOrderIdList.length) {
      return null;
    }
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

  /// 命中新词形后，先滚动到底部目标结果，再执行飞入成功动画。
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

  /// 根据当前所有空槽选择，判断是否已经精确命中某条合法词形。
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
    List<_ResultData> withLast = resultList
        .where((result) =>
            result.answerOptionIndexMap[lastChangedContentIndex!] == lastSelectedOptionIndex)
        .toList();
    Set<int> resp = {};
    for (int i = 0; i < selectedBlankList.length; i++) {
      if (selectedBlankList[i].contentIndex == lastChangedContentIndex) {
        continue;
      }
      int? selectedOptionIndex = selectedBlankList[i].selectedOption?.index;
      bool isCompatible = withLast.any((result) =>
          result.answerOptionIndexMap[selectedBlankList[i].contentIndex] == selectedOptionIndex);
      if (!isCompatible) {
        resp.add(selectedBlankList[i].contentIndex);
      }
    }
    return resp;
  }

  /// 读取某个视觉空槽当前选中的 option 全局下标。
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

  /// 是否已经完成所有合法词形的收集。
  bool get isAllMatched => resultList.isNotEmpty && matchedResultIdSet.length >= resultList.length;

  /// 当前上方展示的成功词形是否允许播放。
  bool get canPlayCurrentWord =>
      currentMatchedResult != null &&
      currentDisplayResult != null &&
      currentMatchedResult?.id == currentDisplayResult?.id &&
      quizModelConfig?.isStemAudioPermitted != false;

  /// 首次拨出某条合法词形时，先播放 bingo，再自动播放词形音频。
  Future<void> _playFirstMatchFeedback(_ResultData result) async {
    successFeedbackVersion += 1;
    int currentVersion = successFeedbackVersion;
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
    if (!mounted) return;
    if (currentVersion != successFeedbackVersion) return;
    if (currentDisplayResult?.id != result.id) return;

    logStep.trigger = QuizLogTrigger.swipe;
    logStep.endTime = DateTime.now();
    logStep.details = QuizLogStepDetails(target: result.text ?? '', match: result.text ?? '');
    logModel.steps.add(logStep.copyWith());
    if (mounted) widget.listener?.onStep?.call(logModel);
    logStep.startTime = DateTime.now();

    if (isAllMatched) {
      logModel.endTime = DateTime.now();
      widget.listener?.onLogMidwayReport?.call(logModel);
    }

    await _playWordAudio(result, forcePlay: true);
  }

  /// 响应上下按钮，让拨盘按当前滚动方向前进或后退一格。
  void _stepDial(_ContentData contentData, int delta) {
    if (contentData.optionList.isEmpty || contentData.controller == null) {
      return;
    }
    FixedExtentScrollController controller = contentData.controller!;
    _cancelDialSelectionDebounce(contentData.contentIndex);
    _updateDialScrollingState(contentData.contentIndex, true);
    int currentAbsoluteIndex = controller.hasClients
        ? controller.selectedItem
        : _getDialInitialAbsolutePickerIndex(
            contentData,
            contentData.selectedIndex,
          );
    unawaited(controller.animateToItem(
      currentAbsoluteIndex + delta,
      duration: const Duration(milliseconds: 200),
      curve: Curves.linear,
    ));
  }

  /// 播放当前上方展示词形的音频。
  Future<void> playCurrentWordAudio() async {
    if (!mounted) return;
    if (!canPlayCurrentWord) return;
    if (_dialScrollingContentIndexSet.isNotEmpty) return;
    if (isDemo) return;
    _ResultData? result = currentDisplayResult;
    if (result == null) return;
    await _playWordAudio(result);
  }

  /// 播放指定结果词形的音频；自动播放时可跳过当前可点击态校验。
  Future<void> _playWordAudio(_ResultData result, {bool forcePlay = false}) async {
    if (!mounted) return;
    if (isDemo) return;
    if (quizModelConfig?.isStemAudioPermitted == false) return;
    if (!forcePlay) {
      if (!canPlayCurrentWord) return;
      if (currentDisplayResult?.id != result.id) return;
    }
    String audioPath = result.stem?.audioFileUrl ?? result.stem?.audioUrl ?? '';
    if (audioPath.isEmpty) return;

    for (int i = 0; i < resultList.length; i++) {
      resultList[i].videoController?.stopAndReset();
    }

    final double playSpeed = QuizPlayConfig.of(context).playSpeed;
    await _stopWordAudio();
    result.isPlaying = true;
    if (mounted) setState(() {});
    try {
      await audioPlayerEx.playFileOrNetSync(
          filePath: result.stem?.audioFileUrl, url: result.stem?.audioUrl, playbackRate: playSpeed);
    } catch (_) {
    } finally {
      result.isPlaying = false;
      if (mounted) setState(() {});
    }
  }

  /// 停止当前词形视频，并清空播放态。
  Future<void> _stopWordVideo() async {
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

  /// 停止当前词形播放，并清空播放态。
  Future<void> _stopWordAudio() async {
    for (int i = 0; i < resultList.length; i++) {
      resultList[i].isPlaying = false;
    }
    await audioPlayerEx.stop();
    if (mounted) setState(() {});
  }

  /// 构建词形播放按钮；只有成功拨出至少一条词形后才可点击。
  Widget _buildWordPlayButton() {
    bool canPlay = canPlayCurrentWord && _dialScrollingContentIndexSet.isEmpty;
    return Opacity(
      opacity: canPlay ? 1 : 0.5,
      child: IgnorePointer(
        ignoring: !canPlay,
        child: PlayIconButton(
          playing: currentDisplayResult?.isPlaying ?? false,
          testId: '${testType}_play_audio_button',
          testLabel: currentDisplayResult?.text ?? '',
          onTap: () {
            playCurrentWordAudio();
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
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      if (quizModelConfig?.stemIsText != true) _buildImageWidget(),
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
    if (quizModelConfig?.stemIsText == true) return const SizedBox.shrink();
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
    QuizModelStems? currentStem = currentDisplayResult?.stem;
    bool hasConflict = conflictContentIndexSet.isNotEmpty;
    Widget mediaWidget = Container(
      width: 340.wMin,
      height: 340.wMin,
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
        hasConflict ? '未形成合法词形' : '待拨出合法词形',
        style: TextStyle(
          fontSize: 28.wMin,
          color: hasConflict ? quizPlayStyle.cFeedbackErrorText : quizPlayStyle.cTextTertiary,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
    if (currentStem != null) {
      if (quizModelConfig?.stemIsVideo == true || quizModelConfig?.stemIsVideoText == true) {
        String videoPath = currentStem.video?.videoFileUrl ?? currentStem.video?.videoUrl ?? '';
        mediaWidget = AbsorbPointer(
          absorbing: _isSuccessFeedbackPlaying,
          child: TipsVideoWidget(
            key: ValueKey(
                '${currentDisplayResult?.id}_${currentStem.video?.videoFileUrl ?? currentStem.video?.videoUrl ?? ''}_${currentStem.video?.startSeconds}_${currentStem.video?.endSeconds}'),
            width: 340.wMin,
            height: 340.wMin,
            posterPath: currentStem.imageUrl ?? '',
            videoPath: videoPath,
            borderRadius: 20.wMin,
            glossList: currentStem.gloss,
            startSeconds: currentStem.video?.startSeconds,
            endSeconds: currentStem.video?.endSeconds,
            lines: currentStem.video?.lines,
            ass: currentStem.video?.ass,
            translateAss: currentStem.video?.chineseTranslateAss,
            centerPlayTestId: '${testType}_play_audio_button',
            centerPlayTestLabel: currentDisplayResult?.text ?? '',
            overlayPlayTestId: '${testType}_play_audio_button',
            overlayPlayTestLabel: currentDisplayResult?.text ?? '',
            glossTestId: '${testType}_gloss_button',
            glossTestLabel: '释义',
            glossCloseTestId: '${testType}_close_button',
            glossCloseTestLabel: '关闭',
            controller: currentDisplayResult?.videoController,
            onWillPlay: () async {
              await _stopWordAudio();
            },
          ),
        );
      } else {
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
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      scale: _isImageScaling ? 1.04 : 1,
      child: mediaWidget,
    );
  }

  /// 构词骨架展示区。
  Widget _buildContentWidget() {
    List<Widget> children = List.generate(contentList.length, (index) {
      if (!contentList[index].isBlank) {
        return _buildFixedContentWidget(contentList[index]);
      }
      return _buildDialWidget(contentList[index]);
    });
    if (quizModelConfig?.isStemAudioPermitted == true) {
      children.add(Padding(
        padding: EdgeInsets.only(left: 16.wMin),
        child: _buildWordPlayButton(),
      ));
    }
    return Container(
      key: _contentWidgetKey,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.all(16.wMin),
        child: Row(
          spacing: 8.wMin,
          mainAxisSize: MainAxisSize.min,
          children: children,
        ),
      ),
    );
  }

  /// 获取当前片段顶部标题文本，只使用 `categoryName`，没有则不显示。
  List<String> _getContentTitleTexts(_ContentData data) {
    final List<QuizModelGloss> titleGlossList =
        LanguageTextUtils.getLearningLangText(context, data.slot?.categoryName);
    return titleGlossList
        .map((item) => item.text ?? '')
        .where((item) => item.isNotEmpty)
        .toList();
  }

  /// 构建片段顶部标题。
  Widget _buildContentTitleWidget(List<String> titleTexts) {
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

  /// 包装片段标题与主体内容。
  Widget _buildContentItemWithTitle({required _ContentData data, required Widget child}) {
    List<String> titleTexts = _getContentTitleTexts(data);
    if (titleTexts.isEmpty) return child;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildContentTitleWidget(titleTexts),
        SizedBox(height: 4.wMin),
        child,
      ],
    );
  }

  /// 渲染固定词根片段。
  Widget _buildFixedContentWidget(_ContentData data) {
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
    return _buildContentItemWithTitle(
      data: data,
      child: Container(
        height: 325.wMin,
        alignment: Alignment.center,
        padding: EdgeInsets.symmetric(horizontal: 10.wMin, vertical: 4.wMin),
        child: Text(
          data.text ?? '',
          style: TextStyle(
            fontSize: 56.wMin,
            color: quizPlayStyle.cTextPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  /// 渲染单个构词拨盘。
  Widget _buildDialWidget(_ContentData data) {
    if (data.optionList.isEmpty || data.controller == null) {
      return const SizedBox.shrink();
    }
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
    double dialItemExtent = _getDialItemExtent();
    int loopingChildCount = _getDialLoopingChildCount(data);
    bool isConflicted = conflictContentIndexSet.contains(data.contentIndex);
    bool isSuccess = currentMatchedResult != null &&
        !isConflicted &&
        currentMatchedResult!.answerOptionIndexMap[data.contentIndex] == data.selectedOption?.index;

    /// 中间选中框边框颜色。
    Color dialBorderColor = quizPlayStyle.cBorderSubtle;

    /// 中间选中框背景颜色。
    Color dialBackgroundColor = quizPlayStyle.cSurfaceLayerElevated;

    if (isConflicted) {
      dialBorderColor = quizPlayStyle.cSurfaceError.withValues(alpha: 0.4);
      dialBackgroundColor = quizPlayStyle.cSurfaceError.withValues(alpha: 0.1);
    } else if (isSuccess) {
      dialBorderColor = quizPlayStyle.cSurfaceSuccess.withValues(alpha: 0.4);
      dialBackgroundColor = quizPlayStyle.cSurfaceSuccess.withValues(alpha: 0.1);
    }
    return _buildContentItemWithTitle(
      data: data,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 20.wMin),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24.wMin),
          border: Border.all(width: 1.wMin, color: quizPlayStyle.cBorderThin),
          color: quizPlayStyle.cSurfaceLayerBase,
        ),
        child: IntrinsicWidth(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDialIconWidget(
                image: 'assets/images/icon_arrow_up.png',
                testId: '${testType}_dial_up_button_${data.contentIndex}',
                onTap: () {
                  _stepDial(data, -1);
                },
              ),
              SizedBox(
                height: 200.wMin,
                width: _getOptionWidth(data.optionList),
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
                        color: dialBackgroundColor,
                        border: Border.all(width: 1.wMin, color: dialBorderColor),
                      ),
                    ),
                    onSelectedItemChanged: (index) {
                      if (_dialNormalizingContentIndexSet.contains(data.contentIndex) ||
                          _dialPlaceholderRebasingContentIndexSet.contains(data.contentIndex)) {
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
                      return AnimatedBuilder(
                        animation: data.controller!,
                        builder: (context, child) {
                          double currentPickerIndex;
                          if (data.controller!.hasClients) {
                            currentPickerIndex = data.controller!.offset / dialItemExtent;
                          } else {
                            currentPickerIndex = _getDialInitialAbsolutePickerIndex(
                              data,
                              data.selectedIndex,
                            ).toDouble();
                          }
                          double itemDistance = (index - currentPickerIndex).abs();
                          double shrinkProgress = itemDistance.clamp(0.0, 1.0).toDouble();
                          double fontSize = 56.wMin - ((56.wMin - 28.wMin) * shrinkProgress);
                          Color textColor = quizPlayStyle.cTextPrimary;
                          if (isSuccess && optionIndex == data.selectedIndex) {
                            textColor = quizPlayStyle.cSurfaceSuccess;
                          }
                          return Center(
                            child: Container(
                              width: double.infinity,
                              height: double.infinity,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16.wMin),
                              ),
                              child: _buildOptionDisplayWidget(
                                data.optionList[optionIndex].text,
                                fontSize: fontSize,
                                color: textColor,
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
                image: 'assets/images/icon_arrow_down.png',
                testId: '${testType}_dial_down_button_${data.contentIndex}',
                onTap: () {
                  _stepDial(data, 1);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 渲染拨盘中单个 option 的内容，空字符串用短横占位表达。
  Widget _buildOptionDisplayWidget(String? text, {required double fontSize, required Color color}) {
    String value = text ?? '';
    if (value.isNotEmpty) {
      return Text(
        value,
        style: TextStyle(
          fontSize: fontSize,
          color: color,
          fontWeight: FontWeight.w600,
          fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
        ),
      );
    }
    return Container(
      width: 48.wMin,
      height: 8.wMin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(99),
        color: color,
      ),
    );
  }

  /// 获取选项最宽的视觉宽度，空字符串维持最小宽度。
  double _getOptionWidth(List<_OptionData> options) {
    if (options.isEmpty) return 80.wMin;
    double maxWidth = 48.wMin;
    TextStyle textStyle = TextStyle(fontSize: 56.wMin, fontWeight: FontWeight.w600);
    TextDirection textDirection = Directionality.maybeOf(context) ?? TextDirection.ltr;
    for (int i = 0; i < options.length; i++) {
      String text = options[i].text ?? '';
      if (text.isEmpty) continue;
      TextPainter textPainter = TextPainter(
          text: TextSpan(text: text, style: textStyle), maxLines: 1, textDirection: textDirection)
        ..layout();
      if (textPainter.width > maxWidth) {
        maxWidth = textPainter.width;
      }
    }
    return ((maxWidth + 24.wMin).clamp(90.wMin, double.infinity)).toDouble();
  }

  /// 单个拨盘的上下按钮。
  Widget _buildDialIconWidget(
      {required String image, required String testId, void Function()? onTap}) {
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
          package: 'quiz_play',
          height: 24.wMin,
          color: quizPlayStyle.cTextTertiary,
        ),
      ),
    );
  }

  /// 底部结果区。
  Widget _buildResultWidget() {
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.only(
        left: 90.wMin,
        right: 90.wMin,
        top: 10.wMin,
        bottom: 32.wMin + MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: quizPlayStyle.cBorderDefault, width: 1.wMin)),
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
                      '已拨出 ${matchedResultIdSet.length}/${resultList.length}',
                      style: TextStyle(
                          fontSize: 24.wMin,
                          fontWeight: FontWeight.w500,
                          color: quizPlayStyle.cTextPrimary),
                    ),
                    SizedBox(width: 24.wMin),
                    Text(
                      '把所有合法词形都拨出来',
                      style: TextStyle(
                          fontSize: 24.wMin,
                          fontWeight: FontWeight.w400,
                          color: quizPlayStyle.cTextSecondary),
                    ),
                  ],
                ),
                SizedBox(height: 6.wMin),
                IgnorePointer(
                  ignoring: _isRunningSuccessResultSequence,
                  child: ScrollConfiguration(
                    behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
                    child: SingleChildScrollView(
                      padding: EdgeInsets.symmetric(vertical: 2.wMin),
                      scrollDirection: Axis.horizontal,
                      physics: _isRunningSuccessResultSequence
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
    );
  }

  /// 页面级飞入结果层；动画结束前由它承接“构词骨架 -> 结果区”的移动视觉。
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

  /// 底部单条完成顺序槽位；优先展示第 N 次答对的词形。
  Widget _buildResultSlotWidget(int index) {
    _ResultData? result = _getMatchedResultByOrderIndex(index);
    if (result == null) {
      return KeyedSubtree(
        key: _getResultSlotKey(index),
        child: _buildPendingResultCard(index: index),
      );
    }
    bool isAnimating = _animatingResultIdSet.contains(result.id);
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

    /// 已完成结果的边框透明度；当前展示中的词形更亮。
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
                child: Image.asset('assets/images/icon_success_min.png', package: 'quiz_play'),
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
                      color: quizPlayStyle.cTextPrimary),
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
                      '${index + 1}',
                      minFontSize: 4,
                      style: TextStyle(
                          fontSize: 24.wMin,
                          fontWeight: FontWeight.w500,
                          color: quizPlayStyle.cTextDisabled),
                    ),
                  ),
                ),
              ),
              Container(
                width: 180.wMin,
                height: 18.wMin,
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(99),
                    color: quizPlayStyle.cSurfaceLayerElevated),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StemSegmentData {
  /// 当前片段原始文本。
  String text;

  /// 当前片段是否为可拨动空槽。
  bool isBlank;

  /// 当前空槽对应的后端 position。
  int? position;

  _StemSegmentData({required this.text, this.isBlank = false, this.position});
}

class _ContentData {
  /// 当前片段在主骨架中的下标。
  int contentIndex;

  /// 当前片段原始文本；固定片段直接展示，空槽时保留占位串。
  String? text;

  /// 当前片段用于绑定 `slot` 的真实词素文本。
  String? resolvedText;

  /// 当前片段是否为可拨动空槽。
  bool isBlank;

  /// 当前空槽对应的后端 position。
  int? position;

  /// 当前选中的本地下标，`-1` 表示待拨。
  int selectedIndex = -1;

  /// 当前空槽可用的候选项列表。
  List<_OptionData> optionList;

  /// 当前空槽对应的滚轮控制器。
  FixedExtentScrollController? controller;

  /// 当前空槽是否仍需保留初始“待拨”占位项。
  bool hasPendingPlaceholder = false;

  /// 当前片段绑定到的词素 `slot`。
  QuizModelStemSlot? slot;

  /// 当前空槽选中的候选项。
  _OptionData? get selectedOption {
    if (selectedIndex < 0 || selectedIndex >= optionList.length) return null;
    return optionList[selectedIndex];
  }

  _ContentData({
    required this.contentIndex,
    this.text,
    this.resolvedText,
    this.isBlank = false,
    this.position,
    this.optionList = const [],
  });
}

class _OptionData {
  /// 展示给用户的 option 文本，允许为空字符串。
  String? text;

  /// option 在原始 options 数组中的全局下标。
  int index;

  _OptionData({this.text, required this.index});
}

class _ResultData {
  /// 本地唯一 id，用于去重与状态跟踪。
  String id;

  /// 对应的原始合法 stem。
  QuizModelStems? stem;

  /// 结果区与标题区展示的正确单词，优先取 `stem.altText`。
  String? text;

  /// 按 `stem.text + option.text` 直接合成的运行时字符串。
  String? composedText;

  /// `视觉空槽下标 -> option 全局下标` 的正确答案映射。
  Map<int, int> answerOptionIndexMap;

  /// 当前词形是否已经被用户成功拨出。
  bool isMatched = false;

  /// 当前词形音频是否正在播放。
  bool isPlaying = false;

  TipsVideoWidgetController? videoController;

  _ResultData({
    required this.id,
    this.stem,
    this.text,
    this.composedText,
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

  /// 当前结果是否仍是顶部展示词形，用于保持边框亮度一致。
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
