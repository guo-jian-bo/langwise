import 'dart:async';
import 'dart:ui';

import 'package:audio_player_ex/audio_player_ex.dart';
import 'package:flutter/material.dart';
import 'package:ui_essentials/ui_essentials.dart';

import '../component/errShakeWidget.dart';
import '../component/play_icon_button.dart';
import '../models/quiz_operation_steps_model.dart';
import '../models/quiz_play_style.dart';
import '../quiz_play.dart';
import '../utils/config.dart';
import '../utils/karaoke_subtitles_utils.dart';
import '../utils/utils.dart';

class SentencePair extends StatefulWidget {
  final QuizModel? data;
  final QuizPlayListener? listener;

  /// 配句连连看
  const SentencePair({super.key, this.data, this.listener});

  @override
  State<SentencePair> createState() => _SentencePairState();
}

class _SentencePairState extends State<SentencePair> {
  AudioPlayerEx audioPlayerEx =
      AudioPlayerEx(businessKey: QuizAudioErrorMonitor.instance.businessKey);
  StreamSubscription<QuizStateType>? stateController;
  StreamSubscription<Duration>? audioPositionSubscription;

  /// 当前句子音频播放请求序号，用于拦截被后续点击打断后的过期回调。
  int _sentenceAudioRequestId = 0;

  /// 当前选择交互序号，用于拦截匹配成功后的过期自动播音。
  int _selectionActionId = 0;
  bool isDemo = true;

  /// 日志
  QuizLogModel logModel = QuizLogModel();
  QuizLogStepModel logStep = QuizLogStepModel();

  /// 错误次数
  int errorCount = 0;

  final GlobalKey _canvasKey = GlobalKey();

  List<_SentencePairData> stemDatas = [];
  List<_SentencePairData> optionDatas = [];
  QuizModelConfig? quizModelConfig;

  /// 已经匹配成功的数据
  List<_PairCompleteData> completeDatas = [];

  /// 当前鼠标的位置
  Offset? currentMousePosition;

  /// 当前选中的数据
  _SentencePairData? currentData;

  /// 当前选中的错误数据 播放错误音频后 重置为null
  _PairCompleteData? currentErrorData;

