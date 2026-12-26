import 'dart:async';
import 'dart:convert';

import 'package:audio_player_ex/audio_player_ex.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:quiz_play/component/custom_painter/gradient_border_painter.dart';
import 'package:quiz_play/component/test_box_widget.dart';
import 'package:quiz_play/quiz_play.dart';
import 'package:quiz_play/utils/karaoke_subtitles_utils.dart';
import 'package:ui_essentials/ui_essentials.dart';
import '../component/errShakeWidget.dart';
import '../component/play_icon_button.dart';
import '../models/quiz_operation_steps_model.dart';
import '../models/quiz_play_style.dart';
import '../utils/asset_audio_utils.dart';
import '../utils/config.dart';
import '../utils/quiz_audio_player.dart';
import '../utils/utils.dart';

final Map<String, dynamic> test = {
      "uid": 687411,
      "type": "LISTEN_FIND_WORD",
      "purpose": "LEARN",
      "stems": [
        {
          "text": "The cushions are on the sofa.",
          "textAss": "Dialogue: 0,0:00:00.24,0:00:02.03,Default,,0,0,0,,{\\k9}The {\\k57}cushions {\\k25}are {\\k20}on {\\k8}the {\\k59}sofa.",
          "gloss": [
            {
              "lang": "en",
              "text": "The cushions are on the sofa."
            },
            {
              "lang": "zh",
              "text": "靠垫在沙发上。"
            }
          ],
          "audioUrl": "https://track.timelywise.cn/knowledge/speech/7C81E6DAD695AC5FDD2AFDF3722F8F1B.mp3?auth_key=1762420532-kt8wquk7byk5-0-fc5525a7a1638f879021f660e329ed50",
          "imageUrl": "https://img.timelywise.cn/knowledge/semantic/F20ABAE24842545C2080F52715A722B2.webp?auth_key=1762420532-s4qa53nmydlu-0-1ea69a95d70039c96835a8397307ddda",
          "imageKey": "knowledge/semantic/F20ABAE24842545C2080F52715A722B2.webp"
        }
      ],
      "options": [
        {
          "text": "The",
          "audioUrl": "https://track.timelywise.cn/knowledge/speech/4F3EAE9513711943C022E16814E1CA9D.mp3?auth_key=1762420532-b6n80r846pq5-0-0cb3cfd78ef56062c45a313d9a7453cd",
          "isAnswer": true
        },
        {
          "text": "cushions",
          "audioUrl": "https://track.timelywise.cn/knowledge/speech/11F2B04DB85C65C7C14803611355B705.mp3?auth_key=1762420532-rqq5hyx7rxm1-0-9361392da39285a7be8c92134f59b8f8",
          "isAnswer": false
        },
        {
          "text": "are",
          "audioUrl": "https://track.timelywise.cn/img/RPPrg6ppfYY5U0rlRuLFDKHdh5VVDSDVU4SYsuDKW4ocpOl1.mp3?auth_key=1762420532-fn6lazy6rxfb-0-473dca5c793b9bcc9bd369b38aa531c7",
          "isAnswer": false
        },
        {
          "text": "on",
          "audioUrl": "https://track.timelywise.cn/knowledge/speech/065641D27B1C967767B52E125AD616DE.mp3?auth_key=1762420532-j0gdbfgvud9j-0-fb18b89de135a004d9d2537a086591b2",
          "isAnswer": false
        },
        {
          "text": "the",
          "audioUrl": "https://track.timelywise.cn/knowledge/speech/4F3EAE9513711943C022E16814E1CA9D.mp3?auth_key=1762420532-b6n80r846pq5-0-0cb3cfd78ef56062c45a313d9a7453cd",
          "isAnswer": true
        },
        {
          "text": "sofa",
          "audioUrl": "https://track.timelywise.cn/knowledge/speech/E74CBEB1AF066A0A8D7DF8A1EF3CFE82.mp3?auth_key=1762420532-0yhzha8twwpv-0-c1c3de2eeed32069e168b03e403d354e",
          "isAnswer": false
        }
      ],
      "config": {
        "uid": 2188,
        "stemDisplay": "IMAGE_TEXT",
        "optionDisplay": "TEXT",
        "preTeaching": null,
        "stemAudio": true,
        "optionAudio": true,
        "questionAudio": null,
        "inputMode": null,
        "highlight": null,
        "followSentence": null,
        "breakdownLevel": null,
        "optionCount": 1,
        "errorCount": null
      },
      "editable": true,
      "access": "NORMAL"
    };

class VtSelectCoreWords extends StatefulWidget {
  final QuizModel? data;
  final QuizPlayListener? listener;

  /// 选择核心词
  const VtSelectCoreWords({super.key, this.listener, this.data});

  @override
  State<StatefulWidget> createState() => _VtSelectCoreWordsState();
}

