import 'dart:async';
import 'dart:math';

import 'package:audio_player_ex/audio_player_ex.dart';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:quiz_play/component/errShakeWidget.dart';
import 'package:quiz_play/component/tap_scale_widget.dart';
import 'package:quiz_play/first_time_learning/first_time_learning.dart';
import 'package:ui_essentials/ui_essentials.dart';
import 'package:rxdart/subjects.dart';

import '../component/glass_effect_widget.dart';
import '../component/successful_pairing_widget.dart';
import '../models/quiz_operation_steps_model.dart';
import '../quiz_play.dart';
import '../utils/config.dart';
import '../utils/utils.dart';

Map<String, dynamic> test = {
  "uid": 525953,
  "type": "IMMERSIVE_CHAIN",
  "purpose": "LEARN",
  "contentList": [
    {
      "uid": 294130,
      "type": "EN_WORD",
      "semanticId": 716940
    },
    {
      "uid": 287282,
      "type": "EN_WORD",
      "semanticId": 717378
    },
    {
      "uid": 266411,
      "type": "EN_WORD",
      "semanticId": 696753
    }
  ],
  "stems": [
    {
      "text": "taller",
      "audioUrl": "http://track.timelywise.cn/knowledge/speech/0E4E71BAB34DB09726B97B42A91DE14D.mp3?auth_key=1756208981-5duj861yyns9-0-3f09b759c2984a01bcea47b1cdab708e",
      "imageUrl": "http://img.timelywise.cn/knowledge/semantic/2E9F4848EEAFC344FF74B8F5AC536283.webp?auth_key=1756208981-h1vjbxsyye89-0-ce14c9a4e669f9e65f00eb8a3ccba43d",
      "imageKey": "knowledge/semantic/2E9F4848EEAFC344FF74B8F5AC536283.webp"
    },
    {
      "text": "lower",
      "imageUrl": "http://img.timelywise.cn/knowledge/semantic/93CCF31C20C5F70D6B0EA1231107EC30.webp?auth_key=1756208981-ymn61u4zglxc-0-2d6b383fcb1f921dc3edc65e94e7673b",
      "imageKey": "knowledge/semantic/93CCF31C20C5F70D6B0EA1231107EC30.webp"
    },
    {
      "text": "shorter",
      "audioUrl": "http://track.timelywise.cn/knowledge/speech/4C09FADF5F0CE0979BEE6840D71DE0C8.mp3?auth_key=1756208981-8uk7pk0b4zf4-0-21314bbacfeb6fb99cee222cc3dbd402",
      "imageUrl": "http://img.timelywise.cn/knowledge/semantic/CB1224205B6CBB3D2C7C8B7BE027F5DA.webp?auth_key=1756208981-xq79rvff73nm-0-deb33fac5410066447d447caf1b7d85c",
      "imageKey": "knowledge/semantic/CB1224205B6CBB3D2C7C8B7BE027F5DA.webp"
    }
  ],
  "config": {
    "uid": 1560,
    "stemDisplay": "IMAGE",
    "optionDisplay": "TEXT",
    "preTeaching": true,
    "stemAudio": true,
    "optionAudio": true,
    "questionAudio": null,
    "inputMode": null,
    "highlight": null,
    "followSentence": null,
    "breakdownLevel": null,
    "optionCount": null,
    "errorCount": null
  },
  "estimatedTime": 22.576
};

class TVMutualDrag extends StatefulWidget {
  final QuizModel? data;
  final QuizPlayListener? listener;

  /// 文字和图片可以相互脱拽选择
  /// ```
  ///   Image       Image
  ///          Text
  ///   Image       Image
  /// ```
  const TVMutualDrag({super.key, this.listener, this.data});

  @override
  State<StatefulWidget> createState() => _TVMutualDragState();
}

class _TVMutualDragState extends State<TVMutualDrag> with TickerProviderStateMixin {
  /// 操作日志
  QuizLogModel logModel = QuizLogModel();
  QuizLogStepModel logStep = QuizLogStepModel();
  /// 错误次数
  int errorCount = 0;

  final List<_TVMutualDragData> options = [];

  QuizModelConfig quizModelConfig = QuizModelConfig();

  /// * 答案的type
  /// * 0=图片 1=文本 2=音频
  int answerShowType = 1;

  /// * 答案音频的type
  /// * 0=有声音 1=没有声音
  int answerShowAudioType = 1;

  /// * 选项的type
  /// * 0=图片 1=文本 2=音频
  int optionsType = 0;

  /// * 选项音频的type
  /// * 0=有声音 1=没有声音
  int optionsAudioType = 0;

  /// 是否展示前置学习
  bool showPreLearning = false;

  _TVMutualDragData answerData = _TVMutualDragData(
    image: "b",
    type: 1,
    tips: "",
    thisIndex: -1,
    id: 999,
    isOption: false,
    draggableKey: GlobalKey()
  );

