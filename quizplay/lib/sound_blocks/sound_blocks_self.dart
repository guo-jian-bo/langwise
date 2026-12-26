
import 'dart:async';
import 'dart:math';

import 'package:audio_player_ex/audio_player_ex.dart';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/material.dart';
import 'package:quiz_play/quiz_play.dart';
import 'package:quiz_play/utils/animation_utils.dart';
import 'package:quiz_play/utils/utils.dart';
import 'package:ui_essentials/ui_essentials.dart';

import '../component/custom_painter/decoding_grading_painter.dart';
import '../component/errShakeWidget.dart';
import '../component/play_icon_button.dart';
import '../models/quiz_operation_steps_model.dart';
import '../utils/config.dart';
import '../utils/log_data_utils.dart';
import '../utils/singleton_play_file_or_net.dart';



class SoundBlocksSelf extends StatefulWidget {
  final QuizModel? data;
  final QuizPlayListener? listener;
  /// 拼读积木-自拼(音素)
  const SoundBlocksSelf({super.key, this.data, this.listener});

  @override
  State<SoundBlocksSelf> createState() => _SoundBlocksSelfState();
}

class _SoundBlocksSelfState extends State<SoundBlocksSelf> with TickerProviderStateMixin{
  /// 日志
  QuizLogModel logModel = QuizLogModel();
  QuizLogStepModel logStep = QuizLogStepModel();
  /// 错误次数
  int errorCount = 0;

  QuizModelConfig quizModelConfig = QuizModelConfig();

  /// 空白位置
  List<_SoundBlocksModel> soundBlocksModels = [];

  /// 选项
  List<_SoundBlocksOptionModel> soundBlocksOptionModels = [];

  /// 音标
  List<_SoundBlocksOptionModel> phoneticModels = [];

  /// 题干是否正在播放
  bool isStemPlaying = false;
  bool _videoLocked = false;

  /// 题干音频文件路径
  String? stemAudioFilePath;
  /// 题干音频网络路径
  String? stemAudioUrl;

  /// 图片路径
  String? stemImagePath;
  /// 图片文件路径
  String? stemImageFilePath;

  /// 题干文本
  String? stemText;

  /// 题干音标
  List<QuizModelGloss?>? gloss;
  QuizModelVideo? stemVideo;
  TipsVideoWidgetController? stemVideoController;



  StreamSubscription<QuizStateType>? stateController;

  AudioPlayerEx audioPlayerEx = AudioPlayerEx(businessKey: QuizAudioErrorMonitor.instance.businessKey);