  /// 错误抖动复位定时器。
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
    });
  }

  @override
  void dispose() {
    try {
      audioPlayerEx.dispose();
      stateController?.cancel();
      audioPositionSubscription?.cancel();
      _errorShakeResetTimer?.cancel();
    } catch (_) {}
    super.dispose();
  }

  void stateListener() {
    if (isDemo) return;
    stateController = QuizPlayConfig.of(context)
        .stateController
        ?.stream
        .listen((state) async {
      if (state == QuizStateType.pauseAllState) {
        await audioPlayerEx.stop();
        _clearSentenceHighlight();
      }
    });
  }

  /// 监听句子音频播放进度，用于驱动当前展示句的逐词高亮。
  void _listenPlayAudio() {
    audioPositionSubscription?.cancel();
    if (isDemo) return;
    audioPositionSubscription =
        audioPlayerEx.onPositionChanged.listen((duration) {
      if (audioPlayerEx.isPlaying) {
        _updateSentenceHighlight(duration);
      }
    });
  }

  /// 根据当前播放进度更新当前展示句的 token 高亮状态。
  void _updateSentenceHighlight(Duration duration) {
    if (stemDatas.isEmpty) return;
    int mill = duration.inMilliseconds;
    for (int i = 0; i < stemDatas.length; i++) {
      if (!stemDatas[i].isPlaying) continue;
      for (int j = 0; j < stemDatas[i].ass.length; j++) {
        if (mill >= stemDatas[i].ass[j].startTime &&
            mill <= stemDatas[i].ass[j].endTime) {
          stemDatas[i].ass[j].isRead = true;
        } else {
          stemDatas[i].ass[j].isRead = false;
        }
      }
    }

    if (mounted) setState(() {});
  }

  /// 清空所有结果句的播放高亮状态。
  void _clearSentenceHighlight() {
    for (int i = 0; i < stemDatas.length; i++) {
      stemDatas[i].isPlaying = false;
      for (int j = 0; j < stemDatas[i].ass.length; j++) {
        stemDatas[i].ass[j].isRead = false;
      }
    }
    for (int i = 0; i < optionDatas.length; i++) {
      optionDatas[i].isPlaying = false;
      for (int j = 0; j < optionDatas[i].ass.length; j++) {
        optionDatas[i].ass[j].isRead = false;
      }
    }
  }

  void initData() {
    logModel.startTime = DateTime.now();
    if (mounted) widget.listener?.onStep?.call(logModel);

    if (widget.data == null) return;
    quizModelConfig = widget.data?.config;
    List<QuizModelStems?> stems = widget.data!.stems ?? [];
    if (stems.isEmpty) return;
    stemDatas.clear();
    for (int i = 0; i < stems.length; i++) {
      QuizModelStems? stem = stems[i];
      if (stem == null) continue;
      List<AssSubtitle> assSubtitles =
          KaraokeSubtitlesUtils.parseKaraokeSubtitles(stem.textAss ?? "",
              splitSymbol: false);

      stemDatas.add(_SentencePairData(
        id: i,
        text: stem.text,
        ass: assSubtitles,
        audioUrl: stem.audioUrl,
        audioFileUrl: stem.audioFileUrl,
        position: i + 1,
        key: GlobalKey(),
      ));
    }

    optionDatas.clear();
    List<QuizModelOptions?> options = widget.data!.options ?? [];
    if (options.isEmpty) return;
    for (int i = 0; i < options.length; i++) {
      QuizModelOptions? option = options[i];
      if (option == null) continue;
      try {
        int? position = option.positions?.first;
        if (position == null) continue;
        List<AssSubtitle> assSubtitles =
            KaraokeSubtitlesUtils.parseKaraokeSubtitles(option.textAss ?? "",
                splitSymbol: false);

        optionDatas.add(_SentencePairData(
          id: i + stemDatas.length,
          text: option.text,
          ass: assSubtitles,
          audioUrl: option.audioUrl,
          audioFileUrl: option.audioFileUrl,
          position: position,
          key: GlobalKey(),
          isOption: true,
        ));
      } catch (_) {}
    }
    optionDatas.shuffle();

    if (mounted) setState(() {});
  }

  /// 触发左右错配项的同步抖动，并在短时间后自动复位。
  void _triggerErrorShake(
      _SentencePairData currentTapData, _SentencePairData? selectedData) {
    _SentencePairData? stemData =
        !currentTapData.isOption ? currentTapData : selectedData;
    _SentencePairData? optionData =
        currentTapData.isOption ? currentTapData : selectedData;
    stemData?.isShaking = true;
    optionData?.isShaking = true;
    _errorShakeResetTimer?.cancel();
    if (mounted) setState(() {});
    _errorShakeResetTimer = Timer(const Duration(milliseconds: 320), () {
      stemData?.isShaking = false;
      optionData?.isShaking = false;
      if (mounted) setState(() {});
    });
  }

  /// 播放指定结果句的整句音频；自动播放时可跳过当前可点击态校验。
  Future<void> _playSentenceAudio(_SentencePairData result,
      {void Function()? onComplete}) async {
    if (!mounted) return onComplete?.call();
    if (isDemo) return onComplete?.call();
    if (result.isOption) {
      if (quizModelConfig?.isOptionAudioPermitted != true) {
        return onComplete?.call();
      }
    } else {
      if (quizModelConfig?.isStemAudioPermitted != true) {
        return onComplete?.call();
      }
    }
    String audioPath = result.audioFileUrl ?? result.audioUrl ?? '';
    if (audioPath.isEmpty) return onComplete?.call();
    final int currentRequestId = ++_sentenceAudioRequestId;
    final playSpeed = QuizPlayConfig.of(context).playSpeed;
    _clearSentenceHighlight();
    await audioPlayerEx.stop();
    if (!mounted || currentRequestId != _sentenceAudioRequestId) return;
    result.isPlaying = true;
    if (mounted) setState(() {});
    try {
      await audioPlayerEx.playFileOrNetSync(
        filePath: result.audioFileUrl,
        url: result.audioUrl,
        playbackRate: playSpeed,
      );
      if (currentRequestId == _sentenceAudioRequestId) onComplete?.call();
    } catch (_) {
      if (currentRequestId == _sentenceAudioRequestId) onComplete?.call();
    } finally {
      result.isPlaying = false;
      if (currentRequestId == _sentenceAudioRequestId) {
        _clearSentenceHighlight();
      }
      if (mounted) setState(() {});
    }
  }

  /// 选择一个数据
  Future<void> selectData(_SentencePairData data) async {
    final int currentSelectionActionId = ++_selectionActionId;

    // 如果有错误数据，不允许选择其他数据
    if (currentErrorData != null) return;
    // 成功或失败 不允许选择
    if (data.isComplete || data.isError) return;

    if (currentData == null) {
      // 未选择 需要选择
      currentData = data;
      _playSentenceAudio(data);
      if (mounted) setState(() {});
      logStep.startTime = DateTime.now();
      return;
    }

    if (data.isOption == currentData?.isOption) {
      if (data.id == currentData?.id) {
        // 相同数据，取消选择
        currentData = null;
        if (mounted) setState(() {});
        return;
      }
      // 相同类型不同数据，切换选择
      currentData = data;
      _playSentenceAudio(data);
      logStep.startTime = DateTime.now();
      if (mounted) setState(() {});
      return;
    }

    logStep.endTime = DateTime.now();
    logStep.trigger = QuizLogTrigger.click;
    logStep.details = QuizLogStepDetails(
      target: findCorrectAnswer(currentData!)?.text ?? '',
      match: data.text,
    );

    logModel.steps.add(logStep.copyWith());
    if (mounted) widget.listener?.onStep?.call(logModel);

    // 选择不同类型 需要判断对错
    if (data.position == currentData?.position) {
      // 匹配正确
      data.isComplete = true;
      currentData?.isComplete = true;
      completeDatas.add(_PairCompleteData(
        stemData: !data.isOption ? data : currentData,
        optionData: data.isOption ? data : currentData,
      ));

      currentData = null;
      if (mounted) setState(() {});

      await AssetAudioUtils.playBingo(isPlay: !isDemo);
      if (!mounted || currentSelectionActionId != _selectionActionId) return;
      _playSentenceAudio(
        data,
        onComplete: () async {
          if (completeDatas.length == stemDatas.length) {
            // 全部答对
            await Future.delayed(Duration(milliseconds: 500));
            logModel.endTime = DateTime.now();
            if (mounted) widget.listener?.onFinish?.call(logModel);
          }
        },
      );
    } else {
      // 匹配错误
      data.isError = true;
      currentData?.isError = true;
      _triggerErrorShake(data, currentData);
      currentErrorData = _PairCompleteData(
        stemData: !data.isOption ? data : currentData,
        optionData: data.isOption ? data : currentData,
      );
      currentData = null;
      if (mounted) setState(() {});
      await AssetAudioUtils.playErr(isPlay: !isDemo);
      currentErrorData?.stemData?.isError = false;
      currentErrorData?.optionData?.isError = false;
      currentErrorData = null;
      if (mounted) setState(() {});

      errorCount++;
      if (mounted) widget.listener?.onErrorCount?.call(errorCount);
    }
  }

  /// 寻找正确答案
  _SentencePairData? findCorrectAnswer(_SentencePairData data) {
    List<_SentencePairData> list = [];
    if (!data.isOption) {
      list = optionDatas;
    } else {
      list = stemDatas;
    }
    for (int i = 0; i < list.length; i++) {
      if (list[i].position == data.position) {
        return list[i];
      }
    }
    return null;
  }

  Offset? _getCurrentDataOffset(_SentencePairData? data) {
    if (data == null) return null;
    BuildContext? canvasContext = _canvasKey.currentContext;
    BuildContext? dotContext = data.key.currentContext;
    if (canvasContext == null || dotContext == null) return null;
    RenderObject? canvasRenderObject = canvasContext.findRenderObject();
    RenderObject? dotRenderObject = dotContext.findRenderObject();
    if (canvasRenderObject is! RenderBox || dotRenderObject is! RenderBox) {
      return null;
    }
    Offset dotTopLeft = dotRenderObject.localToGlobal(Offset.zero,
        ancestor: canvasRenderObject);
    return dotTopLeft +
        Offset(dotRenderObject.size.width / 2, dotRenderObject.size.height / 2);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(child: _buildBodyWidget()),
        Positioned.fill(child: _buildWaitLineWidget()),
        Positioned.fill(child: _buildErrorLineWidget()),
        Positioned.fill(child: _buildSuccessListWidget()),
      ],
    );
  }

  /// 待选择的线
  Widget _buildWaitLineWidget() {
    return IgnorePointer(
      ignoring: true,
      child: CustomPaint(
        painter: _SentencePairDashedCurvePainter(
          start: _getCurrentDataOffset(currentData),
          end: currentMousePosition,
          isSolid: false,
          color: QuizPlayConfig.of(context).quizPlayStyle.cSurfaceBrand,
          strokeWidth: 3.wMin,
          dashWidth: 8.wMin,
          dashGap: 8.wMin,
        ),
      ),
    );
  }

  /// 选择错误的线
  Widget _buildErrorLineWidget() {
    if (currentErrorData == null) return Container();
    return IgnorePointer(
      ignoring: true,
      child: CustomPaint(
        painter: _SentencePairDashedCurvePainter(
          start: _getCurrentDataOffset(currentErrorData?.stemData),
          end: _getCurrentDataOffset(currentErrorData?.optionData),
          isSolid: true,
          color: QuizPlayConfig.of(context).quizPlayStyle.cSurfaceError,
          strokeWidth: 3.wMin,
          dashWidth: 8.wMin,
          dashGap: 8.wMin,
        ),
      ),
    );
  }

  /// 已经匹配成功的线
  Widget _buildSuccessListWidget() {
    if (completeDatas.isEmpty) return Container();
    return IgnorePointer(
      ignoring: true,
      child: Stack(
        children: List.generate(completeDatas.length, (index) {
          return CustomPaint(
            painter: _SentencePairDashedCurvePainter(
              start: _getCurrentDataOffset(completeDatas[index].stemData),
              end: _getCurrentDataOffset(completeDatas[index].optionData),
              isSolid: true,
              color: QuizPlayConfig.of(context).quizPlayStyle.cSurfaceSuccess,
              strokeWidth: 3.wMin,
              dashWidth: 8.wMin,
              dashGap: 8.wMin,
            ),
          );
        }),
      ),
    );
  }

  Widget _buildBodyWidget() {
    return MouseRegion(
      onHover: (event) {
        currentMousePosition = event.localPosition;
        if (mounted) setState(() {});
      },
      onExit: (event) {
        currentMousePosition = null;
        if (mounted) setState(() {});
      },
      child: Container(
        key: _canvasKey,
        padding: EdgeInsets.symmetric(horizontal: 90.wMin),
        height: double.infinity,
        child: Row(
          spacing: 120.wMin,
          children: [
            Expanded(
              child: Column(
                spacing: 36.wMin,
                mainAxisSize: MainAxisSize.min,
                children: List.generate(stemDatas.length, (index) {
                  return _buildItemWidget(stemDatas[index]);
                }),
              ),
            ),
            Expanded(
              child: Column(
                spacing: 36.wMin,
                mainAxisSize: MainAxisSize.min,
                children: List.generate(optionDatas.length, (index) {
                  return _buildItemWidget(optionDatas[index]);
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 构建句子内容与句尾播放按钮的行内节点。
  List<InlineSpan> _getContentTextSpans(
    _SentencePairData data, {
    required bool showAudioPlayButton,
  }) {
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
    List<InlineSpan> textSpans = [];
    if (data.ass.isEmpty) {
      textSpans.add(TextSpan(text: data.text ?? ""));
    } else {
      for (AssSubtitle assSubtitle in data.ass) {
        textSpans.add(TextSpan(text: assSubtitle.leftSpace));
        textSpans.add(TextSpan(
          text: assSubtitle.text,
          style: TextStyle(
            backgroundColor: assSubtitle.isRead
                ? quizPlayStyle.cTextBrand.withValues(alpha: 0.6)
                : null,
          ),
        ));
        textSpans.add(TextSpan(text: assSubtitle.rightSpace));
      }
    }

    if (showAudioPlayButton) {
      textSpans.add(WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: Container(
          margin: EdgeInsets.only(left: 10.wMin),
          child: PlayIconButton(
            playing: data.isPlaying,
            size: 44.wMin,
            testId: '${widget.data?.type ?? 'unknown'}_play_audio_button',
            testLabel: data.text ?? '',
            onTap: () {
              _playSentenceAudio(data);
            },
          ),
        ),
      ));
    }

    return textSpans;
  }

  Widget _buildItemWidget(_SentencePairData data) {
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;

    bool isSelected = currentData?.id == data.id;
    final bool hasAudioSource =
        (data.audioFileUrl?.trim().isNotEmpty ?? false) ||
            (data.audioUrl?.trim().isNotEmpty ?? false);
    final bool audioPermitted = data.isOption
        ? quizModelConfig?.isOptionAudioPermitted == true
        : quizModelConfig?.isStemAudioPermitted == true;

    /// 仅在存在音频资源且当前题型配置允许播放音频时展示播放按钮。
    final bool showAudioPlayButton = hasAudioSource && audioPermitted;

    Color borderColor = quizPlayStyle.cBorderThin;
    Color bgColor = quizPlayStyle.cSurfaceLayerBase;

    if (data.isComplete) {
      borderColor = quizPlayStyle.cSurfaceSuccess.withValues(alpha: 0.3);
      bgColor = quizPlayStyle.cSurfaceSuccess.withValues(alpha: 0.12);
    } else if (data.isError) {
      borderColor = quizPlayStyle.cSurfaceError.withValues(alpha: 0.3);
      bgColor = quizPlayStyle.cSurfaceError.withValues(alpha: 0.12);
    } else if (isSelected) {
      borderColor = quizPlayStyle.cSurfaceBrand.withValues(alpha: 0.3);
      bgColor = quizPlayStyle.cSurfaceBrand.withValues(alpha: 0.12);
    } else if (data.isHover) {
      borderColor = quizPlayStyle.cBorderPrimary;
    }

    return MouseRegion(
      onHover: (event) {
        data.isHover = true;
        if (mounted) setState(() {});
      },
      onExit: (event) {
        data.isHover = false;
        if (mounted) setState(() {});
      },
      child: TestBoxWidget(
        id: '${widget.data?.type ?? 'unknown'}_pair_item',
        label: data.text ?? '',
        child: ErrShakeWidget(
          shakeOffset: 5,
          scaleOneTime: false,
          shakeCount: 3,
          showAnimation: true,
          shakeDuration: const Duration(milliseconds: 300),
          shake: data.isShaking,
          scale: false,
          child: GestureDetector(
            onTap: () {
              selectData(data);
            },
            child: Container(
              padding: EdgeInsets.all(16.wMin),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12.wMin),
                color: bgColor,
                border: Border.all(
                  color: borderColor,
                  width: 1.wMin,
                ),
              ),
              child: Row(
                children: [
                  Visibility(
                    visible: data.isOption,
                    child: _buildDotWidget(data),
                  ),
                  Expanded(
                    child: Text.rich(TextSpan(
                      style: TextStyle(
                        color: quizPlayStyle.cTextPrimary,
                        fontSize: 36.wMin,
                        fontWeight: FontWeight.w600,
                      ),
                      children: _getContentTextSpans(
                        data,
                        showAudioPlayButton: showAudioPlayButton,
                      ),
                    )),
                  ),
                  Opacity(
                    opacity: data.isComplete ? 1 : 0,
                    child: Container(
                      margin: EdgeInsets.only(left: 20.wMin),
                      child: Image.asset(
                        "assets/images/icon_success_min.png",
                        package: "quiz_play",
                        width: 36.wMin,
                      ),
                    ),
                  ),
                  Visibility(
                    visible: !data.isOption,
                    child: _buildDotWidget(data),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDotWidget(_SentencePairData data) {
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
    bool isSelected = currentData?.id == data.id;
    Color dotColor = Colors.transparent;

    if (data.isComplete) {
      dotColor = quizPlayStyle.cSurfaceSuccess;
    } else if (data.isError) {
      dotColor = quizPlayStyle.cSurfaceError;
    } else if (isSelected) {
      dotColor = quizPlayStyle.cSurfaceBrand;
    }

    return Container(
      key: data.key,
      margin: EdgeInsets.only(
        left: !data.isOption ? 16.wMin : 0,
        right: data.isOption ? 16.wMin : 0,
      ),
      width: 24.wMin,
      height: 24.wMin,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: dotColor,
        border: Border.all(
          width: 2.wMin,
          color: quizPlayStyle.cTextDisabled,
        ),
      ),
    );
  }
}

class _SentencePairDashedCurvePainter extends CustomPainter {
  final Offset? start;
  final Offset? end;
  final bool isSolid;
  final Color color;
  final double strokeWidth;
  final double dashWidth;
  final double dashGap;

  const _SentencePairDashedCurvePainter({
    required this.start,
    required this.end,
    this.isSolid = false,
    required this.color,
    required this.strokeWidth,
    required this.dashWidth,
    required this.dashGap,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (start == null || end == null) return;
    Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    Path path = _buildCurvePath(start!, end!);
    if (isSolid) {
      canvas.drawPath(path, paint);
      return;
    }

    for (PathMetric pathMetric in path.computeMetrics()) {
      double distance = 0;
      while (distance < pathMetric.length) {
        double nextDistance =
            (distance + dashWidth).clamp(0, pathMetric.length);
        canvas.drawPath(pathMetric.extractPath(distance, nextDistance), paint);
        distance += dashWidth + dashGap;
      }
    }
  }

  Path _buildCurvePath(Offset start, Offset end) {
    double dx = (end.dx - start.dx).abs();
    double dy = (end.dy - start.dy).abs();
    double distance = (end - start).distance;
    Path path = Path()..moveTo(start.dx, start.dy);
    if (distance <= 24 || (dx <= 20 && dy <= 20)) {
      path.lineTo(end.dx, end.dy);
      return path;
    }
    double midX = (start.dx + end.dx) / 2;
    if (dx <= 32) {
      midX = start.dx + (end.dx - start.dx) * 0.5;
    }
    path.cubicTo(midX, start.dy, midX, end.dy, end.dx, end.dy);
    return path;
  }

  @override
  bool shouldRepaint(covariant _SentencePairDashedCurvePainter oldDelegate) {
    return oldDelegate.start != start ||
        oldDelegate.end != end ||
        oldDelegate.isSolid != isSolid ||
        oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.dashWidth != dashWidth ||
        oldDelegate.dashGap != dashGap;
  }
}

class _SentencePairData {
  int id;

  String? text;

  List<AssSubtitle> ass;

  String? audioFileUrl;
  String? audioUrl;

  int? position;

  GlobalKey key;

  /// 是否是选项
  bool isOption;

  /// 是否悬浮
  bool isHover = false;

  /// 是否完成
  bool isComplete = false;

  /// 是否错误
  bool isError = false;

  /// 当前卡片是否正在执行错误抖动。
  bool isShaking = false;

  /// 是否正在播放
  bool isPlaying = false;

  _SentencePairData({
    required this.id,
    required this.ass,
    this.audioFileUrl,
    this.audioUrl,
    this.text,
    this.position,
    required this.key,
    this.isOption = false,
  });
}

class _PairCompleteData {
  _SentencePairData? stemData;
  _SentencePairData? optionData;

  _PairCompleteData({
    this.stemData,
    this.optionData,
  });
}