  /// 此widget的大小
  double _mainWidth = 0;
  double _mainHeight = 0;

  EdgeInsets _mainPadding = EdgeInsets.zero;

  /// 是否已经初始化位置
  bool isReady = false;

  bool initFlag = false;

  /// 是否答对
  bool isCorrect = false;

  /// 对号的显示
  bool correctCheck = false;

  /// 答对后的放大
  double correctScale = 1;

  /// 选项的位置是否已经准备好
  bool optionsReady = false;

  /// 有选项正在拖动
  bool optionDragging = false;

  bool isPad = false;

  /// 有选项执行中（正在判断） 不能拖动
  bool optionInProgress = false;
  bool stemPlaying = false;

  AudioPlayerEx audioPlayerEx = AudioPlayerEx(businessKey: QuizAudioErrorMonitor.instance.businessKey);


  StreamSubscription<QuizStateType>? stateController;

  @override
  void initState() {
    super.initState();
    // widget.data = QuizModel.fromJson(test);
    setParamData();
    setLocalData();
  }

  void setParamData() {
    if (widget.data == null) return;
    logModel.exerciseId = widget.data?.uid;
    List<QuizModelStems?>? stems = widget.data?.stems;
    if (stems == null) return;
    quizModelConfig = widget.data?.config ?? QuizModelConfig();

    answerShowAudioType = quizModelConfig.stemAudio ?? true ? 0 : 1;

    if (quizModelConfig.stemIsImage) {
      answerShowType = 0;
    } else if (quizModelConfig.stemIsText) {
      answerShowType = 1;
    } else if (quizModelConfig.stemIsAudio) {
      answerShowAudioType = 0;
      answerShowType = 2;
    }
    
    optionsAudioType = quizModelConfig.optionAudio ?? true ? 0 : 1;
    if (quizModelConfig.optionIsImage) {
      optionsType = 0;
    } else if (quizModelConfig.optionIsText) {
      optionsType = 1;
    } else if (quizModelConfig.optionIsAudio) {
      optionsType = 2;
      optionsAudioType = 0;
    }
    

    showPreLearning = quizModelConfig.preTeaching ?? true;
    if (stems.isEmpty) return;
    options.clear();
    for (int i = 0; i < stems.length; i++) {
      if (stems[i] == null) continue;
      options.add(_TVMutualDragData(
        id: i,
        draggableKey: GlobalKey(),
        image: stems[i]!.imageUrl ?? "",
        imageFile: stems[i]!.imageFileUrl ?? "",
        audio: stems[i]!.audioUrl,
        audioFile: stems[i]!.audioFileUrl,
        text: stems[i]!.text ?? "",
        type: optionsType,
        thisIndex: i,
      ));
    }
    if (options.length > 4) {
      List<_TVMutualDragData> res = options.sublist(0, 4).toList();
      options.clear();
      options.addAll(res);
    }
    // options.removeAt(0);

    logModel.startTime = DateTime.now();
    if(mounted) widget.listener?.onStep?.call(logModel);

    if (!showPreLearning) {
      init();
    }
  }

  bool setLocalData() {
    options.shuffle();

    List<_TVMutualDragData> notList = [];
    for (int i = 0; i < options.length; i++) {
      if (options[i].isComplete) continue;
      notList.add(options[i].copy());
    }

    if (notList.isEmpty) {
      Future.delayed(const Duration(seconds: 1), () {
        logModel.endTime = DateTime.now();
        if(mounted) widget.listener?.onFinish?.call(logModel);
      });
      return true;
    }

    int getIndex = Random().nextInt(notList.length);
    answerData = notList[getIndex].copy();
    answerData.isOption = false;
    answerData.id = 999;
    answerData.draggableKey = GlobalKey();

    isCorrect = false;
    correctScale = 1;

    return false;
  }

