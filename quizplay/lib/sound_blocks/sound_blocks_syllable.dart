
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

import '../component/errShakeWidget.dart';
import '../component/play_icon_button.dart';
import '../models/quiz_operation_steps_model.dart';
import '../models/quiz_play_style.dart';
import '../utils/config.dart';
import '../utils/log_data_utils.dart';
import '../utils/singleton_play_file_or_net.dart';



Map<String, dynamic> test = {
        "uid": 412138,
        "type": "SOUND_BLOCKS",
        "purpose": "LEARN",
        "contentList": [
          {
            "uid": 126566,
            "type": "EN_WORD",
            "semanticId": 697753
          }
        ],
        "stems": [
          {
            "text": "Mars",
            "altText": "mɑːrz",
            "audioUrl": "https://track.timelywise.cn/knowledge/speech/EAAE4FF627A30D7D1F3F477362E7F59C.mp3?auth_key=1760103597-kszdskcaqdjy-0-a123916714afd4619f8f6040ebb81dda",
            "imageUrl": "https://img.timelywise.cn/knowledge/semantic/4F205554EAFE41BAD5760B177EACC7E1.webp?auth_key=1760103597-hg03pylrhuez-0-727161c91387673f8f9cc3297f9b941c",
            "imageKey": "knowledge/semantic/4F205554EAFE41BAD5760B177EACC7E1.webp"
          }
        ],
        "options": [
          {
            "text": "m",
            "altText": "m",
            "audioUrl": "https://track.timelywise.cn/img/CshusShOe6ONRo7Aad61jtb5Ri0xt31jwD7W3J2gNrsDknhz.mp3?auth_key=1760103597-vxq1bhbf0tj2-0-0e90ba8b349803488dec500ffffee9a5",
            "positions": [
              0
            ]
          },
          {
            "text": "a",
            "altText": "ɑː",
            "audioUrl": "https://track.timelywise.cn/knowledge/speech/441DF6CCE4CB52717AA677C1DDEFC217.mp3?auth_key=1760103597-nrx5mnvn6m62-0-25388e60027fbdf3fdcd617253d0be2f",
            "positions": [
              1
            ]
          },
          {
            "text": "r",
            "altText": "r",
            "audioUrl": "https://track.timelywise.cn/img/0Z8ops3V1sie79Hjh1WLeshkPo3UCFBPMl7KGkeWEWjVbUQL.mp3?auth_key=1760103597-9hb6bw16htqz-0-d31652461e3202eadf45ed6930ce4a92",
            "positions": [
              2
            ]
          },
          {
            "text": "s",
            "altText": "z",
            "audioUrl": "https://track.timelywise.cn/img/eLPXcGN5BahlwL5V0q9FzXvqgQ8sdQVe4JUYNxcXvKUbL0Dj.mp3?auth_key=1760103597-sa9kj7cjz9x5-0-2e97255e3a877c591904d186d5dfc119",
            "positions": [
              3
            ]
          }
        ],
        "config": {
          "uid": 1473,
          "stemDisplay": "IMAGE",
          "optionDisplay": "TEXT",
          "preTeaching": null,
          "stemAudio": true,
          "optionAudio": true,
          "questionAudio": null,
          "inputMode": "CHOICE",
          "highlight": null,
          "followSentence": null,
          "breakdownLevel": "PHONEME",
          "optionCount": null,
          "errorCount": null
        },
        "estimatedTime": 45
      };

class SoundBlocksSyllable extends StatefulWidget {
  final QuizModel? data;
  final QuizPlayListener? listener;
  /// 拼读积木-音节
  const SoundBlocksSyllable({super.key, this.data, this.listener});

  @override
  State<SoundBlocksSyllable> createState() => _SoundBlocksSyllableState();
}

class _SoundBlocksSyllableState extends State<SoundBlocksSyllable> with TickerProviderStateMixin{
  
  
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
    stemText = stem.text;
    gloss = stem.gloss;
    stemVideo = stem.video;
    stemVideoController =
        (quizModelConfig.stemIsVideo || quizModelConfig.stemIsVideoText)
            ? TipsVideoWidgetController()
            : null;



    List<QuizModelOptions?> options = widget.data?.options??[];
    if(options.isEmpty) return;
    for(int i = 0; i < options.length; i++){
      if(options[i] == null) continue;

      soundBlocksModels.add(_SoundBlocksModel(
        index: i,
        itemText: options[i]?.text,
        textWidth: getTextWidth(options[i]?.text),
        phonetic: options[i]?.altText,
        positions: options[i]?.positions,
        key: GlobalKey(),
      ));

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
    }

    soundBlocksOptionModels.shuffle();

