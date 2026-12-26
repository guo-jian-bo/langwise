import 'dart:async';
import 'dart:math';

import 'package:audio_player_ex/audio_player_ex.dart';
import 'package:common_utils/common_utils.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:quiz_play/component/play_icon_button.dart';
import 'package:quiz_play/utils/config.dart';
import 'package:quiz_play/utils/utils.dart';
import 'package:ui_essentials/ui_essentials.dart';

import '../component/successful_pairing_widget.dart';
import '../models/quiz_operation_steps_model.dart';
import '../quiz_play.dart';
import '../utils/singleton_play_file_or_net.dart';

class ParticleDragSpellingWords extends StatefulWidget {
  final QuizModel? data;
  final QuizPlayListener? listener;

  /// 砸单词 随机散开 然后进行拖动组合 单词拼装
  const ParticleDragSpellingWords({super.key, this.listener, this.data});

  @override
  State<ParticleDragSpellingWords> createState() =>
      _ParticleDragSpellingWordsState();
}

class _ParticleDragSpellingWordsState extends State<ParticleDragSpellingWords> {
  @override
  Widget build(BuildContext context) {
    return Container(
      // padding: EdgeInsets.only(top: 100),
      child: _ParticleDragSpellingWordsAnimation(
        listener: widget.listener,
        data: widget.data,
      ),
    );
  }
}

class _ParticleDragSpellingWordsAnimation extends StatefulWidget {
  final QuizModel? data;
  final QuizPlayListener? listener;
  const _ParticleDragSpellingWordsAnimation({this.listener, this.data});

  @override
  State<_ParticleDragSpellingWordsAnimation> createState() =>
      __ParticleDragSpellingWordsAnimationState();
}