  void init() {
    if (widget.data == null) return;
    optionsReady = false;
    isReady = false;
    for (int i = 0; i < options.length; i++) {
      options[i].scale = 0.0;
    }
    if (mounted) setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      
      stateListener();
      isPad = MediaQuery.of(context).size.shortestSide >= 600;

      final RenderBox box = context.findRenderObject() as RenderBox;
      final Size size = box.size;

      if (isPad) {
        if (options.length == 3 || options.length == 1) {
          _mainPadding = EdgeInsets.only(left: 100.wMin, right: 100.wMin, top: 10.wMin, bottom: 100.wMin);
        } else {
          _mainPadding = EdgeInsets.symmetric(horizontal: 100.wMin, vertical: 100.wMin);
        }
      } else {
        if (isLandscape) {
          _mainPadding = EdgeInsets.symmetric(horizontal: 100.wMin, vertical: 30.wMin);
        } else {
          _mainPadding = EdgeInsets.symmetric(horizontal: 30.wMin, vertical: 100.wMin);
        }
      }

      EdgeInsets padding = _mainPadding;
      _mainWidth = size.width - padding.left - padding.right;
      _mainHeight = size.height - padding.bottom - padding.top;

      setAnswerData();

      if (mounted) setState(() {});
      await Future.delayed(const Duration(milliseconds: 500));

      isReady = true;

      if (mounted) setState(() {});

      await Future.delayed(const Duration(milliseconds: 300));

      initData();

      initFlag = true;
      optionsReady = true;
      correctScale = 1;
      isCorrect = false;

      if (mounted) setState(() {});

      if (answerShowAudioType == 0) {
        playNetAudio(answerData.audioFile, answerData.audio);
      }
    });
  }

  void stateListener() {
    stateController = QuizPlayConfig.of(context).stateController?.stream.listen((state) {
      if (state == QuizStateType.pauseAllState) {
        for (int i = 0; i < options.length; i++) {
          options[i].playing = false;
        }
        stemPlaying = false;
        if (mounted) setState(() {});
        audioPlayerEx.stop();
      } 
    });
  }

  void setAnswerData() {
    answerData.moveScale = BehaviorSubject<bool>();
    answerData.type = answerShowType;

     answerData.width = 370.wMin;
     answerData.height = 370.wMin;
     answerData.id = 999;

     for (int i = 0; i < options.length; i++) {
      options[i].width = 370.wMin;
      options[i].height = 370.wMin;
      options[i].moveScale = BehaviorSubject<bool>();
    }

    setOptionOffset();
    setAnswerOffset();

    answerData.initOffset = answerData.offset;
    answerData.scale = 1;
  }

  bool get isLandscape => mounted ? MediaQuery.of(context).orientation == Orientation.landscape : mounted;


  @override
  void dispose() {
    // 清理所有拖拽状态
    // stop();
    audioPlayerEx.dispose();
    stateController?.cancel();
    super.dispose();
  }

  void setAnswerOffset() {
    if (isLandscape) {
      if (options.length == 3 || options.length == 1) {
        answerData.offset = Offset((_mainWidth - answerData.width) / 2, (_mainHeight - answerData.height));
      } else {
        answerData.offset = Offset((_mainWidth - answerData.width) / 2, (_mainHeight - answerData.height) / 2);
      }
    } else {
      answerData.offset = Offset((_mainWidth - answerData.width) / 2, (_mainHeight - answerData.height) / 2);
    }
  }

  void setOptionOffset() {
    for (int i = 0; i < options.length; i++) {
      options[i].playing = false;
    }
    if (isLandscape) {
      for (int i = 0; i < options.length; i++) {
        if (options.length == 3 || options.length == 1) {
          options[i].offset = Offset((_mainWidth - options[i].width) / 2, (_mainHeight - options[i].height));
        } else {
          options[i].offset = Offset((_mainWidth - options[i].width) / 2, (_mainHeight - options[i].height) / 2);
        }
      }
    } else {
      for (int i = 0; i < options.length; i++) {
        options[i].offset = Offset((_mainWidth - options[i].width) / 2, (_mainHeight - options[i].height) / 2);
      }
    }
  }

  void getRandomData() {
    double answerDataW = answerData.width;
    double answerDataH = answerData.height;
    optionInProgress = false;
    if(mounted) setState(() {});
    bool res = setLocalData();
    if (res) return;
    
    // 添加这些重置逻辑
    for (int i = 0; i < options.length; i++) {
      options[i].isMove = false;
      options[i].isMoveStart = false;
      options[i].isWillAccept = false;
    }
    answerData.isMove = false;
    answerData.isMoveStart = false;
    answerData.isWillAccept = false;
    
    correctCheck = false;

    setAnswerData();

    answerData.width = answerDataW;
    answerData.height = answerDataH;
    answerData.initOffset = answerData.offset;
    answerData.type = answerShowType;

    initData();

    if (mounted) setState(() {});

    if (answerShowAudioType == 0) {
      playNetAudio(answerData.audioFile, answerData.audio);
    }

    
  }

  Future<void> initData() async {
    // options.shuffle();
    if (options.length == 4) {
      double dxy1 = _mainHeight - options[2].height;
      double dxy2 = _mainHeight - options[3].height;
      double center1 = 0;
      double center2 = 0;
      if (isLandscape) {
        center1 = (_mainHeight - (options[0].height * 2) - 60.wMin) / 2;
        center2 = (_mainHeight - (options[1].height * 2) - 60.wMin) / 2;
      }

      options[0].offset = Offset(0, center1);
      options[1].offset = Offset(_mainWidth - options[1].width, center2);
      if (isLandscape) {
        dxy1 = options[0].offset.dy + options[0].height + 100.wMin;
        dxy2 = options[1].offset.dy + options[1].height + 100.wMin;
      }
      options[2].offset = Offset(0, dxy1);
      options[3].offset = Offset(_mainWidth - options[3].width, dxy2);
    } else if (options.length == 2) {
      if (isLandscape) {
        options[0].offset = Offset(0, (_mainHeight - options[0].height) / 2);
        options[1].offset = Offset(_mainWidth - options[1].width, (_mainHeight - options[1].height) / 2);
      } else {
        options[0].offset = Offset((_mainWidth - options[0].width) / 2, 0);
        options[1].offset = Offset((_mainWidth - options[1].width) / 2, _mainHeight - options[1].height);
      }
    } else if (options.length == 3) {
      options[0].offset = Offset((_mainWidth - options[0].width) / 2, 0);
      options[1].offset = Offset(0, _mainHeight - options[1].height);
      options[2].offset = Offset(_mainWidth - options[2].width, _mainHeight - options[2].height);
    } else if (options.length == 1) {
      options[0].offset = Offset((_mainWidth - options[0].width) / 2, 0);
    }
    for (int i = 0; i < options.length; i++) {
      options[i].initOffset = options[i].offset;
      options[i].scale = 1;
    }
    if (mounted) setState(() {});

    

    logStep = QuizLogStepModel(
      startTime: DateTime.now(),
      trigger: QuizLogTrigger.drag,
      details: QuizLogStepDetails(
        target: answerData.text,
      ),
    );

  }

  _onDragComplete(DragTargetDetails<_TVMutualDragData> data) async {


    // 检查是否是自己与自己匹配
    if (data.data == answerData) {
      // 如果是自己与自己匹配，直接返回，不执行后续逻辑
      return;
    }
    optionInProgress = true;
    data.data.isWillAccept = false;
    answerData.isWillAccept = false;
    logStep.endTime = DateTime.now();
    logStep.details?.match = data.data.text;
    logModel.steps.add(logStep.copyWith());
    if(mounted) widget.listener?.onStep?.call(logModel);
    
    if (data.data.thisIndex == answerData.thisIndex) { 

      if (mounted) setState(() {});
      correctAnimation(data.data);
    } else {
      errorCount ++;
      widget.listener?.onErrorCount?.call(errorCount);

      await Future.delayed(const Duration(milliseconds: 300));
      isCorrect = false;
      data.data.shake = true;
      if (mounted) setState(() {});
      AssetAudioUtils.playErr();
      await Future.delayed(const Duration(milliseconds: 500));
      data.data.shake = false;
      optionInProgress = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> correctAnimation(_TVMutualDragData data) async {
    final AnimationController matchController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100), // 动画时长
    );

    Offset awOffset = answerData.initOffset;
    Offset sizeOffset = Offset((answerData.width - data.width) / 2, (answerData.height - data.height) / 2);
    awOffset = awOffset + sizeOffset;
    final Animation<Offset> animation = Tween<Offset>(
      begin: data.offset,
      end: awOffset,
    ).animate(CurvedAnimation(
      parent: matchController,
      curve: Curves.easeOut,
    ));

    matchController.addListener(() {
      setState(() {
        // 更新位置
        data.offset = animation.value;
      });
    });

    matchController.addStatusListener((status) async {
      if (status == AnimationStatus.completed) {
        matchController.dispose();

        data.isComplete = true;

        if (mounted) setState(() {});

        if(quizModelConfig.isOptionAudioPermitted){
          while(data.playing){
            await Future.delayed(const Duration(milliseconds: 100));
          }
        }


        isCorrect = true;

        // await Future.delayed(const Duration(milliseconds: 1000));

        correctCheck = true;
        correctScale = 0;
        data.scale = 0;

        if (mounted) setState(() {});
        await Future.delayed(const Duration(milliseconds: 500));

        for (int i = 0; i < options.length; i++) {
          options[i].scale = 0;
        }
        

        setOptionOffset();
        if (mounted) setState(() {});
        AssetAudioUtils.playBingo();
        await Future.delayed(const Duration(milliseconds: 1000));
        getRandomData();
      }
      
    });
    // 开启动画
    matchController.forward();
  }

  _onDragEnd(_TVMutualDragData option, DraggableDetails details) {
    option.isMove = false;
    answerData.isWillAccept = false;
    if (!isCorrect) {
      option.offset = option.initOffset;
    }

    if (mounted) setState(() {});

    Future.delayed(const Duration(milliseconds: 500), () {
      optionDragging = false;
      if (mounted) setState(() {});
    });
  }

  _answerDragComplete(_TVMutualDragData data) async {
    data.isWillAccept = false;
    answerData.isWillAccept = false;
    data.scale = 1;

    logStep.endTime = DateTime.now();
    logStep.details?.match = data.text;
    logModel.steps.add(logStep.copyWith());
    if(mounted) widget.listener?.onStep?.call(logModel);

    if (data.thisIndex == answerData.thisIndex) {

      isCorrect = true;
      double dataCenterX = data.offset.dx + data.width / 2;
      double dataCenterY = data.offset.dy + data.height / 2;
      answerData.offset = Offset(dataCenterX - answerData.width / 2, dataCenterY - answerData.height / 2);

      data.isComplete = true;

      if (mounted) setState(() {});
      await Future.delayed(const Duration(milliseconds: 500));
      if(quizModelConfig.isStemAudioPermitted){
        while(stemPlaying){
          await Future.delayed(const Duration(milliseconds: 100));
        }
      }
      correctCheck = true;
      setOptionOffset();
      for (int i = 0; i < options.length; i++) {
        options[i].scale = 0;
      }
      correctScale = 0;
      answerData.offset = answerData.initOffset;
      if (mounted) setState(() {});
      AssetAudioUtils.playBingo();
      await Future.delayed(const Duration(milliseconds: 1000));
      getRandomData();
      if (mounted) setState(() {});
    } else {
      errorCount ++;
      widget.listener?.onErrorCount?.call(errorCount);

      data.scale = 1;
      isCorrect = false;
      answerData.shake = true;
      if (mounted) setState(() {});
      AssetAudioUtils.playErr();
      await Future.delayed(const Duration(milliseconds: 500));
      answerData.shake = false;
      if (mounted) setState(() {});

      
    }
  }



  Future<void> playNetAudio(String? filePath, String? audio, {void Function()? onRes}) async{
    
    if (!mounted) return;
    if(QuizPlayConfig.of(context).isDemo) {
      onRes?.call();
      return;
    }

    if((filePath == null && audio == null)){
      onRes?.call();
      return;
    }

    double playSpeed = QuizPlayConfig.of(context).playSpeed;

    await audioPlayerEx.stop();
    
    audioPlayerEx.playFileOrNetSync(
      filePath: filePath,
      url: audio,
      playbackRate: playSpeed,
    ).then((_){
      onRes?.call();
      if(mounted) setState(() {});
    }).catchError((e){
      onRes?.call();
      if(mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    isPad = MediaQuery.of(context).size.shortestSide >= 600;
    final String? packageFont = Theme.of(context).textTheme.bodyMedium?.fontFamily;

    if (showPreLearning) {
      return FirstTimeLearning(
        data: widget.data,
        onResult: (result, {steps, logSteps}) {
          stemPlaying = false;
          for (int i = 0; i < options.length; i++) {
            options[i].playing = false;
          }
          showPreLearning = false;
          if (mounted) setState(() {});
          logModel.steps.addAll(logSteps??[]);
          init();
        },
      );
    }

    Widget answerBodyWidget(bool isMove) {
      Widget showWidget = Container();
      if (answerData.type == 0) {
        showWidget = TipsImageWidget(
          path: answerData.image,
          filePath: answerData.imageFile,
          width: answerData.width,
          height: answerData.height,
          lightEffect: answerData.isWillAccept || answerData.isMove,
          borderLight: answerData.isWillAccept || answerData.isMoveStart,
          showTrumpet: quizModelConfig.stemAudio ?? true,
          playing: stemPlaying,
        );
      } else if (answerData.type == 1) {
        showWidget = GlassEffectWidget(
          width: answerData.width,
          height: answerData.height,
          borderRadius: 32.wMin,
          child: AutoSizeText(
            answerData.text,
            minFontSize: 12,
            maxLines: 6,
            overflow: TextOverflow.ellipsis,
            wrapWords: false,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 60.wMin,
              color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
              fontWeight: FontWeight.w600,
              fontFamily: packageFont,
              shadows: [
                Shadow(
                  color: QuizPlayConfig.of(context).quizPlayStyle.cBgPrimary.withValues(alpha: 0.5),
                  offset: Offset(0, 2.wMin),
                  blurRadius: 10.wMin,
                ),
              ],
            ),
          ),
        );
      } else if (answerData.type == 2) {
        showWidget = TrumpetWidget(
          width: answerData.width,
          height: answerData.height,
        );
      }

      Widget body = ErrShakeWidget(
        shakeOffset: 5,
        scaleOneTime: false,
        shakeCount: 3,
        showAnimation: true,
        shakeDuration: const Duration(milliseconds: 300),
        shake: answerData.shake,
        scale: false,
        child: AnimatedContainer(
          width: answerData.width,
          height: answerData.height,
          duration: const Duration(milliseconds: 200),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            transitionBuilder: (child, animation) {
              return ScaleTransition(scale: animation, child: child);
            },
            child: AnimatedScale(
              duration: const Duration(milliseconds: 200),
              scale: isCorrect ? 1.1 : 1,
              child: showWidget,
            ),
          ),
        ),
      );

      return Material(
        type: MaterialType.transparency,
        child: answerData.isMoveStart
            ? body
            : TestBoxWidget(
                id: '${widget.data?.type ?? 'unknown'}_pair_target',
                label: answerData.text,
                child: DragTarget<_TVMutualDragData>(
                  onAcceptWithDetails: _onDragComplete,
                  onWillAcceptWithDetails: (details) {
                    if (details.data == answerData) return false;
                    if (answerData.isMove) return true;
                    setState(() {
                      answerData.isWillAccept = true;
                    });
                    return true;
                  },
                  onLeave: (dragData) {
                    setState(() {
                      answerData.isWillAccept = false;
                    });
                  },
                  builder: (context, candidateData, rejectedData) {
                    return AnimatedScale(
                      duration: const Duration(milliseconds: 200),
                      scale: correctScale,
                      child: body,
                    );
                  },
                ),
              ),
      );
    }

    Widget answerWidget() {
      return AnimatedPositioned(
        left: answerData.offset.dx,
        top: answerData.offset.dy,
        duration: Duration(milliseconds: answerData.isMove ? 100 : 100),
        child: AnimatedScale(
          duration: const Duration(milliseconds: 100),
          scale: answerData.isMove ? 1 : 1,
          child: Container(
            width: answerData.width,
            height: answerData.height,
            alignment: Alignment.center,
            child: IgnorePointer(
              ignoring: isCorrect,
              child: TestBoxWidget(
                id: '${widget.data?.type ?? 'unknown'}_pair_item',
                label: answerData.text,
                child: TapScaleWidget(
                  scale: 1.02,
                  onTap: () {
                    if(answerShowAudioType == 0){
                      if (quizModelConfig.stemAudio == false) return;
                      for (int i = 0; i < options.length; i++) {
                        options[i].playing = false;
                      }
                      if (mounted) setState(() {});
                      if(stemPlaying) return;
                      stemPlaying = true;
                      if (mounted) setState(() {});
                      playNetAudio(answerData.audioFile, answerData.audio, onRes: () {
                        stemPlaying = false;
                        if (mounted) setState(() {});
                      });
                    }

                  },
                  child: IgnorePointer(
                    ignoring: answerData.isMoveStart || answerData.isMove,
                    child: Draggable<_TVMutualDragData>(
                      data: answerData,
                      maxSimultaneousDrags: 1,
                      rootOverlay: true,
                      ignoringFeedbackSemantics: false,
                      childWhenDragging: Container(),
                      feedback: StreamBuilder(
                        initialData: false,
                        stream: answerData.moveScale,
                        builder: (context, snapshot) {
                          return answerBodyWidget((snapshot.data ?? false));
                        },
                      ),
                      child: answerBodyWidget(answerData.isMove || isCorrect),
                      onDragStarted: () {
                        if(answerData.isMove) return;
                        if(answerData.isMoveStart) return;

                        if (answerShowAudioType == 0) {
                          for (int i = 0; i < options.length; i++) {
                            options[i].playing = false;
                          }
                          if (mounted) setState(() {});
                          if(stemPlaying) return;
                          stemPlaying = true;
                          if (mounted) setState(() {});
                          playNetAudio(answerData.audioFile, answerData.audio, onRes: () {
                            stemPlaying = false;
                            if (mounted) setState(() {});
                          });
                        }

                        setState(() {
                          answerData.isMoveStart = true;
                        });

                      },
                      onDragUpdate: (details) {
                        if (isCorrect) return;
                        setState(() {
                          answerData.isMove = true;
                          answerData.offset += details.delta;
                        });
                        answerData.moveScale?.add(true);
                      },
                      onDragEnd: (details) {
                        answerData.scale = 1;
                        // answerData.playing = false;


                        _onDragEnd(answerData, details);
                        answerData.moveScale?.add(false);
                        Future.delayed(const Duration(milliseconds: 300), (){
                          answerData.isMove = false;
                          answerData.isMoveStart = false;
                          if(mounted) setState(() {});

                        });
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    Widget optionItem(_TVMutualDragData data) {
      Widget showWidget = Container();
      if (data.type == 0) {
        showWidget = TipsImageWidget(
          width: data.width,
          height: data.height,
          path: data.image,
          filePath: data.imageFile,
          lightEffect: (answerData.isMove && data.isWillAccept) || data.isMove,
          borderLight: (answerData.isMove && data.isWillAccept) || data.isMoveStart,
          showTrumpet: quizModelConfig.optionAudio ?? true,
          playing: data.playing,
          testId: '${widget.data?.type ?? 'unknown'}_pair_target_${data.id}',
          testLabel: data.text,
          playTestId: '${widget.data?.type ?? 'unknown'}_play_audio_button_${data.id}',
          playTestLabel: data.text,
        );
      } else if (data.type == 1) {
        showWidget = Container(
          height: data.height,
          width: data.width,
          alignment: Alignment.center,
          child: GlassEffectWidget(
            width: data.width,
            height: data.height,
            borderRadius: 32.wMin,
            child: AutoSizeText(
              data.text,
              minFontSize: 12,
              maxLines: 6,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              wrapWords: false,
              style: TextStyle(
                fontSize: 60.wMin,
                color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                fontWeight: FontWeight.w600,
                fontFamily: packageFont,
                shadows: [
                  Shadow(
                    color: QuizPlayConfig.of(context).quizPlayStyle.cBgPrimary.withValues(alpha: 0.5),
                    offset: Offset(0, 2.wMin),
                    blurRadius: 10.wMin,
                  ),
                ],
              ),
            ),
          ),
        );
      } else if (data.type == 2) {
        showWidget = TestBoxWidget(
          id: '${widget.data?.type ?? 'unknown'}_pair_target_${data.id}',
          label: data.text,
          child: TrumpetWidget(
            height: data.height,
            width: data.width,
          ),
        );
      }

      Widget body = ErrShakeWidget(
        shakeOffset: 5,
        scaleOneTime: false,
        shakeCount: 3,
        showAnimation: true,
        shakeDuration: const Duration(milliseconds: 300),
        shake: data.shake,
        scale: false,
        child: Stack(
          alignment: Alignment.center,
          children: [
            AnimatedScale(
              duration: const Duration(milliseconds: 200),
              scale: data.thisIndex == answerData.thisIndex && isCorrect ? 1.1 : 1,
              child: showWidget,
            ),
          ],
        ),
      );
      
      return IgnorePointer(
        ignoring: optionDragging || answerData.shake,
        child: Material(
          type: MaterialType.transparency,
          child: TestBoxWidget(
            id: '${widget.data?.type ?? 'unknown'}_pair_target_${data.id}',
            label: data.text,
            child: DragTarget<_TVMutualDragData>(
              onAcceptWithDetails: (d) => _answerDragComplete(data),
              onWillAcceptWithDetails: (details) {
                setState(() {
                  // stemPlaying = false;
                  data.isWillAccept = true;
                  // data.scale = 0.9;
                });
                return true;
              },
              onLeave: (dragData) {
                setState(() {
                  data.isWillAccept = false;
                  data.scale = 1;
                });
              },
              builder: (context, candidateData, rejectedData) {
                return body;
              },
            ),
          ),
        ),
      );
    }

    return IgnorePointer(
      ignoring: correctCheck || optionInProgress,
      child: Container(
        padding: EdgeInsets.only(
          top: _mainPadding.top,
          left: _mainPadding.left,
          right: _mainPadding.right,
        ),
        alignment: Alignment.center,
        child: AnimatedScale(
          curve: Curves.elasticOut,
          duration: const Duration(milliseconds: 300),
          scale: isReady ? 1 : 0,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              const SizedBox(width: double.infinity, height: double.infinity),
              
              Positioned(
                left: answerData.offset.dx,
                top: answerData.offset.dy,
                child: Visibility(
                  visible: isReady,
                  child: Container(
                    width: answerData.width,
                    height: answerData.height,
                    alignment: Alignment.center,
                    child: _TVMutualDragSpreadWidget(
                      key: ValueKey(isReady),
                      size: answerData.isMove ? 0 : min(answerData.height, answerData.width),
                    ),
                  ),
                ),
              ),
              
              Visibility(
                visible: answerData.type == 0,
                child: answerWidget(),
              ),
              
              // 四个角的选项
              ...options.map((option) {
                return AnimatedPositioned(
                  duration: Duration(milliseconds: option.isMove ? 0 : (isCorrect ? 150 : 150)),
                  left: option.offset.dx,
                  top: option.offset.dy,
                  child: AnimatedScale(
                    duration: const Duration(milliseconds: 300),
                    scale: option.scale,
                    child: answerData.isMove || isCorrect
                        ? optionItem(option)
                        : TestBoxWidget(
                            id: '${widget.data?.type ?? 'unknown'}_pair_item_${option.id}',
                            label: option.text,
                            child: TapScaleWidget(
                              scale: 1.02,
                              onTap: () {
                                if (quizModelConfig.optionAudio == false) return;
                                stemPlaying = false;
                                for (int i = 0; i < options.length; i++) {
                                  if(option == options[i]) continue;
                                  options[i].playing = false;
                                }
                                if (mounted) setState(() {});
                                if(option.playing) return;
                                option.playing = true;
                                if (mounted) setState(() {});
                                playNetAudio(option.audioFile, option.audio, onRes: () {
                                  option.playing = false;
                                  if (mounted) setState(() {});
                                });

                              },
                              child: IgnorePointer(
                                ignoring: answerData.isMove,
                                child: Draggable<_TVMutualDragData>(
                                  key: option.draggableKey,
                                data: option,
                                maxSimultaneousDrags: 1,
                                childWhenDragging: Container(),
                                feedback: StreamBuilder(
                                  initialData: false,
                                  stream: option.moveScale,
                                  builder: (context, snapshot) {
                                    return AnimatedScale(
                                      duration: const Duration(milliseconds: 200),
                                      scale: (snapshot.data ?? false) ? 1 : 1,
                                      child: optionItem(option),
                                    );
                                  },
                                ),
                                child: optionItem(option),
                                onDragStarted: () {
                                  optionDragging = true;
                                  if (mounted) setState(() {});
                                  if (optionsAudioType == 0) {
                                    stemPlaying = false;
                                    for (int i = 0; i < options.length; i++) {
                                      if(option == options[i]) continue;
                                      options[i].playing = false;
                                    }
                                    if (mounted) setState(() {});

                                    if(option.playing) return;
                                    option.playing = true;
                                    if (mounted) setState(() {});
                                    playNetAudio(option.audioFile, option.audio, onRes: () {
                                      option.playing = false;
                                      if (mounted) setState(() {});
                                    });
                                  }
                                  setState(() {
                                    option.isMoveStart = true;
                                  });
                                },
                                onDragUpdate: (details) {
                                  if (isCorrect) return;
                                  option.moveScale?.add(true);
                                  setState(() {
                                    option.isWillAccept = false;
                                    option.isMove = true;
                                    option.offset += details.delta;
                                  });
                                },
                                onDragEnd: (details) {
                                  setState(() {
                                    option.isMoveStart = false;
                                    option.scale = 1;
                                    // option.playing = false;
                                    option.isWillAccept = false;
                                    option.moveScale?.add(false);
                                  });
                                  _onDragEnd(option, details);
                                },
                              ),
                            ),
                          ),
                        ),
                  ),
                );
              }),
              
              Visibility(
                visible: answerData.type != 0,
                child: answerWidget(),
              ),
              
              Positioned(
                left: answerData.initOffset.dx,
                top: answerData.initOffset.dy,
                child: Container(
                  width: answerData.width,
                  height: answerData.height,
                  alignment: Alignment.center,
                  child: SuccessfulPairingWidget(
                    width: min(answerData.height, answerData.width),
                    height: min(answerData.height, answerData.width),
                    scale: initFlag && correctCheck,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TVMutualDragSpreadWidget extends StatefulWidget {
  final double size;

  const _TVMutualDragSpreadWidget({super.key, required this.size});

  @override
  State<_TVMutualDragSpreadWidget> createState() => __TVMutualDragSpreadWidgetState();
}

class __TVMutualDragSpreadWidgetState extends State<_TVMutualDragSpreadWidget> with TickerProviderStateMixin {
  late AnimationController _animationController;
  Animation? _animation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(duration: const Duration(milliseconds: 1000), vsync: this);
    _animation = Tween(begin: 0.0, end: widget.size)
        .animate(CurvedAnimation(parent: _animationController, curve: Curves.linear));
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) _animationController.forward();
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant _TVMutualDragSpreadWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.size != oldWidget.size) {
      _animation = Tween(begin: 0.0, end: widget.size)
          .animate(CurvedAnimation(parent: _animationController, curve: Curves.linear));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
        animation: _animationController,
        builder: (BuildContext context, Widget? child) {
          if (widget.size <= 0) return Container();
          double o = 1.0 - ((_animation?.value) / widget.size);
          if (o <= 0) o = 0.0;
          if (o >= 1) o = 0.8;
          return Opacity(
            //透明度变化
            opacity: o,
            child: ClipOval(
              child: Container(
                width: _animation?.value,
                height: _animation?.value,
                color: Colors.white.withOpacity(0.3),
              ),
            ),
          );
        });
  }
}

class _TVMutualDragData {
  int id;
  String image;
  String imageFile;
  String text;
  String? audio;
  String? audioFile;
  String tips;

  /// content:0=image, 1=text, 2=音频
  int type;
  int thisIndex;

  Offset offset;
  Offset initOffset;
  bool isMove;
  bool isMoveStart = false;
  BehaviorSubject<bool>? moveScale;
  bool shake;
  bool isComplete;
  bool isWillAccept;
  double scale = 0.5;
  double width = 200;
  double height = 200;
  bool audioSpeedSlow = false;
  bool playing = false;
  GlobalKey? draggableKey;
  bool isOption;

  _TVMutualDragData({
    required this.id,
    this.image = "",
    this.imageFile = "",
    this.tips = "",
    this.audio,
    this.audioFile,
    this.text = "",
    required this.type,
    required this.thisIndex,
    this.offset = Offset.zero,
    this.initOffset = Offset.zero,
    this.isMove = false,
    this.shake = false,
    this.isComplete = false,
    this.moveScale,
    this.isWillAccept = false,
    this.draggableKey,
    this.isOption = true,
  });

  _TVMutualDragData copy() {
    return _TVMutualDragData(
      id: id,
      image: image,
      imageFile: imageFile,
      text: text,
      tips: tips,
      audio: audio,
      audioFile: audioFile,
      type: type,
      thisIndex: thisIndex,
      offset: offset,
      initOffset: initOffset,
      isMove: isMove,
      shake: shake,
      isComplete: isComplete,
      moveScale: moveScale,
      isWillAccept: isWillAccept,
    );
  }
}
