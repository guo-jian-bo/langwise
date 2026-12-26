import 'dart:async';
import 'dart:io';

import 'package:audio_player_ex/audio_player_ex.dart';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/material.dart';
import 'package:pinput/pinput.dart';
import 'package:quiz_play/component/play_icon_button.dart';
import 'package:quiz_play/utils/utils.dart';
import 'package:ui_essentials/ui_essentials.dart';

import '../component/custom_painter/custom_image_painter.dart';
import '../component/custom_painter/gradient_border_painter.dart';
import '../component/errShakeWidget.dart';
import '../component/successful_pairing_widget.dart';
import '../models/quiz_operation_steps_model.dart';
import '../quiz_play.dart';
import '../utils/asset_audio_utils.dart';
import '../utils/config.dart';
import '../utils/input_filter_utils.dart';
import '../utils/keyboard_utils.dart';


Map<String, dynamic> test = {
  "uid": 1092107,
  "type": "WORD_COMPLETION",
  "purpose": "LEARN",
  "contentList": [
    {
      "uid": 139623,
      "type": "EN_PHRASE",
      "semanticId": 1208084
    }
  ],
  "stems": [
    {
      "text": "drinking a gla{{1}} of water",
      "gloss": [
        {
          "lang": "en",
          "text": "the act of taking in a clear liquid from a container to satisfy thirst"
        },
        {
          "lang": "zh",
          "text": "将透明液体从容器中送入口中咽下以解渴的行为"
        }
      ],
      "audioUrl": "https://track.timelywise.cn/knowledge/tts/EFEE4F8D84065131F94E625DB4BC3517.mp3?auth_key=1793349186-b3143rlfqp9z-0-38330419b715b9663e7d7bc49d07139e",
      "styleId": 10,
      "imageUrl": "https://img.timelywise.cn/knowledge/semantic/89199FE9BFB987F39F67C1B52B3B5423.webp?auth_key=1793349186-2wrlqnz0ez02-0-4df7dc714dc64c326f93480d4c5d97fc",
      "imageKey": "knowledge/semantic/89199FE9BFB987F39F67C1B52B3B5423.webp",
      "imageMd5": "89199FE9BFB987F39F67C1B52B3B5423",
      "video": {
        "styleId": 10,
        "videoId": 2509786,
        "videoUrl": "https://video.timelywise.cn/video/generated/239755899E20D346CA5899D18034C9E0.mp4?auth_key=1793349186-a9qaqqx6a86m-0-e70b245ef3d1a5bb120bcb240f7f39ab",
        "videoKey": "video/generated/239755899E20D346CA5899D18034C9E0.mp4",
        "duration": 5.18,
        "startSeconds": 0,
        "endSeconds": 5.18,
        "md5": "239755899E20D346CA5899D18034C9E0",
        "isMute": false,
        "firstFrameUrl": "https://img.timelywise.cn/knowledge/semantic/89199FE9BFB987F39F67C1B52B3B5423.webp?auth_key=1793349186-2wrlqnz0ez02-0-4df7dc714dc64c326f93480d4c5d97fc",
        "firstFrameKey": "knowledge/semantic/89199FE9BFB987F39F67C1B52B3B5423.webp",
        "firstFrameMd5": "89199FE9BFB987F39F67C1B52B3B5423",
        "ass": "Dialogue: 0,0:00:00.00,0:00:05.05,Default,,0,0,0,,{\\k1}Mm,{\\k396} {\\k51}so {\\k57}good.",
        "translateAss": [
          {
            "lang": "zh",
            "text": "Dialogue: 0,0:00:00.00,0:00:05.05,Default,,0,0,0,,嗯，棒极了。"
          }
        ]
      }
    }
  ],
  "options": [
    {
      "text": "s"
    },
    {
      "text": "z"
    },
    {
      "text": "ss",
      "positions": [
        1
      ]
    }
  ],
  "config": {
    "uid": 1402,
    "stemDisplay": "IMAGE_TEXT",
    "optionDisplay": "TEXT",
    "preTeaching": null,
    "stemAudio": true,
    "optionAudio": false,
    "questionAudio": null,
    "inputMode": "TYPING",
    "autoAlign": null,
    "highlight": true,
    "followSentence": null,
    "breakdownLevel": null,
    "optionCount": null,
    "errorCount": null
  },
  "guide": [
    {
      "lang": "en",
      "text": "Look at the picture and the word with missing letters. Choose the correct letters or letter groups to complete the word. You can tap to listen to the word."
    },
    {
      "lang": "zh",
      "text": "观察图片和带空缺字母的单词。选择正确的字母或字母组合来补全单词。可点击听单词发音。"
    }
  ],
  "estimatedTime": 17.16,
  "status": "LEARNED",
  "correct": true,
  "duration": 8,
  "result": "excellent",
  "access": "NORMAL"
};




class SpellingErrorWord extends StatefulWidget {
  final QuizModel? data;
  final QuizPlayListener? listener;

  /// 单词-拼写易错
  const SpellingErrorWord({super.key, this.listener, this.data});

  @override
  State<SpellingErrorWord> createState() => _SpellingErrorWordState();
}

class _SpellingErrorWordState extends State<SpellingErrorWord> with TickerProviderStateMixin {
  /// 日志
  QuizLogModel logModel = QuizLogModel();
  QuizLogStepModel logStep = QuizLogStepModel();

  /// 错误次数
  int errorCount = 0;

  String stemImg = "";
  String stemFileImg = "";
  String? stemAudio;
  String? stemFileAudio;
  String stemText = "";
  List<QuizModelGloss?>? gloss;
  QuizModelVideo? stemVideo;
  TipsVideoWidgetController? stemVideoController;

  bool isStemPlaying = false;

  QuizModelConfig quizModelConfig = QuizModelConfig();

  /// 文字题目
  List<_SpellingErrorWordSubjectData> subjectDataList = [];

  /// 选项
  List<_SpellingErrorWordOptionData> optionList = [];

  /// 当前题的空位置下标
  int currentItemIndex = -1;