class __ParticleDragSpellingWordsAnimationState
    extends State<_ParticleDragSpellingWordsAnimation>
    with TickerProviderStateMixin {
  /// 日志
  QuizLogModel logModel = QuizLogModel();
  QuizLogStepModel logStep = QuizLogStepModel();

  /// 错误次数
  int errorCount = 0;

  final List<Color> _letterColors = [
    const Color(0xffF87171),
    const Color(0xffFCD34D),
    const Color(0xff2DD4BF),
    const Color(0xff8B5CF6),
    const Color(0xffE879F9),
    const Color(0xff60A5FA),
  ];

  QuizModelConfig quizModelConfig = QuizModelConfig();
  String stemImagePath = "";
  String stemImageFilePath = "";
  String? stemAudio;
  String? stemFileAudio;
  QuizModelVideo? stemVideo;
  List<QuizModelGloss?>? gloss;
  TipsVideoWidgetController? stemVideoController;

  bool stemIsPlaying = false;
  String _word = "";
  final GlobalKey mainkey = GlobalKey();
  List<QuizModelStems> stemsAllData = [];
  int currentIndex = -1;
  late AnimationController _controller;
  late List<Animation<Offset>> _animations;
  final List<Offset> _initialPositions = [];
  final Random _random = Random();
  late double _parentWidth;
  late double _parentHeight;
  double _letterHeight = 70.wMin;
  List<double> _letterWidthList = [];
  final List<GlobalKey> _letterKeyList = [];
  final List<_PlacedScatter> _usedPositions = [];
  final Map<int, List<Offset>> _scatterRemainingVisiblePoints = {};
  List<int> _scatterPaintOrder = const [];
  final List<Offset> _currentPositions = [];

  late AnimationController _imgController;
  Animation<Offset>? _imgAnimation;

  /// 图片位置
  Offset imgPos = Offset(0, -130.wMin);

  double allScale = 1;

  final List<_ParticleDragSpellingWordsData> dataState = [];

  bool isPad = false;

  bool setDataFlag = true;
  int _stemMediaSession = 0;
  int _letterAudioSession = 0;

  /// 用户开始拖拽的字母的初始位置
  Offset userDragLetterCurrent = Offset.zero;
  Offset _dragStartGlobal = Offset.zero;
  bool _dragPassedThreshold = false;
  static const double _dragThreshold = 6.0;

  /// 动画执行中 不允许拖拽
  bool letterAnimationFlag = false;

  /// 成功后显示成功动画
  bool showSuccessAnimation = false;
  bool _videoLocked = false;

  StreamSubscription<QuizStateType>? stateController;

  AudioPlayerEx audioPlayerEx = AudioPlayerEx(businessKey: QuizAudioErrorMonitor.instance.businessKey);

  @override
  void initState() {
    super.initState();

    // 初始化动画控制器
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    _imgController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    if (widget.data != null) {
      setParamData();
      setLocalData();
      logModel.startTime = DateTime.now();
      if (mounted) widget.listener?.onStep?.call(logModel);
    }
  }

  void setParamData() {
    if (widget.data == null) return;
    logModel.exerciseId = widget.data?.uid;
    List<QuizModelStems?>? stems = widget.data?.stems;
    quizModelConfig = widget.data?.config ?? QuizModelConfig();
    // quizModelConfig.stemDisplay = "IMAGE_TEXT";
    // quizModelConfig.stemAudio = true;
    if (stems == null) return;
    stemsAllData.clear();
    for (int i = 0; i < stems.length; i++) {
      if (stems[i] == null) continue;
      stemsAllData.add(stems[i]!);
    }
  }

  void setLocalData() {
    _letterAudioSession++;
    currentIndex++;
    if (currentIndex >= stemsAllData.length) {
      _videoLocked = true;
      logModel.endTime = DateTime.now();
      if (mounted) widget.listener?.onFinish?.call(logModel);
      return;
    }
    _videoLocked = false;
    showSuccessAnimation = false;
    _letterKeyList.clear();
    _letterWidthList.clear();
    _usedPositions.clear();
    _currentPositions.clear();
    _initialPositions.clear();
    if (mounted) setState(() {});
    QuizModelStems current = stemsAllData[currentIndex];
    String currentText = current.text ?? "";
    if (ObjectUtil.isEmptyString(currentText)) {
      setLocalData();
      return;
    }
    stemImagePath = current.imageUrl ?? "";
    stemImageFilePath = current.imageFileUrl ?? "";
    stemAudio = current.audioUrl;
    stemFileAudio = current.audioFileUrl;
    stemVideo = current.video;
    gloss = current.gloss;
    unawaited(stemVideoController?.release());
    stemVideoController =
        quizModelConfig.stemIsVideo ? TipsVideoWidgetController() : null;

    // 该题型是拼写单词，去掉不可见空白，避免出现“少一个字母”的感知问题。
    _word = currentText.replaceAll(RegExp(r'\s+'), '');
    // _word = "telecommunications";
    for (int i = 0; i < _word.length; i++) {
      _letterKeyList.add(GlobalKey());
    }
    if (mounted) setState(() {});
    init();
  }

  void init() {
    if (!setDataFlag) return;
    setDataFlag = false;
    if (mounted) setState(() {});
    final int mediaSession = ++_stemMediaSession;
    if (mounted) {
      _controller.reset();
      _imgController.reset();
    }

    _letterWidthList.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || mediaSession != _stemMediaSession) return;

      stateListener();
      isPad = MediaQuery.of(context).size.shortestSide >= 600;
      if (quizModelConfig.stemIsVideo) {
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          if (!mounted || mediaSession != _stemMediaSession) return;
          await _preloadStemVideo();
          if (!mounted || mediaSession != _stemMediaSession) return;
          playNetStemAudio(play: quizModelConfig.isStemAudioPermitted);
        });
      } else {
        playNetStemAudio(play: quizModelConfig.isStemAudioPermitted);
      }

      for (int i = 0; i < _letterKeyList.length; i++) {
        RenderBox? ren =
            _letterKeyList[i].currentContext?.findRenderObject() as RenderBox?;
        if (ren == null) {
          _letterWidthList.add(50);
          _letterHeight = 70;
        } else {
          _letterWidthList.add(ren.size.width);
          _letterHeight =
              _letterHeight < ren.size.height ? ren.size.height : _letterHeight;
        }
      }
      final RenderBox box =
          mainkey.currentContext?.findRenderObject() as RenderBox;
      final size = box.size;

      _parentWidth = size.width;
      _parentHeight = size.height;

      imgPos = Offset((_parentWidth - 441.wMin) / 2, imgPos.dy);

      _imgAnimation = Tween<Offset>(
              begin: imgPos,
              end: Offset((_parentWidth - 441.wMin) / 2, -280.wMin))
          .animate(
        CurvedAnimation(
          parent: _imgController,
          curve: Curves.linear,
          reverseCurve: const _ParticeDragElasticInCurve(),
        ),
      );

      _calculateInitialPositions();
      if (mounted) _imgController.forward();
      await Future.delayed(const Duration(seconds: 1));
      if (mounted) _imgController.reverse();
      await Future.delayed(const Duration(milliseconds: 150));
      _startScatterAnimation();
    });
  }

  void stateListener() {
    stateController?.cancel();
    stateController = QuizPlayConfig.of(context)
        .stateController
        ?.stream
        .listen((state) async {
      if (state == QuizStateType.pauseAllState) {
        await _stopStemMedia();
      }
    });
  }

  Future<void> _preloadStemVideo() async {
    if (!quizModelConfig.stemIsVideo) return;
    await stemVideoController?.preload();
  }

  Future<void> playNetStemVideo(
      {bool play = true, void Function()? onRes}) async {
    if (QuizPlayConfig.of(context).isDemo) {
      onRes?.call();
      return;
    }
    if (!play) {
      onRes?.call();
      return;
    }
    await _stopStemMedia();
    stemIsPlaying = true;
    if (mounted) setState(() {});
    try {
      await stemVideoController?.preload();
      await stemVideoController?.playOnce();
    } finally {
      stemIsPlaying = false;
      if (mounted) setState(() {});
      onRes?.call();
    }
  }

  Future<void> _stopStemMedia() async {
    stemIsPlaying = false;
    if (mounted) setState(() {});
    try {
      await audioPlayerEx.stop();
    } catch (_) {}
    try {
      await stemVideoController?.stopAndReset();
    } catch (_) {}
  }

  void _calculateInitialPositions() {
    double allW = 0;
    for (int i = 0; i < _letterWidthList.length; i++) {
      allW += _letterWidthList[i];
    }

    // 计算字母的初始紧挨位置
    double startX = (_parentWidth - allW) / 2;

    _initialPositions.clear();
    _currentPositions.clear();
    dataState.clear();
    for (int i = 0; i < _word.length; i++) {
      Offset pos = Offset(startX, 180.wMin);
      if (!quizModelConfig.isImageText && !quizModelConfig.stemIsVideo) {
        pos = Offset(startX, 0);
      }

      _initialPositions.add(pos);
      _currentPositions.add(_initialPositions[i]);

      startX += _letterWidthList[i]; // 这里有问题

      dataState.add(_ParticleDragSpellingWordsData(
        completeColor: generateLetterColor(i),
        isComplete: _word[i].trim().isEmpty,
      ));
    }

    double prevLetterRightEdge = startX;
    for (int i = 0; i < _letterWidthList.length; i++) {
      double currentLetterLeftEdge = prevLetterRightEdge;
      double currentLetterRightEdge =
          currentLetterLeftEdge + _letterWidthList[i];
      prevLetterRightEdge = currentLetterRightEdge;
    }

    _generateRandomAnimations();
    if (mounted) setState(() {});
  }

  Color generateLetterColor(int index) {
    return _letterColors[index % _letterColors.length];
  }

  double _displayLetterWidth(int index) {
    final double measuredWidth =
        _letterWidthList.isEmpty ? 50 : _letterWidthList[index];
    final double spreadInWidth = _spreadInWidth();
    return max(measuredWidth, spreadInWidth);
  }

  double _spreadInWidth() {
    if (!mounted) return 150.wMin;
    final EdgeInsets screenPadding = MediaQuery.of(context).padding;
    final double maxWidth =
        max(0.0, _parentWidth - screenPadding.left - screenPadding.right);
    if (maxWidth <= 0) return 150.wMin;
    return min(150.wMin, maxWidth);
  }

  double _displayLetterHeight() {
    if (!mounted) return _letterHeight;
    return _letterHeight *
        QuizPlayConfig.of(context).quizPlayStyle.fontSizeMultiple;
  }

  Rect _movementBoundsForLetter(int index) {
    if(!mounted) return Rect.zero;
    final EdgeInsets screenPadding = MediaQuery.of(context).padding;
    final double letterWidth = _displayLetterWidth(index);
    final double letterHeight = _displayLetterHeight();
    final double minDx = screenPadding.left;
    final double maxDx = max(minDx, _parentWidth - letterWidth - screenPadding.right);
    final double minDy = -_parentHeight / 2 + screenPadding.top;
    final double maxDy =
        max(minDy, _parentHeight / 2 - letterHeight - screenPadding.bottom);
    return Rect.fromLTRB(minDx, minDy, maxDx, maxDy);
  }

  Rect _scatterBoundsForLetter(int index) {
    final Rect movement = _movementBoundsForLetter(index);
    final double insetX = 200.wMin;
    final double insetY = 100.wMin;
    final double minExtentX = max(40.wMin, min(200.wMin, movement.width));
    final double minExtentY = max(40.wMin, min(160.wMin, movement.height));
    final double maxInsetX = max(0.0, (movement.width - minExtentX) / 2);
    final double maxInsetY = max(0.0, (movement.height - minExtentY) / 2);
    final double effInsetX = min(insetX, maxInsetX);
    final double effInsetY = min(insetY, maxInsetY);
    final double left = movement.left + effInsetX;
    final double right = movement.right - effInsetX;
    final double top = movement.top + effInsetY;
    final double bottom = movement.bottom - effInsetY;
    return Rect.fromLTRB(left, top, right, bottom);
  }

  void _generateRandomAnimations() {
    _usedPositions.clear();
    _scatterRemainingVisiblePoints.clear();
    _scatterPaintOrder = const [];
    final List<Animation<Offset>> animations = [];
    final List<Rect> finalRects = List<Rect>.filled(_word.length, Rect.zero);
    for (int index = 0; index < _word.length; index++) {
      final initial = _initialPositions[index];
      final Rect bounds = _scatterBoundsForLetter(index);

      final Offset clampedInitial = Offset(
        initial.dx.clamp(bounds.left, bounds.right).toDouble(),
        initial.dy.clamp(bounds.top, bounds.bottom).toDouble(),
      );
      final Offset offset =
          _pickScatterOffset(index, bounds, fallback: clampedInitial);
      final Offset jitter = _scatterJitter(index);
      final Offset jitteredOffset = Offset(
        (offset.dx + jitter.dx).clamp(bounds.left, bounds.right).toDouble(),
        (offset.dy + jitter.dy).clamp(bounds.top, bounds.bottom).toDouble(),
      );

      final Rect placedRect = _letterRectAt(index, jitteredOffset);
      for (final entry in _scatterRemainingVisiblePoints.entries) {
        entry.value.removeWhere(placedRect.contains);
      }
      _scatterRemainingVisiblePoints[index] =
          _visibilityProbePoints(placedRect);

      _usedPositions.add(_PlacedScatter(index: index, position: jitteredOffset));
      finalRects[index] = placedRect;

      animations.add(
        Tween<Offset>(
          begin: Offset.zero,
          end: Offset(
            (jitteredOffset.dx - initial.dx) / 100,
            (jitteredOffset.dy - initial.dy) / 100,
          ),
        ).animate(
          CurvedAnimation(
            parent: _controller,
            curve: Curves.easeOut,
          ),
        ),
      );
    }
    _animations = animations;
    final List<int> order = List<int>.generate(_word.length, (i) => i);
    final List<int> depth = List<int>.filled(_word.length, 0);
    for (int i = 0; i < _word.length; i++) {
      int d = 0;
      for (int j = 0; j < _word.length; j++) {
        if (i == j) continue;
        if (finalRects[j].contains(finalRects[i].topLeft) &&
            finalRects[j].contains(finalRects[i].bottomRight)) {
          d++;
        }
      }
      depth[i] = d;
    }
    order.sort((a, b) => depth[a].compareTo(depth[b]));
    _scatterPaintOrder = order;
  }

  Rect _letterRectAt(int index, Offset position) {
    final double height = _displayLetterHeight();
    return Rect.fromLTWH(
      position.dx,
      position.dy,
      _displayLetterWidth(index),
      height,
    );
  }

  Rect _initialSlotRectAt(int index, Offset position) {
    final double width = _letterWidthList.isEmpty ? 50 : _letterWidthList[index];
    final double height = _displayLetterHeight();
    return Rect.fromLTWH(position.dx, position.dy, width, height);
  }

  List<Offset> _visibilityProbePoints(Rect rect) {
    final double insetX = max(2.0, min(10.0, rect.width * 0.12));
    final double insetY = max(2.0, min(10.0, rect.height * 0.12));
    final Offset c = rect.center;
    return <Offset>[
      c,
      Offset(rect.left + insetX, rect.top + insetY),
      Offset(rect.right - insetX, rect.top + insetY),
      Offset(rect.left + insetX, rect.bottom - insetY),
      Offset(rect.right - insetX, rect.bottom - insetY),
      Offset(c.dx, rect.top + insetY),
      Offset(c.dx, rect.bottom - insetY),
      Offset(rect.left + insetX, c.dy),
      Offset(rect.right - insetX, c.dy),
    ];
  }

  Offset _scatterJitter(int index) {
    final int ax = ((index * 37) % 7) - 3;
    final int ay = ((index * 91) % 7) - 3;
    return Offset(ax * 2.wMin, ay * 2.wMin);
  }

  Offset _pickScatterOffset(int index, Rect bounds, {required Offset fallback}) {
    if (bounds.width <= 1 || bounds.height <= 1) return fallback;

    final List<Rect> initialRects = List<Rect>.generate(
      _initialPositions.length,
      (i) => _initialSlotRectAt(i, _initialPositions[i]),
    );

    final List<_ScatterRules> stages = const [
      _ScatterRules(allowOverlapWithScattered: false, allowOverlapWithImage: false),
      _ScatterRules(allowOverlapWithScattered: true, allowOverlapWithImage: false),
      _ScatterRules(allowOverlapWithScattered: true, allowOverlapWithImage: true),
    ];

    final List<double> paddings = [12.wMin, 6.wMin, 0];
    const int candidatesPerRound = 90;
    const int chooseAmongTop = 1;

    Offset best = fallback;

    for (final rules in stages) {
      for (final padding in paddings) {
        final List<_ScatterCandidate> candidates = [];
        for (int i = 0; i < candidatesPerRound; i++) {
          final dx = bounds.left + _random.nextDouble() * bounds.width;
          final dy = bounds.top + _random.nextDouble() * bounds.height;
          final Offset p = Offset(dx, dy);
          final double score = _scatterSpreadScore(
            index,
            p,
            bounds: bounds,
            padding: padding,
            rules: rules,
            initialRects: initialRects,
          );
          if (score.isFinite) {
            candidates.add(_ScatterCandidate(position: p, score: score));
          }
        }

        if (candidates.isEmpty) continue;

        candidates.sort((a, b) => b.score.compareTo(a.score));
        final int take = min(chooseAmongTop, candidates.length);
        final _ScatterCandidate picked = candidates[_random.nextInt(take)];
        best = picked.position;

        return best;
      }
    }

    return best;
  }

  double _scatterSpreadScore(
    int index,
    Offset position, {
    required Rect bounds,
    required double padding,
    required _ScatterRules rules,
    required List<Rect> initialRects,
  }) {
    if (position.dx < bounds.left ||
        position.dx > bounds.right ||
        position.dy < bounds.top ||
        position.dy > bounds.bottom) {
      return -double.infinity;
    }

    final Rect rect = _letterRectAt(index, position);
    for (final entry in _scatterRemainingVisiblePoints.entries) {
      final List<Offset> points = entry.value;
      if (points.isNotEmpty && points.every(rect.contains)) {
        return -double.infinity;
      }
    }
    final double protectPadding = max(2.wMin, min(6.wMin, padding));
    for (final initialRect in initialRects) {
      final Rect inflated = protectPadding == 0
          ? initialRect
          : initialRect.inflate(protectPadding);
      if (rect.overlaps(inflated)) {
        return -double.infinity;
      }
    }

    final Offset center =
        Offset(rect.left + rect.width / 2, rect.top + rect.height / 2);

    double minCenterDist = double.infinity;
    double overlapAreaWithScattered = 0;

    for (final used in _usedPositions) {
      final Rect usedRect = _letterRectAt(used.index, used.position);
      final Offset usedCenter = Offset(
        usedRect.left + usedRect.width / 2,
        usedRect.top + usedRect.height / 2,
      );
      minCenterDist = min(minCenterDist, (center - usedCenter).distance);

      final Rect inflated =
          padding == 0 ? usedRect : usedRect.inflate(padding);
      final Rect intersection = rect.intersect(inflated);
      if (!intersection.isEmpty) {
        final double usedArea = usedRect.width * usedRect.height;
        final double rectArea = rect.width * rect.height;
        final double interArea = intersection.width * intersection.height;
        final bool fullyCoversUsed = rect.contains(usedRect.topLeft) &&
            rect.contains(usedRect.bottomRight);
        final bool overlapAlmostAllUsed =
            usedArea > 0 && (interArea / usedArea) >= 0.98;
        final double minArea = min(usedArea, rectArea);
        final bool overlapTooDeep = minArea > 0 && (interArea / minArea) >= 0.90;
        if (fullyCoversUsed || overlapAlmostAllUsed || overlapTooDeep) {
          return -double.infinity;
        }
        if (!rules.allowOverlapWithScattered) {
          return -double.infinity;
        }
        overlapAreaWithScattered += intersection.width * intersection.height;
      }
    }

    if (_usedPositions.isEmpty) {
      minCenterDist = 0;
    }

    double overlapAreaWithImage = 0;
    final bool hasImage = quizModelConfig.isImageText || quizModelConfig.stemIsVideo;
    if (hasImage) {
      final Rect imageRect =
          Rect.fromLTWH(imgPos.dx, imgPos.dy - 441.wMin / 2, 441.wMin, 441.wMin)
              .inflate(protectPadding);
      final Rect intersection = rect.intersect(imageRect);
      if (!intersection.isEmpty) {
        if (!rules.allowOverlapWithImage) {
          return -double.infinity;
        }
        overlapAreaWithImage += intersection.width * intersection.height;
      }
    }

    final double spread = minCenterDist.isFinite ? minCenterDist : 0;
    final double overlapPenalty =
        (overlapAreaWithScattered * 0.02) + (overlapAreaWithImage * 0.01);
    return spread - overlapPenalty;
  }

  bool get isLandscape =>
      MediaQuery.of(context).orientation == Orientation.landscape;

  void _onDragUpdate(int index, DragUpdateDetails details) {
    if (dataState[index].isComplete) return;
    if (!dataState[index].spreadOut) return;

    if (!_dragPassedThreshold &&
        (details.globalPosition - _dragStartGlobal).distance >= _dragThreshold) {
      _dragPassedThreshold = true;
    }

    double offsetX = details.delta.dx;
    double offsetY = details.delta.dy;

    RenderBox? mainRen =
        mainkey.currentContext?.findRenderObject() as RenderBox?;
    if (mainRen == null) return;

    // 当前展示位置 = 逻辑位置 + 动画偏移（原点为 Alignment.centerLeft）
    final Offset animOffset = _animations[index].value * 100;
    final Offset displayNow = _currentPositions[index] + animOffset;
    final Offset displayProposed = displayNow + Offset(offsetX, offsetY);

    final Rect bounds = _movementBoundsForLetter(index);

    final double clampedDx = displayProposed.dx.clamp(bounds.left, bounds.right);
    final double clampedDy = displayProposed.dy.clamp(bounds.top, bounds.bottom);

    // 更新位置
    if (mounted) {
      setState(() {
        // 回写到逻辑位置（减去动画偏移）
        _currentPositions[index] = Offset(clampedDx, clampedDy) - animOffset;
      });
    }
  }

  void _onDragEnd(int index, DragEndDetails details) async {
    if (dataState[index].isComplete) return;
    if (!dataState[index].spreadOut) return;

    if (mounted) {
      setState(() {
        dataState[index].isMove = false;
      });
    }

    // 轻触或微小抖动不触发匹配判定，避免“点一下就飞走”。
    if (!_dragPassedThreshold) return;

    /// 获取拖拽结束后的实际位置
    final Offset globalOffset = details.globalPosition;
    final RenderBox box = context.findRenderObject() as RenderBox;
    final Offset localOffset = box.globalToLocal(globalOffset);

    final Offset centerOffset = Offset(0, _parentHeight / 2);

    int completedIndex = -1;
    for (int i = 0; i < _word.length; i++) {
      if (_word[i] == _word[index] && !dataState[i].isComplete) {
        // 将初始位置转换为全局坐标
        Offset targetPosition = centerOffset + _initialPositions[i];
        bool res = getOverlapping(i, targetPosition, localOffset);
        if (res) {
          swapElements(_initialPositions, index, i);
          dataState[index].spreadOut = false;
          dataState[index].spreadIn = false;
          if (mounted) setState(() {});
          itemComplete(index);
          completedIndex = i;
          break;
        }
      }
    }
    if (completedIndex != -1) return;

    double localWidth = _letterWidthList[index];

    // 遍历 _initialPositions 并判断是否碰到目标位置的宽高范围
    for (int i = 0; i < _initialPositions.length; i++) {
      // 获取每个目标位置（加上偏移量）
      Offset item = centerOffset + _initialPositions[i];

      // 获取目标矩形的宽度和高度
      double targetWidth = _letterWidthList[i]; // 字母的宽度

      // 目标矩形的四个边界
      double left = item.dx;
      double top = item.dy;
      double right = item.dx + targetWidth;
      double bottom = item.dy + _letterHeight;

      // 判断 localOffset 是否与目标矩形发生碰撞
      bool isHorizontalOverlap = (localOffset.dx + localWidth >= left &&
          localOffset.dx - localWidth <= right);
      bool isVerticalOverlap =
          (localOffset.dy + _letterHeight >= top && localOffset.dy <= bottom);

      // 判断是否有水平或垂直方向的重叠
      if (isHorizontalOverlap && isVerticalOverlap) {
        // i代表触碰到的字母
        logStep.endTime = DateTime.now();
        logStep.details = QuizLogStepDetails(
          target: _word[index],
          match: _word[i],
        );
        logModel.steps.add(logStep.copyWith());
        if (mounted) widget.listener?.onStep?.call(logModel);
        errorCount++;
        widget.listener?.onErrorCount?.call(errorCount);
        itemError(index);
        return;
      }
    }
  }

  void swapElements(List list, int index1, int index2) {
    var temp = list[index1];
    list[index1] = list[index2];
    list[index2] = temp;
  }

  bool getOverlapping(int index, Offset targetPosition, Offset localOffset) {
    double localWidth = _letterWidthList[index] * 2;
    double localHeight = _letterHeight;
    double left = targetPosition.dx;
    double top = targetPosition.dy;
    double right = targetPosition.dx + localWidth;
    double bottom = targetPosition.dy + localHeight;
    bool isHorizontalOverlap =
        (localOffset.dx + localWidth / 2 >= left && localOffset.dx <= right);
    bool isVerticalOverlap =
        (localOffset.dy + localHeight >= top && localOffset.dy <= bottom);
    if (isHorizontalOverlap && isVerticalOverlap) {
      return true;
    }
    return false;
  }

  /// 如果距离小于阈值，用动画移动到目标位置
  void itemComplete(int index) {
    logStep.endTime = DateTime.now();
    logStep.details = QuizLogStepDetails(
      target: _word[index],
      match: _word[index],
    );
    logModel.steps.add(logStep.copyWith());
    if (mounted) widget.listener?.onStep?.call(logModel);
    logStep.startTime = DateTime.now();

    final AnimationController matchController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300), // 动画时长
    );

    final Animation<Offset> animation = Tween<Offset>(
      begin: _currentPositions[index],
      end: _initialPositions[index] - _animations[index].value * 100,
    ).animate(CurvedAnimation(
      parent: matchController,
      curve: Curves.easeOut,
    ));

    matchController.addListener(() {
      if (mounted) {
        setState(() {
          // 更新字母位置
          _currentPositions[index] = animation.value;
        });
      }
    });

    matchController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        matchController.dispose();
        // 标记为已匹配
        if (mounted) {
          setState(() {
            dataState[index].completeColor =
                QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary;
          });
        }
        Future.delayed(const Duration(milliseconds: 300), () {
          if (mounted) {
            setState(() {
              dataState[index].isComplete = true;
            });
          }
          getAllComplete();
        });
      }
    });
    // 开启动画

    if (mounted) {
      matchController.forward();
      setState(() {
        dataState[index].rotate = 0;
      });
    }
  }

  /// 如果触碰到了单词位置并且不是正确的字母 则返回原来位置
  void itemError(int index) {
    letterAnimationFlag = true;
    final AnimationController matchController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800), // 动画时长
    );

    final Animation<Offset> animation = Tween<Offset>(
      begin: _currentPositions[index],
      end: userDragLetterCurrent,
    ).animate(CurvedAnimation(
      parent: matchController,
      curve: _ParticeDragLetterReboundCurve(),
    ));

    matchController.addListener(() {
      if (mounted) {
        setState(() {
          final Rect bounds = _movementBoundsForLetter(index);
          final Offset next = animation.value;
          _currentPositions[index] = Offset(
            next.dx.clamp(bounds.left, bounds.right).toDouble(),
            next.dy.clamp(bounds.top, bounds.bottom).toDouble(),
          );
        });
      }
    });

    matchController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        matchController.dispose();
        letterAnimationFlag = false;
      }
    });
    matchController.forward();
  }

  void getAllComplete() async {
    bool allC = true;
    for (int i = 0; i < dataState.length; i++) {
      if (!dataState[i].isComplete) allC = false;
    }
    if (!allC) return;
     _videoLocked = true;
    if (mounted) setState(() {});

    playNetStemAudio(
      play: true,
      onRes: () async {
        await Future.delayed(const Duration(milliseconds: 200));
        if (mounted) {
          setState(() {
            allScale = 1.2;
          });
        }
        await Future.delayed(const Duration(milliseconds: 200));
        if (mounted) {
          setState(() {
            allScale = 1;
          });
        }

        await Future.delayed(const Duration(milliseconds: 500));
        _videoLocked = true;
        await stemVideoController?.stopAndReset();
        showSuccessAnimation = true;
        if (mounted) setState(() {});

        await AssetAudioUtils.playBingo();

        setLocalData();
      },
    );
  }

  void playNetStemAudio({bool play = true, void Function()? onRes}) {
    if (QuizPlayConfig.of(context).isDemo) {
      onRes?.call();
      return;
    }
    if (!play) {
      onRes?.call();
      return;
    }
    // 文本考核题型统一为：题干播放只播 TTS，视频保持手动播放。
    unawaited(_stopStemMedia());
    stemIsPlaying = true;
    if (mounted) setState(() {});

    audioPlayerEx.playFileOrNetSync(
      url: stemAudio,
      filePath: stemFileAudio,
      playbackRate: QuizPlayConfig.of(context).playSpeed,
    ).then((_) {
      stemIsPlaying = false;
      if (mounted) setState(() {});
      onRes?.call();
    }).catchError((e){
      stemIsPlaying = false;
      if (mounted) setState(() {});
      onRes?.call();
    });
  }

  Future<void> _playLetterAudio(int index) async {
    if (!mounted) return;
    if (!(quizModelConfig.optionAudio ?? true)) return;
    if (index < 0 || index >= _word.length) return;

    final int requestId = ++_letterAudioSession;
    final String letter = _word[index];
    final QuizLettersModel? audioData =
        QuizLettersUtils.getLetter(context, letter);

    stemIsPlaying = false;
    if (mounted) setState(() {});

    await _stopStemMedia();
    if (!mounted || requestId != _letterAudioSession) return;

    await SingletonPlayFileOrNet.playFileOrNet(
      url: audioData?.audioUrl,
      filePath: audioData?.audioFileUrl,
      playbackRate: QuizPlayConfig.of(context).playSpeed,
      isMain: false,
    );
  }

  void _onDragStarted(int index, DragStartDetails details) {
    if (dataState[index].isComplete) return;
    if (!dataState[index].spreadOut) return;

    if ((quizModelConfig.optionAudio ?? true)) {
      unawaited(_playLetterAudio(index));
    }

    userDragLetterCurrent = _currentPositions[index];
    _dragStartGlobal = details.globalPosition;
    _dragPassedThreshold = false;
    if (mounted) {
      setState(() {
        dataState[index].isMove = true;
      });
    }
  }

  @override
  void dispose() {
    stateController?.cancel();
    _imgController.dispose();
    _controller.dispose();
    audioPlayerEx.dispose();
    unawaited(stemVideoController?.release());
    super.dispose();
  }

  void _startScatterAnimation() {
    if (_controller.isCompleted) {
      if (mounted) _controller.reset();
    }
    _generateRandomAnimations();

    if (mounted) _controller.forward();
    for (int i = 0; i < dataState.length; i++) {
      dataState[i].spreadIn = true;
      dataState[i].rotate = (_random.nextDouble() * 0.04) - 0.02;
    }
    if (mounted) setState(() {});
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted) {
        setState(() {
          for (int i = 0; i < dataState.length; i++) {
            dataState[i].spreadOut = true;
          }
        });
      }
      setDataFlag = true;
      if (mounted) setState(() {});
      logStep = QuizLogStepModel(
        startTime: DateTime.now(),
        trigger: QuizLogTrigger.drag,
        details: QuizLogStepDetails(),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    isPad = MediaQuery.of(context).size.shortestSide >= 600;

    Widget item(int index) {
      return AnimatedRotation(
        duration: const Duration(milliseconds: 200),
        turns: dataState[index].rotate,
        child: AnimatedScale(
          duration: const Duration(milliseconds: 200),
          scale: dataState[index].isMove ? 1.4 : 1,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: dataState[index].spreadIn
                ? _spreadInWidth()
                : _letterWidthList.isEmpty
                    ? 50
                    : _letterWidthList[index],
            height: _letterHeight *
                QuizPlayConfig.of(context).quizPlayStyle.fontSizeMultiple,
            color: Colors.transparent,
            alignment: Alignment.center,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (child, animation) {
                return FadeTransition(opacity: animation, child: child);
              },
              child: Text(
                _word[index],
                key: ValueKey(dataState[index].completeColor),
                style: TextStyle(
                  fontSize: 120.wMin *
                      QuizPlayConfig.of(context).quizPlayStyle.fontSizeMultiple,
                  fontWeight: FontWeight.bold,
                  height: 1,
                  color: dataState[index].completeColor,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      alignment: Alignment.center,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedOpacity(
            duration: const Duration(milliseconds: 200),
            opacity: showSuccessAnimation ? 0 : 1,
            child: Stack(
              alignment: Alignment.centerLeft,
              clipBehavior: Clip.none,
              children: [
                const SizedBox(width: double.infinity, height: double.infinity),
                Visibility(
                  visible: quizModelConfig.isImageText,
                  child: AnimatedBuilder(
                    animation: _imgController,
                    builder: (context, child) {
                      if (_imgAnimation == null) return Container();
                      return Transform.translate(
                        offset: _imgAnimation!.value,
                        child: child,
                      );
                    },
                    child: (quizModelConfig.stemIsVideoText)
                        ? TipsVideoWidget(
                            key: ValueKey('particle-drag-stem-video-text-$currentIndex'),
                            posterPath: stemImagePath.trim().isNotEmpty ? stemImagePath : "",
                            videoPath: stemVideo?.videoFileUrl ?? stemVideo?.videoUrl ?? "",
                            autoPlayMuted: stemVideo?.isMute ?? false,
                            glossList: gloss,
                            lightEffect: true,
                            borderLight: true,
                            width: 441.wMin,
                            height: 441.wMin,
                            controller: stemVideoController,
                            hideCenterPlayButtonUntilFirstPlay: false,
                            enableInternalTapToPlay: !_videoLocked,
                            showCenterPlayButton: !_videoLocked,
                            showExpandButton: !_videoLocked,
                            startSeconds: stemVideo?.startSeconds,
                            endSeconds: stemVideo?.endSeconds,
                            lines: stemVideo?.lines,
                            ass: stemVideo?.ass,
                            translateAss: stemVideo?.chineseTranslateAss,
                            onWillPlay: () async {
                              await audioPlayerEx.stop();
                            },
                            onPlayingChanged: (playing) {
                              stemIsPlaying = playing;
                              if (mounted) setState(() {});
                            },
                          )
                        : TipsImageWidget(
                            path: stemImagePath,
                            filePath: stemImageFilePath,
                            glossList: gloss,
                            lightEffect: true,
                            borderLight: true,
                            width: 441.wMin,
                            height: 441.wMin,
                            showTrumpet: quizModelConfig.isStemAudioPermitted,
                            playing: stemIsPlaying,
                            onPlay: () {
                              playNetStemAudio(
                                  play: quizModelConfig.isStemAudioPermitted);
                            },
                          ),
                  ),
                ),
                Visibility(
                  visible: quizModelConfig.stemIsVideo,
                  child: AnimatedBuilder(
                    animation: _imgController,
                    builder: (context, child) {
                      if (_imgAnimation == null) return Container();
                      return Transform.translate(
                        offset: _imgAnimation!.value,
                        child: child,
                      );
                    },
                    child: TipsVideoWidget(
                      key: ValueKey('particle-drag-stem-video-$currentIndex'),
                      posterPath: stemImagePath.trim().isNotEmpty
                          ? stemImagePath
                          : "",
                      videoPath: stemVideo?.videoFileUrl ?? stemVideo?.videoUrl ?? "",
                      autoPlayMuted: stemVideo?.isMute ?? false,
                      glossList: gloss,
                      lightEffect: true,
                      borderLight: true,
                      width: 441.wMin,
                      height: 441.wMin,
                      controller: stemVideoController,
                      hideCenterPlayButtonUntilFirstPlay: false,
                      enableInternalTapToPlay: !_videoLocked,
                      showCenterPlayButton: !_videoLocked,
                      showExpandButton: !_videoLocked,
                      startSeconds: stemVideo?.startSeconds,
                      endSeconds: stemVideo?.endSeconds,
                      lines: stemVideo?.lines,
                      ass: stemVideo?.ass,
                      translateAss: stemVideo?.chineseTranslateAss,
                      onWillPlay: () async {
                        await audioPlayerEx.stop();
                      },
                      onPlayingChanged: (playing) {
                        stemIsPlaying = playing;
                        if (mounted) setState(() {});
                      },
                    ),
                  ),
                ),
                // Visibility(
                //   visible: quizModelConfig.isStemAudioPermitted &&
                //       quizModelConfig.stemIsVideo,
                //   child: Positioned(
                //     right: 0,
                //     left: 0,
                //     child: Container(
                //       alignment: Alignment.center,
                //       margin: EdgeInsets.only(bottom: 250.wMin),
                //       child: PlayIconButton(
                //         size: 56.wMin,
                //         playing: stemIsPlaying,
                //         onTap: () {
                //           playNetStemAudio(
                //               play: quizModelConfig.isStemAudioPermitted);
                //         },
                //       ),
                //     ),
                //   ),
                // ),

                AnimatedScale(
                  scale: allScale,
                  duration: const Duration(milliseconds: 200),
                  child: Container(
                    // color: Colors.red.withValues(alpha: 0.1),
                    key: mainkey,
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.centerLeft,
                      children: [
                        const SizedBox(
                            width: double.infinity, height: double.infinity),
                        ...List.generate(_word.length, (index) {
                          return Opacity(
                            opacity: 0,
                            child: Text(
                              _word[index],
                              key: _letterKeyList[index],
                              style: TextStyle(
                                fontSize: 120.wMin *
                                    QuizPlayConfig.of(context)
                                        .quizPlayStyle
                                        .fontSizeMultiple,
                                fontWeight: FontWeight.bold,
                                height: 1,
                                color: QuizPlayConfig.of(context)
                                    .quizPlayStyle
                                    .cTextPrimary,
                              ),
                            ),
                          );
                        }),
                        if (_initialPositions.isNotEmpty)
                          ...List.generate(_word.length, (index) {
                            // 半透明原位置字母
                            return Transform.translate(
                              offset: _initialPositions[index],
                              child: Container(
                                width: _letterWidthList.isEmpty
                                    ? 50
                                    : _letterWidthList[index],
                                height: _letterHeight *
                                    QuizPlayConfig.of(context)
                                        .quizPlayStyle
                                        .fontSizeMultiple,
                                alignment: Alignment.center,
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 200),
                                  transitionBuilder: (child, animation) {
                                    return FadeTransition(
                                        opacity: animation, child: child);
                                  },
                                  child: Text(
                                    _word[index],
                                    key: ValueKey(
                                        dataState[index].completeColor),
                                    style: TextStyle(
                                      fontSize: 120.wMin *
                                          QuizPlayConfig.of(context)
                                              .quizPlayStyle
                                              .fontSizeMultiple,
                                      fontWeight: FontWeight.bold,
                                      height: 1,
                                      color: dataState[index].isComplete
                                          ? dataState[index].completeColor
                                          : QuizPlayConfig.of(context)
                                              .quizPlayStyle
                                              .cTextPrimary
                                              .withValues(alpha: .3),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }),
                        if (_initialPositions.isNotEmpty &&
                            quizModelConfig.isStemAudioPermitted &&
                            quizModelConfig.stemIsVideo)
                          Transform.translate(
                              offset: Offset(
                                (_initialPositions.first.dx +
                                            _initialPositions.last.dx +
                                            _letterWidthList.last) /
                                        2 -
                                    28.wMin,
                                180.wMin + _letterHeight,
                              ),
                              child: PlayIconButton(
                                size: 56.wMin,
                                playing: stemIsPlaying,
                                testId: '${widget.data?.type ?? 'unknown'}_play_audio_button_${currentIndex}',
                                testLabel: stemsAllData[currentIndex].text ?? '',
                                onTap: () {
                                  playNetStemAudio(
                                      play:
                                          quizModelConfig.isStemAudioPermitted);
                                },
                              )),
                        if (_initialPositions.isNotEmpty)
                          ...List.generate(
                              _scatterPaintOrder.isNotEmpty
                                  ? _scatterPaintOrder.length
                                  : _word.length, (pos) {
                            final int index = _scatterPaintOrder.isNotEmpty
                                ? _scatterPaintOrder[pos]
                                : pos;
                            // 随机散开的字母
                            return Visibility(
                              visible: !dataState[index].isComplete,
                              child: AnimatedBuilder(
                                animation: _animations[index],
                                builder: (context, child) {
                                  final Offset rawOffset = _currentPositions[index] +
                                      _animations[index].value * 100;
                                  final Rect bounds = _movementBoundsForLetter(index);
                                  final Offset clampedOffset = Offset(
                                    rawOffset.dx
                                        .clamp(bounds.left, bounds.right)
                                        .toDouble(),
                                    rawOffset.dy
                                        .clamp(bounds.top, bounds.bottom)
                                        .toDouble(),
                                  );
                                  return Transform.translate(
                                    key: ValueKey('pdw-scatter-$currentIndex-$index'),
                                    offset: clampedOffset,
                                    // child: Draggable<int>(
                                    //   data: index,
                                    //   onDragStarted: () => _onDragStarted(index),
                                    //   onDragUpdate: (details) {
                                    //     _onDragUpdate(index, details);
                                    //   },
                                    //   feedback: Container(),
                                    //   child: item(index),
                                    //   onDragEnd: (details) {
                                    //     _onDragEnd(index, details);
                                    //   },
                                    // ),
                                    child: IgnorePointer(
                                      ignoring: letterAnimationFlag || !setDataFlag,
                                      child: TestBoxWidget(
                                        id: '${widget.data?.type ?? 'unknown'}_letter_item_drag_${index}',
                                        label: _word[index],
                                        child: GestureDetector(
                                          onPanStart: (details) =>
                                              _onDragStarted(index, details),
                                          onPanUpdate: (details) =>
                                              _onDragUpdate(index, details),
                                          onPanEnd: (details) =>
                                              _onDragEnd(index, details),
                                          child: item(index),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            );
                          }),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          SuccessfulPairingWidget(
            width: 400.wMin,
            height: 400.wMin,
            scale: showSuccessAnimation,
          ),
        ],
      ),
    );
  }
}

class _ParticeDragLetterReboundCurve extends Curve {
  @override
  double transformInternal(double t) {
    /// 回弹公式：结合正弦波和指数衰减
    const double oscillations = 3; // 回弹次数
    const double damping = 10.0; // 衰减速度

    // t: 动画进度 (0~1)
    return (1 - pow(e, -damping * t) * cos(oscillations * 2 * pi * t))
        .toDouble();
  }
}

class _ParticeDragElasticInCurve extends Curve {
  const _ParticeDragElasticInCurve();

  final double period = 0.4;

  @override
  double transformInternal(double t) {
    final double s = period / 4.0;
    t = t - 1.0;
    // 定义放大系数，初始振幅更大
    double initialBoost = 1.1; // 初始回弹的放大倍数
    final double boostFactor = t == -1.0 ? initialBoost : 1.0;
    return -pow((2.0) * boostFactor, 6.0 * t) *
        sin((t - s) * (pi * 2.0) / period);
  }

  @override
  String toString() {
    return '${objectRuntimeType(this, 'ParticeDragElasticInCurve')}($period)';
  }
}

class _ParticleDragSpellingWordsData {
  bool spreadIn = false;
  bool spreadOut = false;
  bool isMove = false;
  bool isComplete = false;
  Color completeColor;
  double rotate = 0;
  _ParticleDragSpellingWordsData({
    this.completeColor = Colors.white,
    this.isComplete = false,
  });
}

class _PlacedScatter {
  final int index;
  final Offset position;
  const _PlacedScatter({required this.index, required this.position});
}

class _ScatterCandidate {
  final Offset position;
  final double score;
  const _ScatterCandidate({required this.position, required this.score});
}

class _ScatterRules {
  final bool allowOverlapWithScattered;
  final bool allowOverlapWithImage;
  const _ScatterRules({
    required this.allowOverlapWithScattered,
    required this.allowOverlapWithImage,
  });
}