class _VtSelectCoreWordsState extends State<VtSelectCoreWords>
    with TickerProviderStateMixin {
  /// 日志
  QuizLogModel logModel = QuizLogModel();
  QuizLogStepModel logStep = QuizLogStepModel();

  /// 错误次数
  int errorCount = 0;

  final List<String> stemTextList = [];
  String stemKeyTone = "";

  /// warp 左右两边的padding
  final double warpPadding = 10;

  /// warp 中间的间距
  final double warpSpacing = 20.wMin;

  /// warp中每个元素的左右边框的宽度
  final double warpItemBorder = 4.wMin;

  int animationMilliseconds = 500;

  bool isRead = true;

  /// 是否炸开
  bool blowItUp = false;

  late AnimationController _animationController;

  /// warp上层容器Expanded
  GlobalKey warpExpandedKey = GlobalKey();

  int tapIndex = -1;

  /// 错误次数达到0就给提示
  int errTipsCount = 3;

  /// 正确答案的数量
  int allRightCount = 0;

  /// 是否全部完成
  bool allCompleted = false;

  /// 单词数组 按照行来
  List<List<_KaraokeExplosiveWordsData>> wordRowsList = [];

  /// 初始化用 当wordRowsRead为true后 就没用啦
  List<_KaraokeExplosiveWordsData> wordList = [];

  bool wordRowsRead = false;

  bool isCheck = true;

  bool isPad = false;

  bool stemIsPlaying = false;

  late AnimationController _imageScaleAnimationController;

  // 缩放动画对象
  late Animation<double> _imageScaleAnimation;

  QuizModel? _quizPlayModel;

  QuizModelStems? _stems;

  QuizModelOptions? _options;

  QuizModelConfig? _config;
  QuizModelVideo? stemVideo;
  TipsVideoWidgetController? stemVideoController;

  AudioPlayerEx audioPlayerEx = AudioPlayerEx(businessKey: QuizAudioErrorMonitor.instance.businessKey);
  final QuizPlayAudioPlayer _effectAudioPlayer = QuizPlayAudioPlayer();
  final QuizPlayAudioPlayer _optionAudioPlayer = QuizPlayAudioPlayer();

  StreamSubscription<QuizStateType>? stateController;
  StreamSubscription<Duration>? _audioPositionSub;
  int _stemAudioSession = 0;

  bool isPause = false;
  bool _videoPreloaded = false;
  bool _videoLocked = false;
  bool _audioInteractionLocked = false;
  bool _resumeReplayEnabled = false;

  @override
  void initState() {
    super.initState();
    // widget.data = QuizModel.fromJson(test);
    debugPrint(jsonEncode(widget.data?.toJson()));
    _quizPlayModel = widget.data;
    logModel.exerciseId = widget.data?.uid;

    _animationController = AnimationController(
        vsync: this, duration: Duration(milliseconds: animationMilliseconds));

    _initSequenceAnimation();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      logModel.startTime = DateTime.now();
      if (mounted) widget.listener?.onStep?.call(logModel);
      stateListener();
      isPad = MediaQuery.of(context).size.shortestSide >= 600;
      try {
        _handleInitialData();

        if(_options == null) {
          return;
        }

        WidgetsBinding.instance.addPostFrameCallback((_) async {
          if (mounted) setState(() {});
          await Future.delayed(const Duration(milliseconds: 300));
          if (!mounted) return;
          _imageScaleAnimationController.forward();
          setWarpRowsList();
          initAudio();
          await _preloadStemVideo();
          await _runInitialAutoplay();
        });
      } catch (_) {
        
      }
    });
  }

  void stateListener() {
    stateController = QuizPlayConfig.of(context)
        .stateController
        ?.stream
        .listen((state) async {
      isPause = state == QuizStateType.pauseAllState;
      if (state == QuizStateType.pauseAllState) {
        try {
          await _stopStemMedia();
          for (int i = 0; i < wordList.length; i++) {
            wordList[i].systemRead = false;
          }
          if (mounted) setState(() {});
        } catch (_) {}
      } else if (state == QuizStateType.resumeAllState) {
        if (!_resumeReplayEnabled) return;
        await _restartCurrentQuestionFlow();
      }
    });
  }

  Future<void> _runInitialAutoplay() async {
    _resumeReplayEnabled = false;
    try {
      await _handlePlayAssetAudio();
    } finally {
      _resumeReplayEnabled = true;
    }
  }

  Future<void> initAudio() async {
    if (QuizPlayConfig.of(context).isDemo) return;
    await audioPlayerEx.setReleaseMode(ReleaseMode.stop);
    await _audioPositionSub?.cancel();
    _audioPositionSub = audioPlayerEx.onPositionChanged.listen((duration) {
      if (audioPlayerEx.isPlaying) {
        if (wordList.isNotEmpty) {
          int mill = duration.inMilliseconds;
          for (int i = 0; i < wordList.length; i++) {
            if (mill >= wordList[i].startTime && mill <= wordList[i].endTime) {
              wordList[i].systemRead = true;
            } else {
              wordList[i].systemRead = false;
            }
          }
          if (mounted) setState(() {});
        }
      }
    });
  }

  void _bumpStemAudioSession() {
    _stemAudioSession++;
  }

  Future<void> _recoverAudioPlayerIfNeeded(Object error) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.windows) return;
    if (error is TimeoutException ||
        error is PlatformException ||
        error is StateError) {
      try {
        await audioPlayerEx.stop();
      } catch (_) {}
      try {
        audioPlayerEx.dispose();
      } catch (_) {}
      audioPlayerEx = AudioPlayerEx(businessKey: QuizAudioErrorMonitor.instance.businessKey);
      await initAudio();
    }
  }

  // 源数据处理
  void _handleInitialData() {
    try {
      wordList.clear();
      final List<QuizModelStems?> items = _quizPlayModel?.stems ?? [];
      final List<QuizModelOptions?> options = _quizPlayModel?.options ?? [];
      _config = _quizPlayModel?.config;
      _stems = items.first;
      stemVideo = _stems?.video;
      unawaited(stemVideoController?.release());
      stemVideoController =
          ((_config?.stemIsVideo ?? false) || (_config?.stemIsVideoText ?? false))
              ? TipsVideoWidgetController()
              : null;
      _videoPreloaded = false;
      _videoLocked = true;
      stemIsPlaying = false;
      allRightCount = 0;
      allCompleted = false;
      wordRowsList.clear();
      wordRowsRead = false;

      for(int i = 0; i < options.length; i++){
        if(options[i]?.isAnswer == true){
          _options = options[i];
        }
      }

      if(_options == null) return;

      
      stemKeyTone = _options?.text?.trim() ?? '';

      String lastStemkeyTone = stemKeyTone.substring(stemKeyTone.length - 1, stemKeyTone.length);
      if (KaraokeSubtitlesUtils.symbolRegex.hasMatch(lastStemkeyTone)) {
        stemKeyTone = stemKeyTone.substring(0, stemKeyTone.length - 1);
      }
      if (stemKeyTone.isNotEmpty) {
        String fistStemkeyTone = stemKeyTone.substring(0, 1);
        if (KaraokeSubtitlesUtils.symbolRegex.hasMatch(fistStemkeyTone)) {
          stemKeyTone = stemKeyTone.substring(1, stemKeyTone.length);
        }
      }

      List<AssSubtitle> assSubtitle = KaraokeSubtitlesUtils.parseKaraokeSubtitles(_stems!.textAss ?? "", splitSymbol: false);
      if (assSubtitle.isEmpty) {
        List<String> stemTextList = KaraokeSubtitlesUtils.splitTextIntoUnits(_stems!.text ?? "");
        for (int i = 0; i < stemTextList.length; i++) {
          String itemText = stemTextList[i];
          String lastText = itemText.substring(itemText.length - 1, itemText.length);
          if (KaraokeSubtitlesUtils.symbolRegex.hasMatch(lastText)) {
            itemText = itemText.substring(0, itemText.length - 1);
          }
          if (itemText.isNotEmpty) {
            String fistText = itemText.substring(0, 1);
            if (KaraokeSubtitlesUtils.symbolRegex.hasMatch(fistText)) {
              itemText = itemText.substring(1, itemText.length);
            }
          }

          QuizModelOptions? itemOption;
          if(i < options.length){
            if(options[i]?.text?.trim().toLowerCase() == itemText.toLowerCase()){
              itemOption = options[i];
            }
          }

          bool r = itemText.toLowerCase() == stemKeyTone.toLowerCase();
          if (r) allRightCount++;
          wordList.add(_KaraokeExplosiveWordsData(
            text: stemTextList[i],
            key: GlobalKey(),
            index: i,
            rightKey: r,
            audio: itemOption?.audioUrl,
            audioFile: itemOption?.audioFileUrl,
          ));
        }
      } else {
        for (int i = 0; i < assSubtitle.length; i++) {
          String itemText = assSubtitle[i].text;
          String lastText = itemText.substring(itemText.length - 1, itemText.length);
          if (KaraokeSubtitlesUtils.symbolRegex.hasMatch(lastText)) {
            itemText = itemText.substring(0, itemText.length - 1);
          }
          if (itemText.isNotEmpty) {
            String fistText = itemText.substring(0, 1);
            if (KaraokeSubtitlesUtils.symbolRegex.hasMatch(fistText)) {
              itemText = itemText.substring(1, itemText.length);
            }
          }

          QuizModelOptions? itemOption;
          if(i < options.length){
            if(options[i]?.text?.trim().toLowerCase() == itemText.toLowerCase()){
              itemOption = options[i];
            }
          }

          bool r = itemText.toLowerCase() == stemKeyTone.toLowerCase();
          if (r) allRightCount++;
          _KaraokeExplosiveWordsData iotemKaraoke = _KaraokeExplosiveWordsData(
            text: assSubtitle[i].text,
            key: GlobalKey(),
            index: i,
            rightKey: r,
            startTime: assSubtitle[i].startTime,
            endTime: assSubtitle[i].endTime,
            audio: itemOption?.audioUrl,
            audioFile: itemOption?.audioFileUrl,
          );
          wordList.add(iotemKaraoke);
        }
      }

      widget.listener?.onLog?.call("quiz： 选择核心词----解析的文本：${wordList.map((e) => e.text).join(" ")}");

      if (mounted) setState(() {});
    } catch (_) {
      
    }
  }

  bool get _showStemMedia => (_config?.isImageText ?? false) || (_config?.stemIsVideo ?? false) || (_config?.stemIsVideoText ?? false);

  bool get _hasStemVideo => (_config?.stemIsVideo ?? false) &&
      ((stemVideo?.videoFileUrl?.trim().isNotEmpty ?? false) ||
          (stemVideo?.videoUrl?.trim().isNotEmpty ?? false));

  Future<void> _preloadStemVideo() async {
    if (QuizPlayConfig.of(context).isDemo) {
      return;
    }
    if (!_hasStemVideo || _videoPreloaded) return;
    _videoPreloaded = true;
    try {
      await stemVideoController?.preload();
    } catch (_) {
      _videoPreloaded = false;
    }
  }

  Future<void> _stopStemMedia({
    bool resetIndicator = true,
    bool bumpSession = true,
  }) async {
    if (bumpSession) {
      _bumpStemAudioSession();
    }
    try {
      await audioPlayerEx.stop();
    } catch (_) {}
    try {
      await _effectAudioPlayer.stop();
    } catch (_) {}
    try {
      await _optionAudioPlayer.stop();
    } catch (_) {}
    try {
      await stemVideoController?.stopAndReset();
    } catch (_) {}
    _setAudioInteractionLocked(false);
    if (resetIndicator) {
      stemIsPlaying = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> _interruptStemFlowForVideoPlay() async {
    await _stopStemMedia();
    if (!mounted) return;
    isCheck = false;
    if (mounted) setState(() {});
  }

  void _setAudioInteractionLocked(bool value) {
    if (_audioInteractionLocked == value) return;
    _audioInteractionLocked = value;
    if (mounted) setState(() {});
  }

  Future<void> _playEffectAsset({
    required String assetPath,
    int? session,
    double? playbackRate,
  }) async {
    final String filePath = await QuizPlayAudioPlayer.materializeAssetToFile(
      assetPath: assetPath,
      prefix: 'packages/quiz_play/assets/',
    );
    if (!mounted) return;
    if (session != null && session != _stemAudioSession) return;
    try {
      await _effectAudioPlayer.playFileOrNetSync(
        filePath: filePath,
        playbackRate: playbackRate,
      );
    } catch (_) {}
  }

  Future<void> _playOptionAudio({
    String? filePath,
    String? url,
    int? session,
    double? playbackRate,
  }) async {
    if ((filePath == null || filePath.trim().isEmpty) &&
        (url == null || url.trim().isEmpty)) {
      return;
    }
    if (!mounted) return;
    if (session != null && session != _stemAudioSession) return;
    try {
      await _optionAudioPlayer.playFileOrNetSync(
        filePath: filePath,
        url: url,
        playbackRate: playbackRate,
      );
    } catch (_) {}
  }

  Future<void> _restartCurrentQuestionFlow() async {
    if (!mounted || _options == null || allCompleted) return;
    for (int i = 0; i < wordList.length; i++) {
      wordList[i].systemRead = false;
    }
    isCheck = true;
    _videoLocked = true;
    stemIsPlaying = false;
    if (mounted) setState(() {});
    await _preloadStemVideo();
    await _handlePlayAssetAudio();
  }

  void setWarpRowsList() {

  // 检查所有单词是否都已渲染
  for (int i = 0; i < wordList.length; i++) {
    RenderBox? ik = wordList[i].key?.currentContext?.findRenderObject() as RenderBox?;
    if (ik == null) {
      // 如果有单词还没渲染完成，延迟后重试
      Future.delayed(const Duration(milliseconds: 100), () {
        if (mounted) setWarpRowsList();
      });
      return;
    }
  }


    double width = 0;
    double borderW = warpItemBorder * 2;
    double expandedW = MediaQuery.of(context).size.width - warpPadding * 2;

    RenderBox? exRenderBox = warpExpandedKey.currentContext?.findRenderObject() as RenderBox?;
    if (exRenderBox != null) {
      expandedW = exRenderBox.size.width - warpPadding * 2;
    }

    List<_KaraokeExplosiveWordsData> rowsWords = [];

    for (int i = 0; i < wordList.length; i++) {
      RenderBox? ik = wordList[i].key?.currentContext?.findRenderObject() as RenderBox?;
      if (ik == null) continue;
      double itemW = ik.size.width; //每个文字的宽度

      double widthAll = itemW + borderW;
      if (i != 0 && i != wordList.length - 1) {
        widthAll += warpSpacing;
      }

      if (width + widthAll >= expandedW) {
        //判断加起来的宽度是否超出容器
        wordRowsList.add(rowsWords.toList());
        rowsWords.clear();
        width = 0;
      }
      width += widthAll;
      wordList[i].key = GlobalKey();
      rowsWords.add(wordList[i]);
      if (i == wordList.length - 1) {
        wordRowsList.add(rowsWords.toList());
      }
    }

    widget.listener?.onLog?.call("quiz： 选择核心词----显示的文本：${rowsWords.map((e) => e.text).join(" ")}");

    wordRowsRead = true;
    if (mounted) setState(() {});
  }

  Future<void> initData() async {
    if (blowItUp) {
      isRead = true;
      isCheck = false;
      _videoLocked = false;
      if (mounted) setState(() {});
      logStep = QuizLogStepModel(
        startTime: DateTime.now(),
        trigger: QuizLogTrigger.click,
        details: QuizLogStepDetails(
          target: _normalizedOptionText(),
        ),
      );
      return;
    }
    blowItUp = true;
    _animationController.forward();
    await Future.delayed(Duration(milliseconds: animationMilliseconds));
    animationMilliseconds = 0;
    isRead = true;
    isCheck = false;
    _videoLocked = false;
    if (mounted) setState(() {});

    logStep = QuizLogStepModel(
      startTime: DateTime.now(),
      trigger: QuizLogTrigger.click,
      details: QuizLogStepDetails(
        target: _normalizedOptionText(),
      ),
    );
  }

  String _normalizedOptionText() {
    String optionDataText = _options?.text ?? "";
    if (optionDataText.isNotEmpty) {
      String lastOptionData = optionDataText.substring(
          optionDataText.length - 1, optionDataText.length);
      if (KaraokeSubtitlesUtils.symbolRegex.hasMatch(lastOptionData)) {
        optionDataText = optionDataText.substring(0, optionDataText.length - 1);
      }

      if (optionDataText.isNotEmpty) {
        String fistOptionData = optionDataText.substring(0, 1);
        if (KaraokeSubtitlesUtils.symbolRegex.hasMatch(fistOptionData)) {
          optionDataText = optionDataText.substring(1, optionDataText.length);
        }
      }
    }
    return optionDataText;
  }

  Future<void> selectItem(_KaraokeExplosiveWordsData data) async {
    // 文本考核题型中，作答操作需要优先打断当前题干音频/视频。
    await _stopStemMedia();
    for (int i = 0; i < wordList.length; i++) {
      wordList[i].systemRead = false;
    }
    if (data.isErr) return;
    isCheck = true;

    String dataText = data.text;
    String lastDataText =
        dataText.substring(dataText.length - 1, dataText.length);
    if (KaraokeSubtitlesUtils.symbolRegex.hasMatch(lastDataText)) {
      dataText = dataText.substring(0, dataText.length - 1);
    }
    if (dataText.isNotEmpty) {
      String fistDatatext = dataText.substring(0, 1);
      if (KaraokeSubtitlesUtils.symbolRegex.hasMatch(fistDatatext)) {
        dataText = dataText.substring(1, dataText.length);
      }
    }

    logStep.endTime = DateTime.now();
    logStep.details?.match = dataText;
    logModel.steps.add(logStep.copyWith());
    if (mounted) widget.listener?.onStep?.call(logModel);
    logStep.startTime = DateTime.now();

    if(_config?.isOptionAudioPermitted == true){
      _setAudioInteractionLocked(true);
      await _playOptionAudio(
        url: data.audio,
        filePath: data.audioFile,
        playbackRate: QuizPlayConfig.of(context).playSpeed,
      );
      _setAudioInteractionLocked(false);
    }
    

    if (data.rightKey) {
      data.selected = true;
      if (mounted) setState(() {});
      int rightCount = 0;

      await AssetAudioUtils.playBingo();
      for (int i = 0; i < wordRowsList.length; i++) {
        for (int j = 0; j < wordRowsList[i].length; j++) {
          if (wordRowsList[i][j].selected) rightCount++;
        }
      }
      if (allRightCount == rightCount) {
        /// 全部完成
        allCompleted = true;
        _videoLocked = true;
        await stemVideoController?.stopAndReset();
        Future.delayed(const Duration(milliseconds: 1500), () {
          logModel.endTime = DateTime.now();
          if (mounted) widget.listener?.onFinish?.call(logModel);
        });
      }
      isCheck = false;
      if (mounted) setState(() {});
    } else {
      errorCount++;
      if (mounted) widget.listener?.onErrorCount?.call(errorCount);

      // errTipsCount--;
      data.isErr = true;
      if (mounted) setState(() {});

      await AssetAudioUtils.playErr();
      data.isErr = false;
      isCheck = false;
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    isPad = MediaQuery.of(context).size.shortestSide >= 600;

    Widget stemAudioPlayButton({double? top}) {
      final bool hasStemAudio = (_stems?.audioUrl?.trim().isNotEmpty ?? false) ||
          (_stems?.audioFileUrl?.trim().isNotEmpty ?? false);
      final bool isImageStemWithInternalAudioButton =
          (_config?.isImageText ?? false) &&
          !(_config?.stemIsVideo ?? false) &&
          !(_config?.stemIsVideoText ?? false);
      final bool shouldShowExternalButton =
          (_config?.isStemAudioPermitted ?? false) &&
          hasStemAudio &&
          !isImageStemWithInternalAudioButton;
      return Opacity(
        opacity: shouldShowExternalButton ? 1 : 0,
        child: Container(
          margin: EdgeInsets.only(top: top ?? 16.wMin),
          child: PlayIconButton(
            playing: stemIsPlaying,
            testId: '${widget.data?.type ?? 'unknown'}_play_audio_button',
            testLabel: _stems?.text ?? '',
            onTap: () {
              if (isCheck) return;
              _handlePlayAssetAudio();
            },
          ),
        ),
      );
    }

    Widget imageWidget({bool expand = true}) {
      final double mediaSize = isPad ? 420.wMin : 500.wMin;
      final bool isVideoInteractionEnabled =
          !_videoLocked && !_audioInteractionLocked;
      final Widget child = (_config?.isImageText ?? false)
          ? Container(
              alignment: Alignment.center,
              child: AnimatedBuilder(
                animation: _imageScaleAnimation,
                builder: (BuildContext context, Widget? child) {
                  return Transform.scale(
                    scale: _imageScaleAnimation.value,
                    child: child,
                  );
                },
                child: ((_config?.stemIsVideo ?? false) || (_config?.stemIsVideoText ?? false))
                    ? TipsVideoWidget(
                        posterPath: (_stems?.imageUrl?.trim().isNotEmpty ?? false) ? _stems!.imageUrl!.trim() : '',
                        videoPath: stemVideo?.videoFileUrl ?? stemVideo?.videoUrl ?? '',
                        autoPlayMuted: stemVideo?.isMute ?? false,
                        glossList: _stems?.gloss,
                        width: mediaSize,
                        height: mediaSize,
                        controller: stemVideoController,
                        startSeconds: stemVideo?.startSeconds,
                        endSeconds: stemVideo?.endSeconds,
                        lines: stemVideo?.lines,
                        ass: stemVideo?.ass,
                        translateAss: stemVideo?.chineseTranslateAss,
                        showExpandButton: isVideoInteractionEnabled,
                        enableInternalTapToPlay: isVideoInteractionEnabled,
                        showCenterPlayButton: isVideoInteractionEnabled,
                        borderLight: stemIsPlaying,
                        lightEffect: stemIsPlaying,
                        hideCenterPlayButtonUntilFirstPlay: false,
                        onWillPlay: () async {
                          if (!isVideoInteractionEnabled) return;
                          isPause=false;
                          await _interruptStemFlowForVideoPlay();
                        },
                        onPlayingChanged: (playing) {
                          stemIsPlaying = playing;
                          if (mounted) setState(() {});
                        },
                      )
                    : TipsImageWidget(
                        path: _stems?.imageUrl ?? '',
                        filePath: _stems?.imageFileUrl ?? '',
                        glossList: _stems?.gloss,
                        width: mediaSize,
                        height: mediaSize,
                        showTrumpet: _config?.isStemAudioPermitted ?? false,
                        playing: stemIsPlaying,
                        testId: '${widget.data?.type ?? 'unknown'}_image_item',
                        testLabel: _stems?.text ?? '',
                        playTestId: '${widget.data?.type ?? 'unknown'}_play_audio_button',
                        playTestLabel: _stems?.text ?? '',
                        onPlay: () {
                          if (isCheck) return;
                          _handlePlayAssetAudio();
                        },
                      ),
              ),
            )
          : (_config?.stemIsVideo ?? false)
              ? Container(
                  alignment: Alignment.center,
                  child: SizedBox(
                    width: mediaSize,
                    height: mediaSize,
                    child: TipsVideoWidget(
                      posterPath: (_stems?.imageUrl?.trim().isNotEmpty ?? false)
                          ? _stems!.imageUrl!.trim()
                          : '',
                      videoPath: stemVideo?.videoFileUrl ?? stemVideo?.videoUrl ?? '',
                      autoPlayMuted: stemVideo?.isMute ?? false,
                      glossList: _stems?.gloss,
                      width: mediaSize,
                      height: mediaSize,
                      controller: stemVideoController,
                      startSeconds: stemVideo?.startSeconds,
                      endSeconds: stemVideo?.endSeconds,
                      lines: stemVideo?.lines,
                      ass: stemVideo?.ass,
                      translateAss: stemVideo?.chineseTranslateAss,
                      showExpandButton: isVideoInteractionEnabled,
                      enableInternalTapToPlay: isVideoInteractionEnabled,
                      showCenterPlayButton: isVideoInteractionEnabled,
                      borderLight: stemIsPlaying,
                      lightEffect: stemIsPlaying,
                      // 文本考核题型中视频进入后不自动播放，保留中间播放按钮。
                      hideCenterPlayButtonUntilFirstPlay: false,
                      onWillPlay: () async {
                        if (!isVideoInteractionEnabled) return;
                        await _interruptStemFlowForVideoPlay();
                      },
                      onPlayingChanged: (playing) {
                        stemIsPlaying = playing;
                        if (mounted) setState(() {});
                      },
                    ),
                  ),
                )
              : Container(
                  child: null,
                );
      if (!expand) return child;
      return Expanded(
        flex: 6,
        child: child,
      );
    }

    // 将包含"ng"的部分高亮
    List<TextSpan> buildTextSpans(String text, Color? highlightColor) {
      List<TextSpan> spans = [];

      if (text.toLowerCase() == stemKeyTone.toLowerCase()) {
        spans.add(TextSpan(
          text: text,
          style: TextStyle(color: highlightColor), // 高亮文本样式
        ));
      } else {
        spans.add(TextSpan(text: text));
      }
      return spans;
    }

    Widget textItemWidgetText(_KaraokeExplosiveWordsData data) {
      QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
      return Container(
        padding: EdgeInsets.symmetric(horizontal: 12.wMin, vertical: 3.wMin),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: !data.systemRead
              ? Colors.transparent
              : quizPlayStyle.cTextBrand.withValues(alpha: 0.8),
        ),
        child: TweenAnimationBuilder<Color?>(
          duration: const Duration(milliseconds: 200),
          tween: ColorTween(
            begin: quizPlayStyle.cTextPrimary,
            end: errTipsCount <= 0 || allCompleted
                ? Colors.blue
                : quizPlayStyle.cTextPrimary,
          ),
          builder: (context, value, child) {
            return Text.rich(TextSpan(
              style: TextStyle(
                fontSize: 67.wMin * quizPlayStyle.fontSizeMultiple,
                color: quizPlayStyle.cTextPrimary,
                fontWeight: FontWeight.w700,
              ),
              children: buildTextSpans(data.text, value),
            ));
          },
        ),
      );
    }

    List<Color> textColors(_KaraokeExplosiveWordsData data, double value) {
      List<Color> contentColor = [
        Colors.white.withOpacity(0.4 * value),
        Colors.white.withOpacity(0.0001 * value),
        Colors.white.withOpacity(0.0001 * value),
        Colors.white.withOpacity(0.1 * value),
      ];
      if (data.isTap) {
        contentColor = [
          const Color(0xff5CFFD3).withOpacity(0.9),
          const Color(0xffB1FFEA).withOpacity(0.594),
        ];
      } else if (data.isErr) {
        contentColor = [
          const Color(0xffFF5F61).withOpacity(0.152),
          const Color(0xffFF525D).withOpacity(0.38),
        ];
      } else if (data.selected) {
        contentColor = [
          Colors.green,
          Colors.green,
        ];
      }
      return contentColor;
    }

    Widget textItemWidget(_KaraokeExplosiveWordsData data) {
      return GestureDetector(
        onTapDown: (details) {
          if (isCheck) return;
          if (data.selected) return;
          if (allCompleted) return;
          data.isTap = true;
          if (mounted) setState(() {});
        },
        onTapUp: (details) {
          if (isCheck) return;
          if (data.selected) return;
          if (allCompleted) return;
          data.isTap = false;
          if (mounted) setState(() {});
          selectItem(data);
        },
        onTapCancel: () {
          if (data.selected) return;
          if (allCompleted) return;
          data.isTap = false;
          if (mounted) setState(() {});
        },
        child: TestBoxWidget(
          id: '${widget.data?.type ?? 'unknown'}_word_chip',
          label: data.text,
          child: ErrShakeWidget(
            shakeOffset: 3,
            scaleOneTime: false,
            shakeCount: 2,
            showAnimation: true,
            shakeDuration: const Duration(milliseconds: 200),
            shake: data.isErr,
            scale: false,
            child: AnimatedContainer(
              key: data.key,
              duration: Duration(milliseconds: animationMilliseconds),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                gradient: RadialGradient(
                  colors: data.isTap
                      ? [
                          const Color(0xffE3FFF4).withOpacity(0.279),
                          const Color(0xffDFFFEF).withOpacity(0.207),
                        ]
                      : !data.isErr
                          ? [
                              const Color(0xff808080).withOpacity(blowItUp ? 0.3 : 0),
                              const Color(0xff808080).withOpacity(blowItUp ? 0.3 : 0),
                            ]
                          : [
                              const Color(0xffFF9394),
                              const Color(0xffB95253),
                            ],
                ),
              ),
              child: TweenAnimationBuilder(
                duration: const Duration(milliseconds: 200),
                tween: Tween<double>(
                  begin: blowItUp ? 0 : 1,
                  end: blowItUp ? 1 : 0,
                ),
                builder: (context, value, child) {
                  return CustomPaint(
                    painter: GradientBorderPainter(
                      strokeWidth: 1 * value,
                      radius: BorderRadius.circular(8),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: textColors(data, value),
                      ),
                    ),
                    child: textItemWidgetText(data),
                  );
                },
              ),
            ),
          ),
        ),
      );
    }

    Widget textWidget({bool centerWithMedia = false, bool expanded = true}) {
      Widget body = Container();
      if (!wordRowsRead) {
        body = Opacity(
          key: const ValueKey(false),
          opacity: 0,
          child: Wrap(
            children: List.generate(wordList.length, (index) {
              return textItemWidget(wordList[index]);
            }),
          ),
        );
      } else {
        body = AnimatedBuilder(
          key: const ValueKey(true),
          animation: _animationController,
          builder: (context, child) {
            return AnimatedOpacity(
              duration: const Duration(milliseconds: 300),
              opacity: wordRowsRead ? 1 : 0,
              child: Column(
                mainAxisAlignment: centerWithMedia
                    ? MainAxisAlignment.center
                    : (_config?.stemIsText ?? true
                        ? MainAxisAlignment.center
                        : MainAxisAlignment.start),
                children: [
                  Visibility(
                    // 仅视频题干时，将独立 TTS 按钮放到文字区域上方；图片模式保持原来的图片区入口。
                    visible: (_config?.stemIsVideo ?? false) &&
                        (_config?.isStemAudioPermitted ?? false) &&
                        (wordList.isNotEmpty),
                    child: Container(
                      margin: EdgeInsets.only(bottom: 50.wMin),
                      child: PlayIconButton(
                        playing: stemIsPlaying,
                        testId: '${widget.data?.type ?? 'unknown'}_play_audio_button',
                        testLabel: _stems?.text ?? '',
                        onTap: () {
                          if (isCheck) return;
                          _handlePlayAssetAudio();
                        },
                      ),
                    ),
                  ),
                  ListView.separated(
                    itemCount: wordRowsList.length,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    separatorBuilder: (context, index) => SizedBox(height: _animationController.value * 8.wMin),
                    itemBuilder: (context, index) {
                      double sp = -6.wMin;
                      double spacing = -sp + (warpSpacing - (sp)) * _animationController.value;
                      return Wrap(
                        runSpacing: spacing,
                        spacing: spacing,
                        alignment: WrapAlignment.center,
                        children:
                            List.generate(wordRowsList[index].length, (index1) {
                          return textItemWidget(wordRowsList[index][index1]);
                        }),
                      );
                    },
                  ),
                ],
              ),
            );
          },
        );
      }

      final Widget child = AnimatedContainer(
        width: double.infinity,
        duration: Duration(milliseconds: animationMilliseconds),
        alignment: centerWithMedia
            ? Alignment.center
            : (_showStemMedia ? Alignment.topCenter : Alignment.center),
        margin: EdgeInsets.symmetric(
          horizontal: warpPadding,
          vertical: 20.wMin,
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          transitionBuilder: (child, animation) {
            return FadeTransition(opacity: animation, child: child);
          },
          child: body,
        ),
      );
      if (!expanded) return child;
      return Expanded(
        flex: 4,
        child: child,
      );
    }

    Widget stemWidget() {
      return SizedBox(
        width: isPad ? 520.wMin : 560.wMin,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            imageWidget(expand: false),
            SizedBox(height: 30.wMin),
            stemAudioPlayButton(top: 0),
          ],
        ),
      );
    }

    Widget answerWidget() {
      return Container(
        constraints: BoxConstraints(
          maxWidth: 1100.wMin,
          minWidth: isPad ? 700.wMin : 820.wMin,
        ),
        alignment: Alignment.center,
        child: textWidget(centerWithMedia: true, expanded: false),
      );
    }

    Widget bodyWidget() {
      if (_showStemMedia) {
        return Center(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              stemWidget(),
              SizedBox(width: 20.wMin),
              answerWidget(),
            ],
          ),
        );
      }
      return Column(
        children: [
          textWidget(),
        ],
      );
    }

    return SizedBox(
      height: double.infinity,
      width: double.infinity,
      child: bodyWidget(),
    );
  }

  // 序列动画
  void _initSequenceAnimation() {
    _imageScaleAnimationController = AnimationController(
      duration: const Duration(milliseconds: 350),
      vsync: this,
    );

    _imageScaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.0, end: 1.08).chain(CurveTween(
            curve: const Interval(0.0, 0.8, curve: Curves.easeInOut))),
        weight: 7,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.08, end: 1.0).chain(CurveTween(
            curve: const Interval(0.8, 1.0, curve: Curves.easeInOut))),
        weight: 3,
      ),
    ]).animate(_imageScaleAnimationController);
  }

  Future<void> _handlePlayAssetAudio() async {
    if (QuizPlayConfig.of(context).isDemo) return;
    double playSpeed = QuizPlayConfig.of(context).playSpeed;

    final int session = ++_stemAudioSession;
    await _stopStemMedia(resetIndicator: false, bumpSession: false);
    stemIsPlaying = true;
    _setAudioInteractionLocked(true);
    if (mounted) setState(() {});

    await _playEffectAsset(
      assetPath: 'audios/find_word.mp3',
      session: session,
    );
    if (isPause || !mounted || session != _stemAudioSession) {
      stemIsPlaying = false;
      _setAudioInteractionLocked(false);
      if (mounted) setState(() {});
      return;
    }
    await _playEffectAsset(
      assetPath: 'audios/on_tap.wav',
      session: session,
    );
    if (isPause || !mounted || session != _stemAudioSession) {
      stemIsPlaying = false;
      _setAudioInteractionLocked(false);
      if (mounted) setState(() {});
      return;
    }

    try {
      await _playOptionAudio(
        url: _options?.audioUrl,
        filePath: _options?.audioFileUrl,
        session: session,
        playbackRate: playSpeed,
      );
    } catch (e) {
      await _recoverAudioPlayerIfNeeded(e);
    }
    if (isPause || !mounted || session != _stemAudioSession) {
      stemIsPlaying = false;
      _setAudioInteractionLocked(false);
      if (mounted) setState(() {});
      return;
    }

    await _handlePlayStemAudio();
  }

  // 播放完整句子
  Future<void> _handlePlayStemAudio() async {
    // 文本考核题型统一为：辅助播放只播 TTS，视频保持手动播放。
    await _stopStemMedia(resetIndicator: false, bumpSession: false);
    if (_config?.isStemAudioPermitted ?? false) {
      double playSpeed = QuizPlayConfig.of(context).playSpeed;

      stemIsPlaying = true;
      _setAudioInteractionLocked(true);
      if (mounted) setState(() {});

      final int session = ++_stemAudioSession;
      try {
        await audioPlayerEx.playFileOrNetSync(
          filePath: _stems?.audioFileUrl,
          url: _stems?.audioUrl,
          playbackRate: playSpeed,
        );
      } catch (e) {
        await _recoverAudioPlayerIfNeeded(e);
      }
      if (!mounted || session != _stemAudioSession) return;
      stemIsPlaying = false;
      _setAudioInteractionLocked(false);
      if (mounted) setState(() {});
      initData();
    } else {
      stemIsPlaying = false;
      _setAudioInteractionLocked(false);
      if (mounted) setState(() {});
      initData();
    }
  }

  @override
  void dispose() {
    _bumpStemAudioSession();
    unawaited(stemVideoController?.release());
    _audioPositionSub?.cancel();
    audioPlayerEx.dispose();
    _effectAudioPlayer.dispose();
    _optionAudioPlayer.dispose();
    stateController?.cancel();
    _imageScaleAnimationController.dispose();
    super.dispose();
  }
}

class _KaraokeExplosiveWordsData {
  String text;

  /// 系统读到
  bool systemRead = false;
  int startTime;
  int endTime;
  bool selected = false;
  GlobalKey? key;
  bool isErr = false;
  int index;
  bool isTap = false;
  bool rightKey;

  String? audio;
  String? audioFile;

  _KaraokeExplosiveWordsData({
    required this.text,
    required this.index,
    this.rightKey = false,
    this.startTime = -1,
    this.endTime = -1,
    this.audio,
    this.audioFile,
    this.key,
  });
}