  /// 当前题全部填充完成
  bool allFill = false;

  bool allFillSclae = false;

  GlobalKey mainGlobalkey = GlobalKey();

  bool isPad = false;

  bool isRead = false;

  bool animationFlag = false;

  /// 显示成功动画
  bool showSuccessAnimation = false;
  bool _videoLocked = false;

  StreamSubscription<QuizStateType>? stateController;

  bool isDemo = true;

  AudioPlayerEx audioPlayerEx = AudioPlayerEx(businessKey: QuizAudioErrorMonitor.instance.businessKey);

  @override
  void initState() {
    super.initState();
    // widget.data = QuizModel.fromJson(test);

    if (widget.data != null) {
      logModel.exerciseId = widget.data?.uid;

      setParamData();
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        KeyboardUtils.showKeyboard();
        isDemo = QuizPlayConfig.of(context).isDemo;
        logModel.startTime = DateTime.now();
        if (mounted) widget.listener?.onStep?.call(logModel);
        stateListener();
        isPad = MediaQuery.of(context).size.shortestSide >= 600;
        if (mounted) setState(() {});
        getSplitStemData();
      });
    }
  }

  /// 监听全局暂停事件，进入 pauseAll 时统一停掉 stem/option 所有媒体
  void stateListener() {
    stateController?.cancel();
    stateController = QuizPlayConfig.of(context).stateController?.stream.listen((state) async {
      if (state == QuizStateType.pauseAllState) {
        await audioPlayerEx.stop();
        isStemPlaying = false;
        await stemVideoController?.stopAndReset();
        for (final item in optionList) {
          item.isPlaying = false;
          await item.videoController?.stopAndReset();
        }
        if (mounted) setState(() {});
      }
    });
  }

  void setParamData() {
    if (widget.data == null) return;
    optionList.clear();
    subjectDataList.clear();
    List<QuizModelStems?> stems = widget.data?.stems ?? [];
    if (stems.isEmpty) return;
    QuizModelStems? currentStems = stems.first;
    if (currentStems == null) return;
    quizModelConfig = widget.data?.config ?? QuizModelConfig();
    // quizModelConfig.inputMode = "TYPING";
    // quizModelConfig.stemDisplay = "AUDIO";
    // quizModelConfig.optionDisplay = "TEXT";
    stemImg = currentStems.imageUrl ?? "";
    stemFileImg = currentStems.imageFileUrl ?? "";
    stemAudio = currentStems.audioUrl;
    stemFileAudio = currentStems.audioFileUrl;
    stemVideo = currentStems.video;
    stemVideoController = quizModelConfig.stemIsVideo ? TipsVideoWidgetController() : null;
    _videoLocked = false;
    String? currentText = currentStems.text;
    stemText = currentText ?? "";
    gloss = currentStems.gloss;

    if (currentText == null) return;

    // 测试数据
    // currentText = "ap{{1}}l{{2}}";
    // widget.data?.options?.first?.text = "p";
    // widget.data?.options?.first?.positions = [1];
    // widget.data?.options?[2]?.text = "le";
    // widget.data?.options?[2]?.positions = [2];

    RegExp regExp = RegExp(r'{{(\d+)}}');
    Iterable<Match> matches = regExp.allMatches(currentText);
    if (matches.isEmpty) {
      // 没有占位符，整个文本作为一部分
      subjectDataList.add(_SpellingErrorWordSubjectData(
        text: currentText,
        isBlank: false,
        key: GlobalKey(),
        width: 60,
        height: 60,
        textKey: GlobalKey(),
      ));
      return;
    }

    // 处理多个占位符
    List<Match> matchList = matches.toList();
    int lastEnd = 0;

    for (int i = 0; i < matchList.length; i++) {
      Match match = matchList[i];
      int start = match.start;
      int end = match.end;

      // 添加占位符前的文本部分
      if (start > lastEnd) {
        String beforeText = currentText.substring(lastEnd, start);
        if (beforeText.isNotEmpty) {
          subjectDataList.add(_SpellingErrorWordSubjectData(
            text: beforeText,
            isBlank: false,
            complete: true,
            key: GlobalKey(),
            width: 60,
            height: 60,
            textKey: GlobalKey(),
          ));
        }
      }

      // 添加占位符对应的选项
      int? n = int.tryParse(match.group(1) ?? "");
      QuizModelOptions? resOption = getOption(n);
      if (resOption != null) {
        subjectDataList.add(_SpellingErrorWordSubjectData(
          text: resOption.text ?? "",
          isBlank: true,
          inputController: TextEditingController(),
          focusNode: FocusNode(),
          key: GlobalKey(),
          width: 60,
          height: 60,
          textKey: GlobalKey(),
        ));
      }

      lastEnd = end;
    }

    // 添加最后一个占位符后的文本部分
    if (lastEnd < currentText.length) {
      String afterText = currentText.substring(lastEnd);
      if (afterText.isNotEmpty) {
        subjectDataList.add(_SpellingErrorWordSubjectData(
          text: afterText,
          isBlank: false,
          complete: true,
          key: GlobalKey(),
          width: 60,
          height: 60,
          textKey: GlobalKey(),
        ));
      }
    }

    // 找到第一个空白位置作为当前项
    for (int i = 0; i < subjectDataList.length; i++) {
      if (subjectDataList[i].isBlank) {
        currentItemIndex = i;
        break;
      }
    }

    List<QuizModelOptions?> options = widget.data?.options ?? [];
    for (int i = 0; i < options.length; i++) {
      if (options[i] == null) continue;

      optionList.add(_SpellingErrorWordOptionData(
        text: options[i]!.text ?? "",
        key: GlobalKey(),
        showMill: 300 + (i * 200),
        audio: options[i]!.audioUrl,
        audioFile: options[i]!.audioFileUrl,
        image: options[i]!.imageUrl,
        video: options[i]!.video,
        videoController: quizModelConfig.optionIsVideo ? TipsVideoWidgetController() : null,
      ));
    }
  }

  QuizModelOptions? getOption(int? n) {
    if (n == null) return null;
    List<QuizModelOptions?> options = widget.data?.options ?? [];
    if (options.isEmpty) return null;
    for (int i = 0; i < options.length; i++) {
      if (options[i] == null) continue;
      List<int?> positions = options[i]!.positions ?? [];
      if (positions.isEmpty) continue;
      int? position = positions.first;
      if (position == null) continue;
      if (position == n) {
        return options[i];
      }
    }
    return null;
  }

  @override
  void dispose() {
    stateController?.cancel();
    audioPlayerEx.dispose();
    unawaited(stemVideoController?.release());
    for (final item in optionList) {
      unawaited(item.videoController?.release());
    }
    super.dispose();
  }

  bool get isLandscape => mounted ? MediaQuery.of(context).orientation == Orientation.landscape : mounted;

  void getSplitStemData() async {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      double itemH = 60;
      for (int i = 0; i < optionList.length; i++) {
        RenderBox? itemRen = optionList[i].key?.currentContext?.findRenderObject() as RenderBox?;
        if (itemRen == null) continue;
        optionList[i].width = itemRen.size.width - 28.wMin;
        optionList[i].height = itemRen.size.height;
        itemH = itemRen.size.height;
      }

      for (int i = 0; i < subjectDataList.length; i++) {
        subjectDataList[i].width = itemH;
        subjectDataList[i].height = itemH;
      }

      animationFlag = false;
      if (mounted) setState(() {});

      for (int i = 0; i < optionList.length; i++) {
        Future.delayed(Duration(milliseconds: optionList[i].showMill), () {
          optionList[i].initShow = true;
          if (mounted) setState(() {});
        });
      }

      isRead = true;
      if (mounted) setState(() {});

      await _preloadAllVideos();
      await Future.delayed(const Duration(milliseconds: 100));

      Future.delayed(const Duration(milliseconds: 1000), () {
        logStep.startTime = DateTime.now();
        playStemAudio(
          isPlayFlag: quizModelConfig.stemAudio ?? true,
          onRes: () {
            for (int i = 0; i < subjectDataList.length; i++) {
              if (subjectDataList[i].isBlank) {
                subjectDataList[i].focusNode?.requestFocus();
                break;
              }
            }
          },
        );
      });
    });
  }

  void playStemAudio({bool isPlayFlag = true, void Function()? onRes}) {
    if (!mounted) return;
    if (QuizPlayConfig.of(context).isDemo) {
      onRes?.call();
      return;
    }
    if (!isPlayFlag) {
      onRes?.call();
      return;
    }
    // 文本考核题型统一为：题干播放只播 TTS，视频保持手动播放。
    _stopStemMedia().then((_) {
      isStemPlaying = true;
      if (mounted) setState(() {});

      audioPlayerEx.playFileOrNetSync(
        playbackRate: QuizPlayConfig.of(context).playSpeed,
        url: stemAudio,
        filePath: stemFileAudio,
      ).then((_) {
        isStemPlaying = false;
        if (mounted) setState(() {});
        onRes?.call();
      }).catchError((e){
        isStemPlaying = false;
        if (mounted) setState(() {});
        onRes?.call();
      });
    });
  }

  Future<void> _stopStemMedia() async {
    await audioPlayerEx.stop();
    isStemPlaying = false;
    await stemVideoController?.stopAndReset();
    await _stopAllOptionVideos();
    if (mounted) setState(() {});
  }

  /// 进入题目后统一预加载 stem + option 视频，避免首次播放重复打开资源
  Future<void> _preloadAllVideos() async {
    if (quizModelConfig.stemIsVideo) {
      await stemVideoController?.preload();
    }
    if (quizModelConfig.optionIsVideo) {
      for (final item in optionList) {
        await item.videoController?.preload();
      }
    }
  }

  /// 停掉所有 option 视频（可选保留一个），保持互斥播放
  Future<void> _stopAllOptionVideos({_SpellingErrorWordOptionData? except}) async {
    for (final item in optionList) {
      if (item != except) {
        await item.videoController?.stopAndReset();
      }
      item.isPlaying = false;
    }
    if (mounted) setState(() {});
  }

  /// 播放 option 视频前的准备：停止 stem/video，刷新 UI
  Future<void> _prepareOptionVideoPlay(_SpellingErrorWordOptionData data) async {
    await audioPlayerEx.stop();
    isStemPlaying = false;
    await stemVideoController?.stopAndReset();
    await _stopAllOptionVideos(except: data);
    if (mounted) setState(() {});
  }

  /// option 视频的入口：preload + playOnce，用完自动复位
  Future<void> _playOptionVideo(_SpellingErrorWordOptionData data) async {
    if (_videoLocked) return;
    await _prepareOptionVideoPlay(data);
    data.isPlaying = true;
    if (mounted) setState(() {});
    try {
      await data.videoController?.preload();
      await data.videoController?.playOnce();
    } finally {
      data.isPlaying = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> tapOptionItem(_SpellingErrorWordOptionData data, {bool isTap = false}) async {
    if (animationFlag) return;
    animationFlag = true;
    await _stopStemMedia();

    logStep.endTime = DateTime.now();
    logStep.trigger = isTap ? QuizLogTrigger.click : QuizLogTrigger.drag;
    logStep.details = QuizLogStepDetails(
      target: subjectDataList[currentItemIndex].text,
      match: data.text,
    );
    logModel.steps.add(logStep.copyWith());
    if (mounted) widget.listener?.onStep?.call(logModel);
    logStep.endTime = DateTime.now();

    if (data.text != subjectDataList[currentItemIndex].text) {
      errorCount++;
      if (mounted) widget.listener?.onErrorCount?.call(errorCount);

      data.isErr = true;
      isStemPlaying = false;
      if (mounted) setState(() {});
      await AssetAudioUtils.playErr(isPlay: !isDemo);
      if (mounted) setState(() {});
      await Future.delayed(const Duration(milliseconds: 500));
      data.isErr = false;
      animationFlag = false;
      if (mounted) setState(() {});

      // playAssetFun(AssetAudioUtils.getErr(), onRes: () async{
      //   if (mounted) setState(() {});
      //   await Future.delayed(const Duration(milliseconds: 500));
      //   data.isErr = false;
      //   animationFlag = false;
      //   if (mounted) setState(() {});
      // });

      return;
    }

    RenderBox? wordRen = subjectDataList[currentItemIndex].key.currentContext?.findRenderObject() as RenderBox?;
    if (wordRen == null) {
      animationFlag = false;
      return;
    }
    RenderBox? itemRen = data.key?.currentContext?.findRenderObject() as RenderBox?;
    if (itemRen == null) {
      animationFlag = false;
      return;
    }

    // 获取全局偏移量
    Offset wordOffset = itemRen.globalToLocal(wordRen.localToGlobal(Offset.zero));
    wordOffset += data.offset;
    Size wordSize = Size(subjectDataList[currentItemIndex].width, subjectDataList[currentItemIndex].height);
    Size itemSize = Size(data.width!, data.height!);
    Offset differenceOffset = (itemSize - wordSize) as Offset;
    differenceOffset += Offset(30.wMin, 4.wMin);
    if (!mounted) return;
    // 动画过程中的更新
    animationToCompleteItem(
      onUpdate: (t) {
        subjectDataList[currentItemIndex].width = Size.lerp(wordSize, itemSize, t)?.width ?? 0;
        subjectDataList[currentItemIndex].height = Size.lerp(wordSize, itemSize, t)?.height ?? 0;

        Offset diff = Offset.lerp(Offset.zero, differenceOffset, t) ?? Offset.zero;
        data.offset = (Offset.lerp(data.offset, wordOffset, t) ?? Offset.zero) - diff / 2;
        if (mounted) setState(() {});
      },
      onCompleted: () {
        if (!mounted) return;
        animationComplete(data);
      },
    );
  }

  /// 动画执行完成
  Future<void> animationComplete(_SpellingErrorWordOptionData? data) async {
    _videoLocked = true;
    await Future.delayed(const Duration(milliseconds: 300));

    subjectDataList[currentItemIndex].isFill = true;
    subjectDataList[currentItemIndex].complete = true;
    data?.isOpacity = true;
    data?.complete = true;
    if (mounted) setState(() {});

    await Future.delayed(const Duration(milliseconds: 300));
    data?.isHide = true;

    if (mounted) setState(() {});

    await Future.delayed(const Duration(milliseconds: 300));

    for (int i = 0; i < subjectDataList.length; i++) {
      if (!subjectDataList[i].complete) {
        currentItemIndex = i;
        allFill = false;
        animationFlag = false;
        if (mounted) setState(() {});
        if (quizModelConfig.isTyping) {
          subjectDataList[i].focusNode?.requestFocus();
        }
        return;
      }
    }

    allFill = true;
    for (int i = 0; i < optionList.length; i++) {
      optionList[i].isOpacity = true;
    }
    if (mounted) setState(() {});

    RenderBox? textRen = subjectDataList[currentItemIndex].textKey?.currentContext?.findRenderObject() as RenderBox?;
    if (textRen == null) {
      subjectDataList[currentItemIndex].width = 50;
      animationFlag = false;
      if (mounted) setState(() {});
      return;
    }
    subjectDataList[currentItemIndex].width = textRen.size.width;
    if (mounted) setState(() {});

    await Future.delayed(const Duration(milliseconds: 500));
    allFillSclae = true;
    if (mounted) setState(() {});

    await Future.delayed(const Duration(milliseconds: 300));
    allFillSclae = false;
    if (mounted) setState(() {});

    playStemAudio(
      isPlayFlag: true,
      onRes: () async {
        _videoLocked = true;
        await stemVideoController?.stopAndReset();
        for (final item in optionList) {
          await item.videoController?.stopAndReset();
        }

        if (mounted) FocusScope.of(context).unfocus();
        await Future.delayed(const Duration(milliseconds: 300));
        AssetAudioUtils.playBingo(isPlay: !isDemo);

        // playAssetFun(AssetAudioUtils.getBingo());
        showSuccessAnimation = true;
        if (mounted) setState(() {});
        await Future.delayed(const Duration(milliseconds: 300));
        logModel.endTime = DateTime.now();
        widget.listener?.onFinish?.call(logModel);
      },
    );
  }

  void animationToCompleteItem({double begin = 0, double end = 1, void Function(double)? onUpdate, void Function()? onCompleted, int milliseconds = 800}) {
    if (!mounted) return;
    final AnimationController matchController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: milliseconds),
    );

    final Animation<double> animation = Tween<double>(
      begin: begin,
      end: end,
    ).animate(CurvedAnimation(
      parent: matchController,
      curve: Curves.easeInOut, // 更平滑的曲线
    ));

    matchController.addListener(() {
      onUpdate?.call(animation.value);
    });

    matchController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        matchController.dispose();
        onCompleted?.call();
      }
    });
    // 开启动画
    matchController.forward();
  }

  void _onPanStartOption(_SpellingErrorWordOptionData data) {
    data.isMove = true;
    if (mounted) setState(() {});
    unawaited(_stopStemMedia());
    if (quizModelConfig.optionIsVideo && !_videoLocked) {
      unawaited(_playOptionVideo(data));
    } else if (quizModelConfig.optionAudio ?? true) {
      audioPlayerEx.playFileOrNetSync(
        playbackRate: QuizPlayConfig.of(context).playSpeed,
        url: data.audio ?? "",
        filePath: data.audioFile ?? "",
      ).catchError((_){});
    }
  }

  void _onPanUpdateOption(DragUpdateDetails details, _SpellingErrorWordOptionData data) {
    data.offset += details.delta;
    if (mounted) setState(() {});
  }

  void _onPanEndOption(_SpellingErrorWordOptionData data) {
    RenderBox? mainRen = mainGlobalkey.currentContext?.findRenderObject() as RenderBox?;
    if (mainRen == null) return;
    RenderBox? wordRen = subjectDataList[currentItemIndex].key.currentContext?.findRenderObject() as RenderBox?;
    if (wordRen == null) return;
    RenderBox? itemRen = data.key?.currentContext?.findRenderObject() as RenderBox?;
    if (itemRen == null) return;
    bool contact = areRectsIntersecting(wordRen, itemRen);

    if (contact && data.text == subjectDataList[currentItemIndex].text) {
      tapOptionItem(data);
    } else {
      data.isMove = false;
      if (mounted) setState(() {});
      animationToCompleteItem(
        milliseconds: 300,
        onUpdate: (t) {
          data.offset = (Offset.lerp(data.offset, data.initOffset, t) ?? Offset.zero);
          if (mounted) setState(() {});
        },
        onCompleted: () {
          if (contact) tapOptionItem(data);
          if (mounted) setState(() {});
        },
      );
    }
  }

  bool areRectsIntersecting(RenderBox? box1, RenderBox? box2) {
    if (box1 == null || box2 == null) return false;

    // 获取第一个 RenderBox 的边界矩形
    final Rect rect1 = box1.localToGlobal(Offset.zero) & box1.size;

    // 获取第二个 RenderBox 的边界矩形
    final Rect rect2 = box2.localToGlobal(Offset.zero) & box2.size;

    // 判断两个矩形是否相交
    return rect1.overlaps(rect2);
  }

  Future<void> checkInput(int index) async {
    await _stopStemMedia();
    String blankText = subjectDataList[index].text;
    String inputText = subjectDataList[index].inputController?.text.trim() ?? "";

    logStep.endTime = DateTime.now();
    logStep.trigger = QuizLogTrigger.keyboard;
    logStep.details = QuizLogStepDetails(
      target: blankText,
      match: inputText,
    );
    logModel.steps.add(logStep.copyWith());
    if (mounted) widget.listener?.onStep?.call(logModel);
    logStep.endTime = DateTime.now();

    if (blankText == inputText) {
      animationComplete(null);
    } else {
      errorCount++;
      if (mounted) {
        bool? isContinue = await widget.listener?.onErrorCount?.call(errorCount);
        if (isContinue == false) return;
      }

      subjectDataList[index].inputErr = true;
      if (mounted) setState(() {});
      await AssetAudioUtils.playErr(isPlay: !isDemo);
      subjectDataList[index].inputController?.clear();
      subjectDataList[index].inputErr = false;
      if (mounted) setState(() {});
      Future.delayed(const Duration(milliseconds: 500), () {
        subjectDataList[index].focusNode?.requestFocus();
      });

      // playAssetFun(AssetAudioUtils.getErr(), onRes: () {
      //   subjectDataList[index].inputController?.clear();
      //   subjectDataList[index].inputErr = false;
      //   if(mounted) setState(() {});
      //   Future.delayed(const Duration(milliseconds: 500), (){

      //     subjectDataList[index].focusNode?.requestFocus();
      //   });
      // });
    }
  }

  @override
  Widget build(BuildContext context) {
    isPad = MediaQuery.of(context).size.shortestSide >= 600;

    Widget optionsWidget() {
      return Wrap(
        alignment: WrapAlignment.center,
        runSpacing: 10,
        children: List.generate(optionList.length, (index) {
          Widget conetntBody = Container();
          if (quizModelConfig.optionIsAudio) {
            conetntBody = SizedBox(
              width: 70.wMin,
              height: 130.wMin,
              child: Icon(Icons.audiotrack_outlined, color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary, size: 70.wMin),
            );
          } else if (quizModelConfig.optionIsVideo) {
            conetntBody = SizedBox(
              width: 140.wMin,
              height: 140.wMin,
              child: TipsVideoWidget(
                posterPath: (optionList[index].image?.trim().isNotEmpty ?? false) ? optionList[index].image!.trim() : "",
                videoPath: optionList[index].video?.videoFileUrl ?? optionList[index].video?.videoUrl ?? "",
                autoPlayMuted: optionList[index].video?.isMute ?? false,
                width: 140.wMin,
                height: 140.wMin,
                showLight: false,
                borderLight: optionList[index].isTap || optionList[index].isMove,
                controller: optionList[index].videoController,
                startSeconds: optionList[index].video?.startSeconds,
                endSeconds: optionList[index].video?.endSeconds,
                lines: optionList[index].video?.lines,
                ass: optionList[index].video?.ass,
                translateAss: optionList[index].video?.chineseTranslateAss,
                enableInternalTapToPlay: false,
                showExpandButton: !_videoLocked,
                onWillPlay: () async {
                  await _prepareOptionVideoPlay(optionList[index]);
                },
                onPlayingChanged: (playing) {
                  optionList[index].isPlaying = playing;
                  if (mounted) setState(() {});
                },
              ),
            );
          } else {
            conetntBody = Text(
              optionList[index].text,
              style: TextStyle(
                fontSize: 96.wMin,
                color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                fontWeight: FontWeight.w700,
              ),
            );
          }

          return AnimatedScale(
            duration: const Duration(milliseconds: 200),
            scale: optionList[index].initShow ? 1 : 0.5,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 200),
              opacity: optionList[index].isOpacity ? 0 : (optionList[index].initShow ? 1 : 0),
              child: IgnorePointer(
                ignoring: animationFlag,
                child: GestureDetector(
                  onTapDown: (details) {
                    if (!isRead) return;
                    if (allFill) return;
                    if (optionList[index].isErr) return;
                    if (optionList[index].isTap) return;
                    if (optionList[index].isMove) return;
                    if (quizModelConfig.optionIsVideo && !_videoLocked) {
                      unawaited(_playOptionVideo(optionList[index]));
                    }
                    setState(() {
                      optionList[index].isTap = true;
                    });
                  },
                  onTapUp: (details) {
                    if (!isRead) return;
                    if (allFill) return;
                    if (optionList[index].isErr) return;
                    if (optionList[index].isMove) return;
                    setState(() {
                      optionList[index].isTap = false;
                    });
                    tapOptionItem(optionList[index], isTap: true);
                  },
                  onTapCancel: () {
                    if (!isRead) return;
                    if (allFill) return;
                    if (optionList[index].isErr) return;
                    if (optionList[index].isMove) return;
                    setState(() {
                      optionList[index].isTap = false;
                    });
                  },
                  onPanStart: (details) {
                    if (!isRead) return;
                    if (allFill) return;
                    if (optionList[index].isErr) return;
                    if (optionList[index].isTap) return;
                    if (optionList[index].isMove) return;
                    _onPanStartOption(optionList[index]);
                  },
                  onPanUpdate: (details) {
                    if (!isRead) return;
                    if (allFill) return;
                    if (optionList[index].isErr) return;
                    _onPanUpdateOption(details, optionList[index]);
                  },
                  onPanEnd: (details) {
                    if (!isRead) return;
                    if (allFill) return;
                    if (optionList[index].isErr) return;
                    _onPanEndOption(optionList[index]);
                  },
                  child: TestBoxWidget(
                    id: '${widget.data?.type ?? 'unknown'}_letter_item_drag_${index}',
                    label: optionList[index].text,
                    child: ErrShakeWidget(
                      shakeOffset: 3,
                      scaleOneTime: false,
                      shakeCount: 2,
                      showAnimation: true,
                      shakeDuration: const Duration(milliseconds: 200),
                      shake: optionList[index].isErr,
                      scale: false,
                      child: Transform.translate(
                      offset: optionList[index].offset,
                      child: AnimatedContainer(
                        key: optionList[index].key,
                        duration: Duration(milliseconds: optionList[index].isTap ? 0 : 200),
                        margin: EdgeInsets.symmetric(
                          horizontal: optionList[index].isHide ? 0 : 15.wMin,
                          vertical: 3.wMin,
                        ),
                        child: CustomPaint(
                          painter: GradientBorderPainter(
                              strokeWidth: 2.wMin,
                              radius: BorderRadius.circular(16.wMin),
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: optionList[index].isTap || optionList[index].isMove
                                    ? [
                                        const Color(0xff5CFFD3).withValues(alpha: 0.9),
                                        const Color(0xffB1FFEA).withValues(alpha: 0.594),
                                      ]
                                    : !optionList[index].isErr
                                        ? [
                                            Colors.white.withValues(alpha: 0.4),
                                            Colors.white.withValues(alpha: 0.0001),
                                            Colors.white.withValues(alpha: 0.0001),
                                            Colors.white.withValues(alpha: 0.1),
                                          ]
                                        : [
                                            const Color(0xffFF5F61).withValues(alpha: 0.152),
                                            const Color(0xffFF525D).withValues(alpha: 0.38),
                                          ],
                              )),
                          child: AnimatedContainer(
                            width: optionList[index].isHide ? 0 : (optionList[index].width),
                            height: optionList[index].height != null ? (optionList[index].height!) : null,
                            duration: Duration(milliseconds: optionList[index].isTap ? 0 : 200),
                            padding: EdgeInsets.symmetric(horizontal: optionList[index].isHide ? 0 : 30.wMin),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16.wMin),
                              gradient: RadialGradient(
                                colors: optionList[index].isTap || optionList[index].isMove
                                    ? [
                                        const Color(0xffE3FFF4).withValues(alpha: 0.279),
                                        const Color(0xffDFFFEF).withValues(alpha: 0.207),
                                      ]
                                    : !optionList[index].isErr
                                        ? [
                                            const Color(0xff808080).withValues(alpha: 0.3),
                                            const Color(0xff808080).withValues(alpha: 0.3),
                                          ]
                                        : [
                                            const Color(0xffFF9394),
                                            const Color(0xffB95253),
                                          ],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: optionList[index].isErr ? 1 : 0),
                                  offset: const Offset(0, 3.5),
                                  blurRadius: 13,
                                ),
                              ],
                            ),
                            child: conetntBody,
                          ),
                        ),
                      ),
                    ),
                  ),
                      ),
                    ),
              ),
            ),
          );
        }),
      );
    }

    Widget wordBlankWidget(int index) {
      Color borderColor = Colors.grey.withValues(alpha: 0.3);
      Color textColor = QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary;
      if (currentItemIndex == index) {
        borderColor = const Color(0xff2FB2FF);
      }
      if (subjectDataList[index].isFill) {
        borderColor = Colors.transparent;
      }
      if (subjectDataList[index].inputErr) {
        borderColor = Colors.red;
        textColor = Colors.red;
      }

      Widget contentWidget = Container();
      if (quizModelConfig.isTyping && !allFill && !subjectDataList[index].complete) {
        contentWidget = FutureBuilder<DecorationImage>(
            future: CustomImagePainter.getRoundedLineDecorationImage(
              currentItemIndex != index ? textColor.withValues(alpha: 0.3) : textColor,
              60.wMin,
              6.wMin,
              10.wMin,
            ),
            builder: (context, snapshot) {
              return IgnorePointer(
                ignoring: currentItemIndex != index,
                child: TestBoxWidget(
                  id: '${widget.data?.type ?? 'unknown'}_answer_pinput_${index}',
                  label: subjectDataList[index].text,
                  child: Pinput(
                    length: subjectDataList[index].text.length,
                    pinAnimationType: PinAnimationType.scale,
                    enabled: !QuizPlayConfig.of(context).isDemo,
                    showCursor: true,
                    focusNode: subjectDataList[index].focusNode,
                    controller: subjectDataList[index].inputController,
                    keyboardAppearance: Brightness.dark,

                    keyboardType: TextInputType.text,
                    enableIMEPersonalizedLearning: false, // 是否启用IME更新个性化数据，如打字历史和用户词典数据。
                    // enableSuggestions: false, // 禁用预测文本/建议
                    textCapitalization: TextCapitalization.none, // 不自动大写
                    // smartDashesType: SmartDashesType.disabled,
                    // smartQuotesType: SmartQuotesType.disabled,
                    // autocorrect: false, // 禁用自动更正

                    inputFormatters: [
                      InputFilterUtils.getEnglishNumberAndSymbol(),
                    ],
                    separatorBuilder: (index) => Container(),
                    cursor: Container(
                      alignment: Alignment.bottomCenter,
                      padding: EdgeInsets.only(bottom: 20.wMin),
                      child: Container(
                        width: 8.wMin,
                        height: subjectDataList[index].height / 2,
                        decoration: BoxDecoration(
                          color: textColor,
                          borderRadius: BorderRadius.circular(10.wMin),
                        ),
                      ),
                    ),
                    defaultPinTheme: PinTheme(
                      width: 90.wMin,
                      height: subjectDataList[index].height,
                      margin: EdgeInsets.symmetric(horizontal: 4.wMin),
                      textStyle: TextStyle(
                        fontSize: 96.wMin,
                        fontWeight: FontWeight.w700,
                        color: textColor,
                      ),
                      decoration: BoxDecoration(
                        image: snapshot.hasData ? snapshot.data : null,
                      ),
                    ),
                    submittedPinTheme: PinTheme(
                      width: 90.wMin,
                      height: subjectDataList[index].height,
                      textStyle: TextStyle(
                        fontSize: 96.wMin,
                        fontWeight: FontWeight.w700,
                        color: textColor,
                      ),
                    ),
                    onCompleted: (value) {
                      if (value == "") return;
                      checkInput(index);
                    },
                    onTapOutside: (event) {
                      if (Platform.isMacOS || Platform.isWindows) {
                        if (subjectDataList[index].focusNode?.hasFocus == true) {
                          subjectDataList[index].focusNode?.requestFocus();
                        }
                      }
                    },
                  ),
                ),
              );
            });
      }

      return AnimatedSize(
        duration: const Duration(milliseconds: 300),
        child: Container(
          // duration: const Duration(milliseconds: 300),
          padding: EdgeInsets.symmetric(horizontal: (allFill || quizModelConfig.isTyping || subjectDataList[index].complete) ? 0 : 30.wMin),
          child: IntrinsicWidth(
            child: TestBoxWidget(
              id: '${widget.data?.type ?? 'unknown'}_blank_slot_${index}',
              label: subjectDataList[index].text,
              child: Container(
                // duration: Duration(milliseconds: allFill ? 300 : 0),
                key: subjectDataList[index].key,
                height: subjectDataList[index].height,
                alignment: Alignment.center,
                constraints: quizModelConfig.isTyping || subjectDataList[index].complete
                    ? null
                    : BoxConstraints(
                        minWidth: subjectDataList[index].width,
                      ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16.wMin),
                ),
                child: ErrShakeWidget(
                  shakeOffset: 5,
                  scaleOneTime: false,
                  shakeCount: 2,
                  showAnimation: true,
                  shakeDuration: const Duration(milliseconds: 200),
                  shake: subjectDataList[index].inputErr,
                  scale: false,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      AnimatedOpacity(
                        duration: const Duration(milliseconds: 300),
                        opacity: subjectDataList[index].isFill ? 0 : 1,
                        child: quizModelConfig.isTyping
                            ? contentWidget
                            : DottedBorder(
                                borderType: BorderType.RRect,
                                radius: Radius.circular(16.wMin),
                                dashPattern: [5.wMin, 5.wMin],
                                padding: EdgeInsets.zero,
                                strokeCap: StrokeCap.round,
                                strokeWidth: 2.wMin,
                                color: borderColor,
                                child: Container(),
                              ),
                      ),
                      Visibility(
                        visible: subjectDataList[index].isFill,
                        child: Container(
                          alignment: Alignment.center,
                          child: Text(
                            subjectDataList[index].text,
                            key: subjectDataList[index].textKey,
                            style: TextStyle(
                              fontSize: 96.wMin,
                              color: (quizModelConfig.highlight ?? false) ? Colors.blue : textColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    Widget wordWidget() {
      return AnimatedOpacity(
        key: mainGlobalkey,
        duration: const Duration(milliseconds: 300),
        opacity: isRead ? 1 : 0,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 20.wMin, vertical: 20.wMin),
          child: Column(
            children: [
              Expanded(
                child: AnimatedScale(
                  duration: const Duration(milliseconds: 200),
                  scale: allFillSclae ? 1.1 : 1,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedContainer(
                        duration: Duration(milliseconds: allFill ? 300 : 0),
                        child: Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: List.generate(subjectDataList.length, (index) {
                            if (!subjectDataList[index].isBlank) {
                              return Text(
                                subjectDataList[index].text,
                                style: TextStyle(
                                  fontSize: 96.wMin,
                                  color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.5,
                                ),
                              );
                            }
                            return wordBlankWidget(index);
                          }),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Offstage(
                offstage: quizModelConfig.isTyping,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 300),
                  opacity: allFill ? 0 : 1,
                  child: Container(
                    child: optionsWidget(),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    Widget imageWidget() {
      String titleText = "";
      for (int i = 0; i < subjectDataList.length; i++) {
        titleText += subjectDataList[i].text;
      }
      if (quizModelConfig.stemIsAudio) {
        return TestBoxWidget(
          id: '${widget.data?.type ?? 'unknown'}_play_audio_button',
          label: titleText,
          child: TrumpetWidget(
            width: 600.wMin,
            height: 600.wMin,
            playing: isStemPlaying,
            onTap: () {
              if (animationFlag) return;
              playStemAudio(isPlayFlag: quizModelConfig.stemAudio ?? true);
            },
          ),
        );
      } else if (quizModelConfig.stemIsText) {
        return SizedBox(
          width: 600.wMin,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Visibility(
                visible: quizModelConfig.stemAudio ?? true,
                child: PlayIconButton(
                  playing: isStemPlaying,
                  testId: '${widget.data?.type ?? 'unknown'}_play_audio_button',
                  testLabel: titleText,
                  onTap: () {
                    if (animationFlag) return;
                    playStemAudio(isPlayFlag: quizModelConfig.stemAudio ?? true);
                  },
                ),
              ),
              AutoSizeText(
                titleText,
                minFontSize: 6,
                maxLines: 6,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 100.wMin * QuizPlayConfig.of(context).quizPlayStyle.fontSizeMultiple,
                  color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        );
      }

      if (quizModelConfig.stemIsVideo || quizModelConfig.stemIsVideoText) {
        if (quizModelConfig.isImageText) {
          return Column(
            children: [
              TipsVideoWidget(
                posterPath: stemImg.trim().isNotEmpty ? stemImg : "",
                videoPath: stemVideo?.videoFileUrl ?? stemVideo?.videoUrl ?? "",
                autoPlayMuted: stemVideo?.isMute ?? false,
                glossList: gloss,
                width: 600.wMin,
                height: 600.wMin,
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
                  await _stopAllOptionVideos();
                },
                onPlayingChanged: (playing) {
                  isStemPlaying = playing;
                  if (mounted) setState(() {});
                },
              ),
              Visibility(
                visible: true,
                child: Container(
                  width: 600.wMin,
                  margin: EdgeInsets.only(top: 30.wMin),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Flexible(
                        child: AutoSizeText(
                          titleText,
                          minFontSize: 6,
                          maxLines: 3,
                          style: TextStyle(
                            fontSize: 74.wMin * QuizPlayConfig.of(context).quizPlayStyle.fontSizeMultiple,
                            color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Visibility(
                        visible: quizModelConfig.stemIsVideo && (quizModelConfig.stemAudio ?? true),
                        child: Padding(
                          padding: EdgeInsets.only(left: 20.wMin,top: 20.wMin),
                          child: PlayIconButton(
                            playing: isStemPlaying,
                            testId: '${widget.data?.type ?? 'unknown'}_play_audio_button',
                            testLabel: titleText,
                            onTap: () {
                              if (animationFlag) return;
                              playStemAudio(isPlayFlag: quizModelConfig.stemAudio ?? true);
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        } else {
          return TipsVideoWidget(
            posterPath: stemImg.trim().isNotEmpty ? stemImg : "",
            videoPath: stemVideo?.videoFileUrl ?? stemVideo?.videoUrl ?? "",
            autoPlayMuted: stemVideo?.isMute ?? false,
            glossList: gloss,
            width: 600.wMin,
            height: 600.wMin,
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
              await _stopAllOptionVideos();
            },
            onPlayingChanged: (playing) {
              isStemPlaying = playing;
              if (mounted) setState(() {});
            },
          );
        }
      }

      return Column(
        children: [
          TipsImageWidget(
            path: stemImg,
            filePath: stemFileImg,
            glossList: gloss,
            width: 600.wMin,
            height: 600.wMin,
            showTrumpet: quizModelConfig.stemAudio ?? true,
            playing: isStemPlaying,
            testId: '${widget.data?.type ?? 'unknown'}_image_item',
            testLabel: titleText,
            playTestId: '${widget.data?.type ?? 'unknown'}_play_audio_button',
            playTestLabel: titleText,
            onTap: () {
              if (animationFlag) return;
              playStemAudio(
                isPlayFlag: quizModelConfig.stemAudio ?? true,
                onRes: () {},
              );
            },
          ),
          Visibility(
            visible: quizModelConfig.isImageText,
            child: Container(
              width: 600.wMin,
              margin: EdgeInsets.only(top: 30.wMin),
              child: AutoSizeText(
                titleText,
                minFontSize: 6,
                maxLines: 3,
                style: TextStyle(
                  fontSize: 74.wMin * QuizPlayConfig.of(context).quizPlayStyle.fontSizeMultiple,
                  color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      );
    }

    Widget bodyWidget() {
      if (isLandscape) {
        return Container(
          width: double.infinity,
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              imageWidget(),
              SizedBox(width: 80.wMin),
              SizedBox(
                width: 1000.wMin,
                height: 750.wMin,
                child: wordWidget(),
              ),
            ],
          ),
        );
      }
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.max,
        children: [
          SizedBox(height: 50 + MediaQuery.of(context).padding.top),
          imageWidget(),
          SizedBox(height: 20.wMin),
          Container(
            constraints: BoxConstraints(
              maxHeight: 800.wMin,
            ),
            child: wordWidget(),
          ),
          SizedBox(height: 50 + MediaQuery.of(context).padding.bottom),
        ],
      );
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        height: double.infinity,
        width: double.infinity,
        padding: MediaQuery.of(context).padding + EdgeInsets.symmetric(horizontal: 100.wMin),
        alignment: Alignment.center,
        child: SingleChildScrollView(
          clipBehavior: Clip.none,
          child: Stack(
            alignment: Alignment.center,
            children: [
              AnimatedOpacity(
                duration: const Duration(milliseconds: 200),
                opacity: showSuccessAnimation ? 0 : 1,
                child: bodyWidget(),
              ),
              SuccessfulPairingWidget(
                width: 400.wMin,
                height: 400.wMin,
                scale: showSuccessAnimation,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SpellingErrorWordOptionData {
  String text;
  String? audio;
  String? audioFile;
  String? image;
  QuizModelVideo? video;
  TipsVideoWidgetController? videoController;
  bool isPlaying = false;
  bool isTap = false;
  bool isMove = false;
  bool complete = false;
  GlobalKey? key;
  int showMill = 0;
  bool initShow = false;
  bool isErr = false;
  bool isOpacity = false;
  bool isHide = false;
  double? width;
  double? height;
  Offset offset = Offset.zero;
  Offset initOffset = Offset.zero;
  _SpellingErrorWordOptionData({
    required this.text,
    this.showMill = 0,
    this.audio,
    this.audioFile,
    this.image,
    this.video,
    this.videoController,
    this.key,
  });
}

class _SpellingErrorWordSubjectData {
  String text;

  GlobalKey key;
  double width;
  double height;
  GlobalKey? textKey;
  bool isBlank;
  bool isFill = false;
  bool inputErr = false;
  bool complete;
  TextEditingController? inputController;
  FocusNode? focusNode;
  _SpellingErrorWordSubjectData({
    required this.text,
    required this.key,
    this.width = 60,
    this.height = 60,
    this.textKey,
    this.isBlank = false,
    this.complete = false,
    this.inputController,
    this.focusNode,
  });
}