  @override
  void initState(){
    super.initState();
    // widget.data = QuizModel.fromJson(test);
    if(widget.data != null){
      logModel.exerciseId = widget.data?.uid;
      WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
        logModel.startTime = DateTime.now();
        logStep.startTime = DateTime.now();
        logStep.trigger = QuizLogTrigger.drag;
        if(mounted) widget.listener?.onStep?.call(logModel);
        _logQuizEvent("题型初始化", data: {
          "exerciseId": widget.data?.uid,
          "breakdownLevel": widget.data?.config?.breakdownLevel,
          "stemCount": widget.data?.stems?.length,
          "optionCount": widget.data?.options?.length,
          "hasFinishListener": widget.listener?.onFinish != null,
        });
        stateListener();
        initData();
      });
    }
  }

  @override
  void dispose(){
    unawaited(stemVideoController?.release());
    stateController?.cancel();
    audioPlayerEx.dispose();
    super.dispose();
  }

  void stateListener() {
    if(!mounted) return;
    stateController = QuizPlayConfig.of(context).stateController?.stream.listen((state) async {
      _logQuizEvent("收到播放状态变更", data: {
        "exerciseId": widget.data?.uid,
        "state": state.name,
      });
      if (state == QuizStateType.pauseAllState) {
        isStemPlaying = false;
        if (mounted) setState(() {});
        await audioPlayerEx.stop();
        await stemVideoController?.stopAndReset();
      } 
    });
  }

  Future<void> initData() async{
    quizModelConfig = widget.data?.config ?? QuizModelConfig();
    QuizModelStems? stem = widget.data?.stems?.first;
    if(stem == null) return;
    audioPlayerEx.setAudioContext();
    stemAudioFilePath = stem.audioFileUrl;
    stemAudioUrl = stem.audioUrl;
    stemImagePath = stem.imageUrl;
    stemImageFilePath = stem.imageFileUrl;
    gloss = stem.gloss;
    stemVideo = stem.video;
    stemVideoController =
        (quizModelConfig.stemIsVideo || quizModelConfig.stemIsVideoText)
            ? TipsVideoWidgetController()
            : null;

    stemText = stem.text;

    List<QuizModelOptions?> options = widget.data?.options??[];
    if(options.isEmpty) return;
    for(int i = 0; i < options.length; i++){
      if(options[i] == null) continue;

      soundBlocksOptionModels.add(_SoundBlocksOptionModel(
        index: i,
        itemText: options[i]?.text,
        positions: options[i]?.positions,
        phonetic: options[i]?.altText,
        audioFilePath: options[i]?.audioFileUrl,
        audioUrl: options[i]?.audioUrl,
        textWidth: getTextWidth(options[i]?.text),
        key: GlobalKey(),
      ));

      phoneticModels.add(_SoundBlocksOptionModel(
        index: i,
        itemText: options[i]?.text,
        positions: (options[i]?.altText??"").isEmpty ? [] : options[i]?.positions,
        phonetic: options[i]?.altText,
        audioFilePath: options[i]?.audioFileUrl,
        audioUrl: options[i]?.audioUrl,
        textWidth: getTextWidth(options[i]?.text),
        key: GlobalKey(),
      ));
    }


    for(int i = 0; i < (stemText?.length??0); i++){
      String itemText = stemText?[i]??"";

      soundBlocksModels.add(_SoundBlocksModel(
        index: i,
        itemText: itemText,
        textWidth: getTextWidth(itemText),
        key: GlobalKey(),
        isFilled: itemText == "-",
      ));

      
    }

    soundBlocksOptionModels.shuffle();

    _logQuizEvent("题型数据初始化完成", data: {
      "exerciseId": widget.data?.uid,
      "stemText": stemText,
      "blankCount": soundBlocksModels.length,
      "optionCount": soundBlocksOptionModels.length,
      "phoneticCount": phoneticModels.length,
      "isStemAudioPermitted": quizModelConfig.isStemAudioPermitted,
      "isOptionAudioPermitted": quizModelConfig.isOptionAudioPermitted,
      "stemDisplay": widget.data?.config?.stemDisplay,
    });
    if(mounted) setState(() {});

    Future.delayed(const Duration(milliseconds: 300), (){
      playStemAudio();
    });
  }


  /// 获取文字的宽度
  double getTextWidth(String? text){
    if(text == null || text == "") return 0.0;
    TextPainter textPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: 64.wMin,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    return textPainter.width;
  }

  void _logQuizEvent(String message, {Object? data}) {
    final suffix =
        data == null ? "" : " ${LogDataUtils.toSingleLineJsonSafe(data)}";
    widget.listener?.onLog?.call("quiz----拼读积木-自拼 $message$suffix");
  }


  Future<void> playStemAudio({bool isPlay = true}) async{
    if(!mounted) return;
    // 文本考核题型统一为：题干播放只播 TTS，视频保持手动播放。
    if(QuizPlayConfig.of(context).isDemo) {
      _logQuizEvent("题干音频播放跳过", data: {"reason": "isDemo"});
      return;
    }
    if(!mounted) return;
    if(stemAudioFilePath == null && stemAudioUrl == null) {
      _logQuizEvent("题干音频播放跳过", data: {"reason": "no_audio_source"});
      return;
    }
    if(!isPlay) {
      _logQuizEvent("题干音频播放跳过", data: {"reason": "isPlay_false"});
      return;
    }
    double playSpeed = QuizPlayConfig.of(context).playSpeed;
    _logQuizEvent("题干音频开始播放", data: {
      "exerciseId": widget.data?.uid,
      "filePath": stemAudioFilePath,
      "url": stemAudioUrl,
      "playSpeed": playSpeed,
    });
    await _stopStemMedia(reason: "before_play_stem_audio");
    isStemPlaying = true;
    if(mounted) setState(() {});
    try {
      await audioPlayerEx.playFileOrNetSync(
        filePath: stemAudioFilePath,
        url: stemAudioUrl,
        playbackRate: playSpeed,
      );
      _logQuizEvent("题干音频播放结束", data: {
        "exerciseId": widget.data?.uid,
        "filePath": stemAudioFilePath,
        "url": stemAudioUrl,
      });
    } catch (e) {
      _logQuizEvent("题干音频播放失败", data: {
        "exerciseId": widget.data?.uid,
        "filePath": stemAudioFilePath,
        "url": stemAudioUrl,
        "error": e.toString(),
      });
    } finally {
      isStemPlaying = false;
      if(mounted) setState(() {});
    }
  }

  Future<void> _stopStemMedia({String reason = "manual"}) async{
    _logQuizEvent("停止题干媒体", data: {
      "exerciseId": widget.data?.uid,
      "reason": reason,
      "isStemPlaying": isStemPlaying,
      "hasVideoController": stemVideoController != null,
    });
    isStemPlaying = false;
    if(mounted) setState(() {});
    try {
      await audioPlayerEx.stop();
    } catch (e) {
      _logQuizEvent("停止题干音频失败", data: {
        "exerciseId": widget.data?.uid,
        "reason": reason,
        "error": e.toString(),
      });
    }
    try {
      await stemVideoController?.stopAndReset();
    } catch (e) {
      _logQuizEvent("停止题干视频失败", data: {
        "exerciseId": widget.data?.uid,
        "reason": reason,
        "error": e.toString(),
      });
    }
  }

  Future<void> _interruptStemVideoOnly() async{
    _logQuizEvent("停止题干视频", data: {
      "exerciseId": widget.data?.uid,
      "reason": "play_option_audio",
    });
    isStemPlaying = false;
    if(mounted) setState(() {});
    try {
      await stemVideoController?.stopAndReset();
    } catch (e) {
      _logQuizEvent("停止题干视频失败", data: {
        "exerciseId": widget.data?.uid,
        "reason": "play_option_audio",
        "error": e.toString(),
      });
    }
  }

  Future<void> playOptionAudio(_SoundBlocksOptionModel data) async{
    if(data.audioFilePath == null && data.audioUrl == null) {
      _logQuizEvent("选项音频播放跳过", data: {
        "optionText": data.itemText,
        "reason": "no_audio_source",
      });
      return;
    }
    if(QuizPlayConfig.of(context).isDemo) {
      _logQuizEvent("选项音频播放跳过", data: {
        "optionText": data.itemText,
        "reason": "isDemo",
      });
      return;
    }
    if(!quizModelConfig.isOptionAudioPermitted) {
      _logQuizEvent("选项音频播放跳过", data: {
        "optionText": data.itemText,
        "reason": "option_audio_not_permitted",
      });
      return;
    }
    if(data.isPlaying) {
      _logQuizEvent("选项音频播放跳过", data: {
        "optionText": data.itemText,
        "reason": "already_playing",
      });
      return;
    }

    final playSpeed = QuizPlayConfig.of(context).playSpeed;
    await _interruptStemVideoOnly();
    data.isPlaying = true;
    _logQuizEvent("选项音频开始播放", data: {
      "exerciseId": widget.data?.uid,
      "optionText": data.itemText,
      "filePath": data.audioFilePath,
      "url": data.audioUrl,
      "playSpeed": playSpeed,
    });
    SingletonPlayFileOrNet.playFileOrNet(
      filePath: data.audioFilePath,
      url: data.audioUrl,
      playbackRate: playSpeed,
    ).then((_){
      _logQuizEvent("选项音频播放结束", data: {
        "exerciseId": widget.data?.uid,
        "optionText": data.itemText,
        "filePath": data.audioFilePath,
        "url": data.audioUrl,
      });
    }).catchError((e) {
      _logQuizEvent("选项音频播放失败", data: {
        "exerciseId": widget.data?.uid,
        "optionText": data.itemText,
        "filePath": data.audioFilePath,
        "url": data.audioUrl,
        "error": e.toString(),
      });
    }).whenComplete(() {
      data.isPlaying = false;
    });
  }

  /// 检查触碰到哪个填空
  List<_SoundBlocksModel>? checkTouchBlank(_SoundBlocksOptionModel data){
    // 重置所有模块的触碰状态
    for(int i = 0; i < soundBlocksModels.length; i++){
      soundBlocksModels[i].isTouched = false;
    }
    if(mounted) setState(() {});

    if(data.isCompleted) return null;

    RenderBox? dataRen = data.key.currentContext?.findRenderObject() as RenderBox?;
    if (dataRen == null) return null;
    final dataRenRect = data.offset & dataRen.size;

    int touchIndex = -1;

    for(int j = 0; j < soundBlocksModels.length; j++){
      if(soundBlocksModels[j].isFilled) continue;
      RenderBox? itemRen = soundBlocksModels[j].key.currentContext?.findRenderObject() as RenderBox?;
      if(itemRen == null) continue;
      final itemRenOffsetInDataRen = dataRen.globalToLocal(
        itemRen.localToGlobal(Offset.zero),
      );
      final itemRenRect = itemRenOffsetInDataRen & itemRen.size;
      if (dataRenRect.overlaps(itemRenRect)) {
        touchIndex = j;
      }
    }

    List<int?> positions = data.positions??[];
    if(positions.isEmpty) return null;
    
    // 检查是否包含下划线（如 a_e）
    bool hasUnderscore = (data.itemText?.contains("_") ?? false);
    
    // 计算跨度
    int spanSize = 0;
    if(positions.length > 1){
      spanSize = (positions.last??0) - (positions.first??0); // 跨度间隔，如 [2,4] 则 spanSize=2
    }
    
    int availableSize = spanSize + 1; // 总共占用的格子数

    if(touchIndex == -1) return null;
    
    List<_SoundBlocksModel> respBlank = [];

    // 找出所有未填充的模块索引
    List<int> availableIndices = [];
    for (int i = 0; i < soundBlocksModels.length; i++) {
      if(soundBlocksModels[i].isFilled) continue;
      availableIndices.add(i);
    }
    
    // 找出触碰索引在可用索引中的位置
    int touchPosition = availableIndices.indexOf(touchIndex);
    if (touchPosition == -1) return null;
    
    if(hasUnderscore){
      // 有下划线的情况：需要找两个间隔为 spanSize 的空位
      // 遍历所有可用空位，找到包含 touchIndex 且间隔正确的配对
      int? firstIndex;
      int? lastIndex;
      
      for(int i = 0; i < availableIndices.length; i++){
        int candidateFirst = availableIndices[i];
        int candidateLast = candidateFirst + spanSize;
        
        // 检查 candidateLast 对应的位置是否也是可用的（未填充）
        if(candidateLast >= soundBlocksModels.length) continue;
        if(soundBlocksModels[candidateLast].isFilled) continue;
        
        // 检查触碰的位置是否是这对的首或尾
        if(touchIndex == candidateFirst || touchIndex == candidateLast){
          firstIndex = candidateFirst;
          lastIndex = candidateLast;
          break;
        }
      }
      
      if(firstIndex == null || lastIndex == null) return null;
      
      respBlank.add(soundBlocksModels[firstIndex]);
      respBlank.add(soundBlocksModels[lastIndex]);
      
    }else{
      // 无下划线的情况：找连续的空位
      int textLength = availableSize;
      
      int startPos;
      if (touchPosition == 0) {
        startPos = touchPosition;
      } else if (touchPosition == availableIndices.length - 1) {
        startPos = max(0, touchPosition - textLength + 1);
      } else {
        int textLength2 = textLength ~/ 2;
        startPos = max(0, touchPosition - textLength2); 
      }
      
      if (startPos + textLength > availableIndices.length) {
        startPos = max(0, availableIndices.length - textLength);
      }
      
      for (int i = 0; i < textLength && i + startPos < availableIndices.length; i++) {
        int modelIndex = availableIndices[i + startPos];
        respBlank.add(soundBlocksModels[modelIndex]);
      }
      
      if (respBlank.length < textLength) return null;
      
      // 检查是否连续（所有相邻元素的 index 差值必须为 1）
      if(respBlank.length >= 2){
        for(int i = 1; i < respBlank.length; i++){
          int diff = respBlank[i].index - respBlank[i-1].index;
          if(diff != 1) return null;
        }
      }
    }
    
    for(int i = 0; i < respBlank.length; i++){
      if(respBlank[i].isFilled) continue;
      respBlank[i].isTouched = true;
    }
    
    if(mounted) setState(() {});
    return respBlank;
  }


  void _onPanStart(DragStartDetails details, _SoundBlocksOptionModel data){
    data.isDragging = true;
    if(mounted) setState(() {});
    unawaited(_interruptStemVideoOnly());
    playOptionAudio(data);
  }

  void _onPanUpdate(DragUpdateDetails details, _SoundBlocksOptionModel data){
    data.offset += details.delta;
    if(mounted) setState(() {});
    List<_SoundBlocksModel>? blank = checkTouchBlank(data);
    if(blank == null) return;
  }

  void _onPanEnd(DragEndDetails details, _SoundBlocksOptionModel data){
    data.isDragging = false;
    if(mounted) setState(() {});

    List<_SoundBlocksModel>? blank = checkTouchBlank(data);
    if(blank == null) {
      AnimationUtils.toOffset(
        begin: data.offset, 
        end: Offset.zero, 
        that: this,
        milliseconds: 100,
        onUpdate: (p0, p1) {
          data.offset = p0;
          if(mounted) setState(() {});
          return mounted;
        },
      );
      return;
    }

    checkAnswer(data, blank);

    
  }

  /// 验证答案
  Future<void> checkAnswer(_SoundBlocksOptionModel data, List<_SoundBlocksModel> blank) async{
    if(blank.isEmpty) return;
    _logQuizEvent("开始校验拖拽结果", data: {
      "exerciseId": widget.data?.uid,
      "optionText": data.itemText,
      "optionPhonetic": data.phonetic,
      "optionPositions": data.positions,
      "blankIndices": blank.map((e) => e.index).toList(),
      "filledCountBefore": soundBlocksModels.where((e) => e.isFilled).length,
    });
    
    bool isRight = false;

    String blankText = "";
    if(data.positions?.length == 1){
      blankText = blank[0].itemText??"";

      /// 如果是一个字母 那么需要判断是不是一样的text和phonetic 如果一样那么说明是对的 
      /// 需要找到blank对应的音标 
      final int bIndex = blank[0].index; // 这个index代表字母的位置
      final String optionText = (data.itemText ?? "").trim(); // 代表选项的text
      final String optionPhonetic = (data.phonetic ?? "").trim(); // 代表选项的音标

      /// 1.现在需要做的是找到blank[0]对应的音标 寻找方法：
      ///   遍历options 找到positions包含bIndex的那个
      String blankPhonetic = "";
      for(int i = 0; i < soundBlocksOptionModels.length; i++){
        if(soundBlocksOptionModels[i].positions?.contains(bIndex) == true){
          blankPhonetic = soundBlocksOptionModels[i].phonetic??"";
        }
      }

      /// 2. 然后判断optionText和blankText是否一样 如果一样 那么判断blankPhonetic和optionPhonetic是否一样
      if(optionText.toLowerCase() == blankText.toLowerCase() && optionPhonetic == blankPhonetic){
        isRight = true;
      }

    } else if(data.positions?.length == 2){
      int conv = blank.last.index - blank.first.index;
      if(conv == 1){ // 连续的
        for(int i = 0; i < blank.length; i++){
          blankText += blank[i].itemText??"";
        }
      }else{// 不连续的 第一个和最后一个之间需要加下划线
        String first = blank.first.itemText??"";
        String last = blank.last.itemText??"";
        blankText = "${first}_$last";
      }

      // 判断是否正确 如果是多个 那么判断位置
      List<int> dataPositions = [];
      for(int i = 0; i < (data.positions?.length??0); i++){
        if(data.positions?[i] == null) continue;
        dataPositions.add(data.positions![i]!);
      }

      List<int> blankPositions = [];
      for(int i = 0; i < blank.length; i++){
        blankPositions.add(blank[i].index);
      }
      isRight = dataPositions.join() == blankPositions.join();
    }else{

      for(int i = 0; i < blank.length; i++){
        blankText += blank[i].itemText??"";
      }

      // 判断是否正确 如果是多个 那么判断位置
      List<int> dataPositions = [];
      for(int i = 0; i < (data.positions?.length??0); i++){
        if(data.positions?[i] == null) continue;
        dataPositions.add(data.positions![i]!);
      }

      List<int> blankPositions = [];
      for(int i = 0; i < blank.length; i++){
        blankPositions.add(blank[i].index);
      }
      isRight = dataPositions.join() == blankPositions.join();

    }

    logStep.endTime = DateTime.now();
    logStep.details = QuizLogStepDetails(
      target: data.itemText,
      match: blankText,
    );
    logModel.steps.add(logStep.copyWith());
    widget.listener?.onStep?.call(logModel);
    logStep.startTime = DateTime.now();  

    _logQuizEvent("拖拽结果校验完成", data: {
      "exerciseId": widget.data?.uid,
      "optionText": data.itemText,
      "matchedText": blankText,
      "isRight": isRight,
      "errorCount": errorCount,
      "stepCount": logModel.steps.length,
    });

    if(!isRight){ 

      // 错误
      errorCount ++;
      widget.listener?.onErrorCount?.call(errorCount);

      for (var element in blank) {
        element.isErr = true;
        element.isTouched = false;
      }
      if(mounted) setState(() {});
      AssetAudioUtils.playErr().then((_){
        for (var element in blank) {
          element.isErr = false;
          element.isTouched = false;
        }
        if(mounted) setState(() {});
      });
      
      AnimationUtils.toOffset(
        begin: data.offset, 
        end: Offset.zero, 
        that: this,
        milliseconds: 100,
        onUpdate: (p0, p1) {
          data.offset = p0;
          if(mounted) setState(() {});
          return mounted;
        },
      );
      return;
    }

    data.isCompleted = true;
    
    // 获取当前填入的位置
    List<int> filledPositions = [];
    for(int i = 0; i < blank.length; i++){
      blank[i].isTouched = false;
      blank[i].isFilled = true;
      filledPositions.add(blank[i].index); // 记录填入的位置
    }
    
    // 更新phoneticModels的状态
    // 找到与当前填入位置对应的phoneticModels元素
    for(int i = 0; i < phoneticModels.length; i++){
      if(phoneticModels[i].positions != null && 
         phoneticModels[i].positions!.any((pos) => filledPositions.contains(pos))){
        // 找到对应位置的phoneticModels，标记为已完成
        phoneticModels[i].isCompleted = true;
      }
    }
    
    if(mounted) setState(() {});



    final unfilledIndices = soundBlocksModels
        .where((e) => !e.isFilled)
        .map((e) => e.index)
        .toList();
    _logQuizEvent("填空状态更新完成", data: {
      "exerciseId": widget.data?.uid,
      "optionText": data.itemText,
      "filledPositions": filledPositions,
      "filledCountAfter": soundBlocksModels.where((e) => e.isFilled).length,
      "unfilledIndices": unfilledIndices,
    });

    for(int i = 0; i < soundBlocksModels.length; i++){
      if(!soundBlocksModels[i].isFilled) {
        _logQuizEvent("题目未全部完成，等待下一次拖拽", data: {
          "exerciseId": widget.data?.uid,
          "nextPendingIndex": soundBlocksModels[i].index,
        });
        return;
      }
    }

    _videoLocked = true;
    if (mounted) setState(() {});
    _logQuizEvent("题目全部填空完成，准备回放题干音频", data: {
      "exerciseId": widget.data?.uid,
      "filledCount": soundBlocksModels.length,
    });

    await Future.delayed(const Duration(milliseconds: 500));
    _logQuizEvent("完成后延时结束，准备播放题干音频", data: {
      "exerciseId": widget.data?.uid,
      "delayMs": 500,
    });
    await playStemAudio();
    // _videoLocked = false;
    // if (mounted) setState(() {});

    await Future.delayed(const Duration(milliseconds: 500));
    _logQuizEvent("完成后第二段延时结束，准备触发onFinish", data: {
      "exerciseId": widget.data?.uid,
      "delayMs": 500,
      "hasFinishListener": widget.listener?.onFinish != null,
      "mounted": mounted,
      "videoLocked": _videoLocked,
    });

    _logQuizEvent("题目完成，触发onFinish", data: {
      "exerciseId": widget.data?.uid,
      "errorCount": errorCount,
      "stepCount": logModel.steps.length,
    });
    try {
      widget.listener?.onFinish?.call(logModel);
      _logQuizEvent("onFinish调用返回", data: {
        "exerciseId": widget.data?.uid,
        "errorCount": errorCount,
        "stepCount": logModel.steps.length,
      });
    } catch (e) {
      _logQuizEvent("onFinish调用异常", data: {
        "exerciseId": widget.data?.uid,
        "error": e.toString(),
      });
    }


  }



  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 20.wMin,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildStemWidget(),
            if(quizModelConfig.stemIsVideo)
            SizedBox(height: 32.wMin,),
            
          if(quizModelConfig.stemIsVideo)
           _buildPlayIconWidget(),
          ],
        ),
        _buildBodyWidget(),
      ],
    );
  }
  

  Widget _buildBodyWidget(){
    return Container(
      constraints: BoxConstraints(
        maxWidth: 1100.wMin,
        minWidth: soundBlocksOptionModels.length * 130.wMin,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          _buildBlankWidget(),
          Positioned(
            bottom: 150.wMin,
            child: _buildOptionWidget(),
          ),
        ],
        ),
    );
  }

  Widget _buildBlankWidget(){

    return Container(
      height: double.infinity,
      alignment: Alignment.center,
      child: IntrinsicWidth(
        child: Column(
          spacing: 40.wMin,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
          

            CustomPaint(
              painter: DecodingGradingPainter(
                strokeWidth: 4.wMin,
                letterBottomHeight: 0,
                curveRadius: 25.wMin,
                color: QuizPlayConfig.of(context).quizPlayStyle.cTextBrand,
                models: List.generate(soundBlocksModels.length, (index){
                  return DecodingGradingLetterModel(
                    letter: soundBlocksModels[index].itemText??"",
                    key: soundBlocksModels[index].key,
                  );
                }),
                positions: List.generate(phoneticModels.length, (index) {
                  if(!phoneticModels[index].isCompleted) return [];
                  return phoneticModels[index].positions??[];
                }),
              ),
              child: Wrap(
                alignment: WrapAlignment.center,
                runSpacing: 24.wMin,
                children: List.generate(soundBlocksModels.length, (index) {
                  return _buildBlankItemWidget(soundBlocksModels[index]);
                }),
              ),
            ),
        
            
            Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(phoneticModels.length, (index){

                return _buildPhoneticItemWidget(phoneticModels[index]);
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBlankItemWidget(_SoundBlocksModel model){

    Color notFill = model.isTouched ? QuizPlayConfig.of(context).quizPlayStyle.cBgQuaternary : QuizPlayConfig.of(context).quizPlayStyle.cBgTertiary;
    Color backColor = model.isFilled ? Colors.transparent : notFill;

    return ErrShakeWidget(
      shakeOffset: 3,
      scaleOneTime: false,
      shakeCount: 2,
      showAnimation: true,
      shakeDuration: const Duration(milliseconds: 200),
      shake: model.isErr,
      scale: false,
      child: TestBoxWidget(
        id: '${widget.data?.type ?? 'unknown'}_sound_block_blank_${model.index}',
        label: model.itemText,
        child: Semantics(
          identifier: "quizplay-SOUND_BLOCKS-blank",
          label: model.itemText,
          container: true,
          child: AnimatedContainer(
            key: model.key,
            duration: const Duration(milliseconds: 200),

            margin: EdgeInsets.symmetric(horizontal: model.isFilled ? 0 : 12.wMin),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24.wMin),
              color: backColor,
              border: Border.all(
                color: QuizPlayConfig.of(context).quizPlayStyle.cBorderPrimary.withValues(alpha: model.isFilled ? 0 : 1),
                width: 2.wMin,
              ),
            ),
            child: Stack(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: (model.isFilled ? model.textWidth + 16.wMin : 110.wMin) * QuizPlayConfig.of(context).quizPlayStyle.fontSizeMultiple,
                  height: 110.wMin * QuizPlayConfig.of(context).quizPlayStyle.fontSizeMultiple,
                  alignment: Alignment.center,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      AnimatedOpacity(
                        duration: const Duration(milliseconds: 200),
                        opacity: model.isTouched ? 1.0 : 0.0,
                        child: DottedBorder(
                          borderType: BorderType.RRect,
                          radius: Radius.circular(24.wMin),
                          color: model.isErr ? Colors.red : const Color(0xff38BDF8),
                          padding: EdgeInsets.zero,
                          strokeWidth: 2.wMin,
                          dashPattern: [6.wMin, 4.wMin],
                          child: Container(),
                        ),
                      ),
                      AnimatedOpacity(
                        duration: const Duration(milliseconds: 100),
                        opacity: model.isFilled ? 1.0 : 0.0,
                        child: Container(
                          width: model.textWidth + 10.wMin,
                          // height: 110.wMin,
                          alignment: Alignment.center,
                          child: Text(
                            model.itemText??"",
                            style: TextStyle(
                              fontSize: 64.wMin * QuizPlayConfig.of(context).quizPlayStyle.fontSizeMultiple,
                              fontWeight: FontWeight.w600,
                              color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
        
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPhoneticItemWidget(_SoundBlocksOptionModel model){
    if(model.phonetic == null) return Container();
    return AnimatedOpacity(
      opacity: model.isCompleted ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 200),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 8.wMin),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8.wMin),
          color: QuizPlayConfig.of(context).quizPlayStyle.cBgQuaternary,
        ),
        child: Text(
          model.phonetic??"", // 使用正确位置的音标
          style: TextStyle(
            fontSize: 48.wMin * QuizPlayConfig.of(context).quizPlayStyle.fontSizeMultiple,
            fontWeight: FontWeight.w400,
            color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
            height: 1.25,
            fontFamily: QuizPlayConfig.of(context).quizPlayStyle.fontPhonetic,
          ),
        ),
      ),
    );
}

  Widget _buildOptionWidget(){
    return Wrap(
      spacing: 24.wMin,
      runSpacing: 24.wMin,
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: List.generate(soundBlocksOptionModels.length, (index) {
        return _buildOptionItemWidget(soundBlocksOptionModels[index]);
      }),
    );
  }

  Widget _buildOptionItemWidget(_SoundBlocksOptionModel model){
    return IgnorePointer(
      ignoring: model.isCompleted,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 100),
        opacity: model.isCompleted ? 0.0 : 1.0,
        child: Semantics(
          identifier: "quizplay-SOUND_BLOCKS-option",
          label: model.itemText,
          container: true,
          child: TestBoxWidget(
            id: '${widget.data?.type ?? 'unknown'}_sound_block_drag_${model.index}',
            label: model.itemText,
            child: GestureDetector(
              key: model.key,
              onPanStart: (details) => _onPanStart(details, model),
              onPanUpdate: (details) => _onPanUpdate(details, model),
              onPanEnd: (details) => _onPanEnd(details, model),
              child: Transform.translate(
                offset: model.offset,
                child: AnimatedContainer(
                duration: const Duration(milliseconds: 100),
                height: 110.wMin * QuizPlayConfig.of(context).quizPlayStyle.fontSizeMultiple,
                width: (model.textWidth + 48.wMin)  * QuizPlayConfig.of(context).quizPlayStyle.fontSizeMultiple,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24.wMin),
                  color: QuizPlayConfig.of(context).quizPlayStyle.cBgTertiary,
                  border: Border.all(
                    color: model.isDragging ? const Color(0xff38BDF8) : QuizPlayConfig.of(context).quizPlayStyle.cBorderPrimary,
                    width: 2.wMin,
                  ),
                ),
                child: Text(
                  model.itemText??"",
                  style: TextStyle(
                    fontSize: 64.wMin * QuizPlayConfig.of(context).quizPlayStyle.fontSizeMultiple,
                    fontWeight: FontWeight.w600,
                    color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }


  Widget _buildStemWidget(){
    Widget stemWidget = Container();
    if(quizModelConfig.stemIsVideoText){
      stemWidget = _buildStemVideoTextWidget();
    }else if(quizModelConfig.isImageText){ //图文
      stemWidget = _buildStemImageTextWidget();
    }else if(quizModelConfig.stemIsImage){ //图片
      stemWidget = _buildStemImageWidget();
    }else if(quizModelConfig.stemIsVideo){
      stemWidget = _buildStemVideoWidget();
    }else if(quizModelConfig.stemIsText){ //文本
      stemWidget = _buildStemTextWidget();
    }else if(quizModelConfig.stemIsAudio){
      stemWidget = _buildStemAudioWidget();
    }
    return stemWidget;
  }

  /// 图文
  Widget _buildStemImageTextWidget(){
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        quizModelConfig.stemIsVideoText ? _buildStemVideoWidget() : _buildStemImageWidget(),
        _buildTextWidget(),
      ],
    );
  }

  /// 图片
  Widget _buildStemImageWidget(){
    return Center(
      child: TipsImageWidget(
        path: stemImagePath??"",
        filePath: stemImageFilePath,
        glossList: gloss,
        width: 600.wMin,
        height: 600.wMin,
        showTrumpet: quizModelConfig.isStemAudioPermitted,
        playing: isStemPlaying,
        testId: '${widget.data?.type ?? 'unknown'}_sound_block',
        testLabel: stemText ?? "",
        playTestId: '${widget.data?.type ?? 'unknown'}_play_audio_button',
        playTestLabel: stemText ?? "",
        onPlay: () {
          playStemAudio(isPlay: quizModelConfig.isStemAudioPermitted);
        },
      ),
    );
  }

  /// 音频
  /// 
  Widget _buildStemAudioWidget(){
    return Center(
      child: TestBoxWidget(
        id: '${widget.data?.type ?? 'unknown'}_play_audio_button',
        label: stemText ?? "",
        child: TrumpetWidget(
          width: 600.wMin,
          height: 600.wMin,
          playing: isStemPlaying,
          scale: 1.02,
          onTap: () {
            playStemAudio(isPlay: quizModelConfig.isStemAudioPermitted);
          },
        ),
      ),
    );
  }

    Widget _buildStemVideoWidget(){
    final posterPath = (stemImagePath?.trim().isNotEmpty ?? false)
        ? stemImagePath!.trim()
        : "";
    return Center(
      child: TipsVideoWidget(
        posterPath: posterPath,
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
          if (_videoLocked) return;
          await audioPlayerEx.stop();
        },
        onPlayingChanged: (playing) {
          isStemPlaying = playing;
          if (mounted) setState(() {});
        },
      ),
    );
  }

  /// 文本
  Widget _buildStemTextWidget(){
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildPlayIconWidget(),
        _buildTextWidget(),
      ],
    );
  }

  Widget _buildStemVideoTextWidget(){
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildStemVideoWidget(),
        _buildTextWidget(),
      ],
    );
  }

  Widget _buildPlayIconWidget(){
    return Visibility(
      visible: quizModelConfig.isStemAudioPermitted,
      child: PlayIconButton(
        playing: isStemPlaying,
        testId: '${widget.data?.type ?? 'unknown'}_play_audio_button',
        testLabel: stemText ?? "",
        onTap: () {
          playStemAudio(isPlay: quizModelConfig.isStemAudioPermitted);
        },
      ),
    );
  }

  Widget _buildTextWidget(){
    return Container(
      constraints: BoxConstraints(
        maxWidth: 800.wMin,
        maxHeight: quizModelConfig.stemIsText ? 800.wMin : 500.wMin,
      ),
      child: AutoSizeText(
        stemText??"",
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 64.wMin * QuizPlayConfig.of(context).quizPlayStyle.fontSizeMultiple,
          color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }



}


class _SoundBlocksModel{
  int index;

  /// 每字母的文本
  String? itemText;

  /// 是否填写
  bool isFilled = false;

  /// 是否被触碰
  bool isTouched = false;

  /// 文字的宽度
  double textWidth;

  /// 是否错误
  bool isErr = false;

  GlobalKey key;

  _SoundBlocksModel({
    required this.index,
    this.itemText,

    this.textWidth = 0.0,
    required this.key,
    this.isFilled = false,
  });
}

class _SoundBlocksOptionModel{
  int index;

  String? itemText;

  /// 音标
  String? phonetic;

  /// 自拼解码分级
  List<int?>? positions;

  /// 音频文件路径
  String? audioFilePath;

  /// 音频网络路径
  String? audioUrl;

  /// 是否正在播放
  bool isPlaying = false;

  /// 文字的宽度
  double textWidth;

  /// 正在拖动
  bool isDragging = false;

  /// 偏移量
  Offset offset = Offset.zero;

  /// 是否完成
  bool isCompleted = false;

  GlobalKey key;

  _SoundBlocksOptionModel({
    required this.index,
    this.itemText,
    this.phonetic,
    this.positions,
    this.audioFilePath,
    this.audioUrl,
    this.textWidth = 0.0,
    required this.key,
  });
}