    _logQuizEvent("题型数据初始化完成", data: {
      "exerciseId": widget.data?.uid,
      "stemText": stemText,
      "blankCount": soundBlocksModels.length,
      "optionCount": soundBlocksOptionModels.length,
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
          fontSize: 80.wMin,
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
    widget.listener?.onLog?.call("quiz----拼读积木-音节 $message$suffix");
  }


  Future<void> playStemAudio() async{
    // 文本考核题型统一为：题干播放只播 TTS，视频保持手动播放。
    if(!mounted) return;
    if(stemAudioFilePath == null && stemAudioUrl == null) {
      _logQuizEvent("题干音频播放跳过", data: {"reason": "no_audio_source"});
      return;
    }
    if(QuizPlayConfig.of(context).isDemo) {
      _logQuizEvent("题干音频播放跳过", data: {"reason": "isDemo"});
      return;
    }
    if(!quizModelConfig.isStemAudioPermitted) {
      _logQuizEvent("题干音频播放跳过", data: {"reason": "stem_audio_not_permitted"});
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
  _SoundBlocksModel? checkTouchBlank(_SoundBlocksOptionModel data){
    if(data.isCompleted) return null;

    for(int i = 0; i < soundBlocksOptionModels.length; i++){
      soundBlocksModels[i].isTouched = false;
      if(mounted) setState(() {});
    }

    RenderBox? dataRen = data.key.currentContext?.findRenderObject() as RenderBox?;
    if (dataRen == null) return null;
    final dataRenRect = data.offset & dataRen.size;
    for(int j = 0; j < soundBlocksModels.length; j++){
      if(soundBlocksModels[j].isFilled) continue;
      RenderBox? itemRen = soundBlocksModels[j].key.currentContext?.findRenderObject() as RenderBox?;
      if(itemRen == null) continue;
      final itemRenOffsetInDataRen = dataRen.globalToLocal(
        itemRen.localToGlobal(Offset.zero),
      );
      final itemRenRect = itemRenOffsetInDataRen & itemRen.size;
      if (dataRenRect.overlaps(itemRenRect)) {
        soundBlocksModels[j].isTouched = true;
        if(mounted) setState(() {});
        return soundBlocksModels[j];
      }
    }

    return null;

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
    _SoundBlocksModel? blank = checkTouchBlank(data);
    if(blank == null) return;
  }

  void _onPanEnd(DragEndDetails details, _SoundBlocksOptionModel data){
    data.isDragging = false;
    if(mounted) setState(() {});

    _SoundBlocksModel? blank = checkTouchBlank(data);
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
  Future<void> checkAnswer(_SoundBlocksOptionModel data, _SoundBlocksModel blank) async{
    _logQuizEvent("开始校验拖拽结果", data: {
      "exerciseId": widget.data?.uid,
      "optionText": data.itemText,
      "optionPhonetic": data.phonetic,
      "optionPositions": data.positions,
      "blankIndex": blank.index,
      "blankText": blank.itemText,
      "blankPositions": blank.positions,
      "filledCountBefore": soundBlocksModels.where((e) => e.isFilled).length,
    });

    bool isRight = false;

    if(data.itemText?.length == 1){
      
      List<int> rightIndexs = [];
      for(int i = 0; i < soundBlocksModels.length; i++){
        if(soundBlocksModels[i].itemText == data.itemText && soundBlocksModels[i].phonetic == data.phonetic){
          rightIndexs.add(i);
        }
      }

      if(data.itemText?.toLowerCase() == blank.itemText?.toLowerCase() && rightIndexs.contains(blank.index)){
        isRight = true;
      }


    }else{

      isRight = data.positions?.join() == blank.positions?.join();

    }

    
    logStep.endTime = DateTime.now();
    logStep.details = QuizLogStepDetails(
      target: blank.itemText,
      match: data.itemText,
    );
    logModel.steps.add(logStep.copyWith());
    widget.listener?.onStep?.call(logModel);
    logStep.startTime = DateTime.now();

    _logQuizEvent("拖拽结果校验完成", data: {
      "exerciseId": widget.data?.uid,
      "optionText": data.itemText,
      "blankText": blank.itemText,
      "isRight": isRight,
      "errorCount": errorCount,
      "stepCount": logModel.steps.length,
    });


    if(!isRight){
      // 错误
      errorCount ++;
      widget.listener?.onErrorCount?.call(errorCount);

      blank.isErr = true;
      if(mounted) setState(() {});
      AssetAudioUtils.playErr().then((_){
        blank.isErr = false;
        blank.isTouched = false;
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
    blank.isTouched = false;
    blank.isFilled = true;
    if(mounted) setState(() {});

    final unfilledIndices = soundBlocksModels
        .where((e) => !e.isFilled)
        .map((e) => e.index)
        .toList();
    _logQuizEvent("填空状态更新完成", data: {
      "exerciseId": widget.data?.uid,
      "optionText": data.itemText,
      "filledIndex": blank.index,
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
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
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
        minWidth: min(soundBlocksOptionModels.length * 300.wMin, 1100.wMin),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          _buildBlankWidget(),
          Positioned(
            bottom: 140.wMin,
            child: _buildOptionWidget(),
          ),
        ],
      ),
    );
  }

  Widget _buildBlankWidget(){

    List<_SoundBlocksOptionModel> sortModels = List.from(soundBlocksOptionModels);
    sortModels.sort((a, b) => a.index.compareTo(b.index));

    List<String> _separators = [];
    if((stemText??"").isNotEmpty){
      _separators = List.filled(soundBlocksModels.length - 1, "");
      String sText = stemText??"";
      int searchPos = 0;
      for(int i = 0; i < soundBlocksModels.length; i++){
        String block = soundBlocksModels[i].itemText??"";
        int idx = sText.indexOf(block, searchPos);
        if(idx != -1){
          if(i > 0){
            _separators[i - 1] = sText.substring(searchPos, idx);
          }
          searchPos = idx + block.length;
        }
      }
    }

    List<Widget> blankChildren = [];
    for(int i = 0; i < soundBlocksModels.length; i++){
      blankChildren.add(_buildBlankItemWidget(soundBlocksModels[i]));
      if(i < soundBlocksModels.length - 1){
        String sep = _separators.isNotEmpty ? _separators[i] : "";
        if(sep.trim().isNotEmpty){
          blankChildren.add(_buildSeparatorWidget(sep));
        }
      }
    }

    return Container(
      height: double.infinity,
      child: IntrinsicWidth(
        child: Column(
          spacing: 40.wMin,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
        
        
            Wrap(
              runSpacing: 24.wMin,
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: blankChildren,
            ),
        
            
            Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(sortModels.length, (index){
                return _buildPhoneticItemWidget(sortModels[index]);
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBlankItemWidget(_SoundBlocksModel model){

    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;

    Color notFill = QuizPlayConfig.of(context).quizPlayStyle.cBgTertiary;
    Color backColor = model.isFilled ? Colors.transparent : notFill;


    Widget bodyWidget = Container();
    if(model.isFilled){
      bodyWidget = Text(
        model.itemText??"",
        key: ValueKey("blank_${model.index}_fill"),
        style: TextStyle(
          fontSize: 80.wMin * quizPlayStyle.fontSizeMultiple,
          fontWeight: FontWeight.w600,
          color: quizPlayStyle.cTextPrimary,
        ),
      );
    }else{
      bodyWidget = Container(
        key: ValueKey("blank_${model.index}_not_fill"),
        width: 200.wMin,
        height: 130.wMin * QuizPlayConfig.of(context).quizPlayStyle.fontSizeMultiple,
        alignment: Alignment.center,
        child: AnimatedOpacity(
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
      );
    }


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
            child: bodyWidget,
          ),
        ),
      ),
    );
  }

  Widget _buildSeparatorWidget(String sep){
    String display = sep.trim();
    if(display.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 8.wMin),
      child: Text(
        display,
        style: TextStyle(
          fontSize: 80.wMin * QuizPlayConfig.of(context).quizPlayStyle.fontSizeMultiple,
          fontWeight: FontWeight.w600,
          color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
        ),
      ),
    );
  }

  Widget _buildPhoneticItemWidget(_SoundBlocksOptionModel data){
    if(data.phonetic == null) return Container();
    return AnimatedOpacity(
      opacity: data.isCompleted ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 200),
      child: Text(
        data.phonetic??"",
        style: TextStyle(
          fontSize: 48.wMin * QuizPlayConfig.of(context).quizPlayStyle.fontSizeMultiple,
          fontWeight: FontWeight.w400,
          color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
          fontFamily: QuizPlayConfig.of(context).quizPlayStyle.fontPhonetic,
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
                height: 130.wMin * QuizPlayConfig.of(context).quizPlayStyle.fontSizeMultiple,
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
                    fontSize: 80.wMin * QuizPlayConfig.of(context).quizPlayStyle.fontSizeMultiple,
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
          playStemAudio();
        },
      ),
    );
  }

  /// 音频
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
            playStemAudio();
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
          playStemAudio();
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

  /// 每个序选项的文本
  String? itemText;

  /// 音标
  String? phonetic;

  List<int?>? positions;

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
    this.phonetic,
    this.positions,
    
    this.textWidth = 0.0,
    required this.key,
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
