
import 'dart:async';
import 'dart:io';

import 'package:audio_player_ex/audio_player_ex.dart';
import 'package:eval/eval.dart';
import 'package:flutter/material.dart';
import 'package:quiz_play/component/errShakeWidget.dart';
import 'package:quiz_play/component/tap_scale_widget.dart';
import 'package:quiz_play/utils/config.dart';
import 'package:quiz_play/utils/oral_evaluation_service.dart';
import 'package:ui_essentials/ui_essentials.dart';

import '../component/custom_painter/decoding_grading_painter.dart';
import '../component/microphone_widget.dart';
import '../component/play_icon_button.dart';
import '../component/quiz_next_button_widget.dart';
import '../models/quiz_operation_steps_model.dart';
import '../models/sheng_tong_response_model.dart';
import '../quiz_play.dart';
import '../utils/oral_evaluation_utils.dart';
import '../utils/recording_server_utils.dart';
import '../utils/toast_utils.dart';
import '../utils/utils.dart';
import 'pronunciation_breakdown_fun.dart';
import 'pronunciation_breakdown_result_widget.dart';



Map<String, dynamic> test = {
  "uid": 319511,
  "testType": null,
  "type": "PRONUNCIATION_BREAKDOWN",
  "purpose": "LEARN",
  "reason": null,
  "contentList": [
    {
      "type": "EN_WORD",
      "uid": 304845,
      "semanticId": 1118648
    }
  ],
  "stems": [
    {
      "text": "twenty-three",
      "altText": "ˈtwenti θriː",
      "audioUrl": "https://track.timelywise.cn/knowledge/speech/F2EBEE96732F3A25B72A51D0E58742F6.mp3?auth_key=1764859853-sjanhd1gczd4-0-f1c4839d822f42b1282d96490efca8a2",
      "audioFileUrl": null,
      "textAss": null,
      "imageUrl": "https://img.timelywise.cn/knowledge/semantic/45B7BAB3968EDB49919B59EE6A34A972.webp?auth_key=1764859853-4xx1uphw86lv-0-d625d489ceab2fb06ae80ba5105706fe",
      "imageFileUrl": null,
      "direction": null,
      "category": null,
      "difficulty": null,
      "styleId": null,
      "imageId": null
    }
  ],
  "options": [
    {
      "text": "twen",
      "altText": "ˈtwen",
      "positions": [
        0,
        1,
        2,
        3
      ],
      "audioUrl": "https://track.timelywise.cn/knowledge/en/speech/Nv0eqIZn2tM5eR36ueJLEtW5pPbRBljoTbXdWSnMJMLTMSXZ.mp3?auth_key=1764859853-brglx1apm1g9-0-2b9fcc4ec32c4ac1c9f7df1696d4a461",
      "audioFileUrl": null,
      "imageUrl": null,
      "imageFileUrl": null,
      "difficulty": null,
      "isAnswer": null,
      "position": null
    },
    {
      "text": "ty",
      "altText": "ti",
      "positions": [
        4,
        5
      ],
      "audioUrl": "https://track.timelywise.cn/knowledge/speech/D0C7CA6E9064DBB7AB147BEBC2753842.mp3?auth_key=1764859853-8rdg1t9h2lrf-0-ebd45bced4ed357ded8a9acddc6d3862",
      "audioFileUrl": null,
      "imageUrl": null,
      "imageFileUrl": null,
      "difficulty": null,
      "isAnswer": null,
      "position": null
    },
    {
      "text": "three",
      "altText": "θriː",
      "positions": [
        7,
        8,
        9,
        10,
        11
      ],
      "audioUrl": "https://track.timelywise.cn/knowledge/speech/83D2B263FDF711ADAB82D0350020B11F.mp3?auth_key=1764859853-j1xcw4942l9s-0-ed8283e41c1150c1b20c4664db729b3e",
      "audioFileUrl": null,
      "imageUrl": null,
      "imageFileUrl": null,
      "difficulty": null,
      "isAnswer": null,
      "position": null
    }
  ],
  "guide": [
    {
      "text": "Listen to each sound part of the word and repeat. Then say the whole word. Tap to listen again.",
      "lang": "en"
    },
    {
      "text": "听单词的每个发音部分并跟读。然后读出整个单词。可点击重复听发音。",
      "lang": "zh"
    }
  ],
  "config": {
    "stemDisplay": "IMAGE_TEXT",
    "optionDisplay": "TEXT",
    "preTeaching": null,
    "stemAudio": true,
    "optionAudio": true,
    "questionAudio": null,
    "followSentence": null,
    "highlight": null,
    "inputMode": null,
    "breakdownLevel": "SYLLABLE",
    "optionCount": null,
    "uid": 1581
  },
  "status": null,
  "access": "NORMAL",
  "correct": null,
  "result": null,
  "estimatedTime": 23,
  "missionIndex": null,
  "score": null,
  "duration": null,
  "editable": null
};

class PronunciationBreakdown extends StatefulWidget {
  final QuizModel? data;
  final QuizPlayListener? listener;
  /// 拼读拆解
  const PronunciationBreakdown({super.key, this.data, this.listener});

  @override
  State<PronunciationBreakdown> createState() => _PronunciationBreakdownState();
}

class _PronunciationBreakdownState extends State<PronunciationBreakdown> {

  /// 日志
  QuizLogModel logModel = QuizLogModel();

  QuizLogStepModel logStep = QuizLogStepModel();

  /// 错误次数
  int errorCount = 0;

  QuizModelConfig quizModelConfig = QuizModelConfig();
  String? audio;
  String? audioFile;
  String? image;
  String? imageFile;
  QuizModelVideo? stemVideo;
  String? stemContentText;
  String? stemContentPhonetic;
  List<QuizModelGloss?>? gloss;

  bool stemPlaying = false;

  /// 当前执行的选项下标
  int currentOptionIndex = -1;


  /// 拆分的数组
  List<BreakdownOptionModel> optionList = [];

  /// 题干文字字母的数组
  List<BreakdownOptionLetterModel> stemLetterList = [];

  /// 评测结果
  ShengTongResponseModel? shengTongResponse;

  /// 要显示的评测结果表格数据
  List<PronunciationBreakdownResultTableModel> resultTableList = [];

  /// 是否显示结果
  bool isShowResult = false;

  AudioPlayerEx audioPlayerEx = AudioPlayerEx(businessKey: QuizAudioErrorMonitor.instance.businessKey);
  TipsVideoWidgetController? stemVideoController;

  MicrophoneController microphoneController = MicrophoneController();

  /// 状态控制
  StreamSubscription<QuizStateType>? stateController;
  StreamSubscription<RecordingServerData>? streamSubscription;
  StreamSubscription<double>? waveAmplitudeSubscription;
  /// 结算的音量大小水波纹呢大小
  double? waveAmplitudeSize;
  bool isPause = false;

  /// 是否评测题干
  bool isEvalStem = false;

  /// 是否抖动题干 错误时抖动
  bool isShakeStem = false;


  /// 录音文件路径
  String? audioWavPath;

  Timer? volumeTimer;
  /// 是否录音音量为0
  bool isVolumeZero = false;

  /// 录音异常后是否允许直接继续下一题。
  bool canSkipAfterRecordingIssue = false;

  /// 录音转 wav 的最大等待时间，避免底层任务卡住后界面一直停在 loading。
  static const Duration _convertWavTimeout = Duration(seconds: 5);

  @override
  void initState() {
    super.initState();
    // widget.data = QuizModel.fromJson(test);
    initData();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if(!QuizPlayConfig.of(context).isDemo){
        QuizPermissionUtils.microphone(context).then((e){
          if(!mounted) return;
          stateListener();
          listenerRecord();
          if(e){
            logModel.startTime = DateTime.now();
            logModel.mode = QuizLogMode.similarity;
            startFlow();
          } else {
            _showRecordingIssue(
              "未开启麦克风权限，请先授权后再试",
            );
          }
        });
      }
      
    });
  }

  @override
  void dispose(){
    volumeTimer?.cancel();
    volumeTimer = null;
    audioPlayerEx.dispose();
    unawaited(stemVideoController?.release());
    stateController?.cancel();
    streamSubscription?.cancel();
    waveAmplitudeSubscription?.cancel();
    RecordingServerUtils.instance.stopARecord(isResult: false);
    super.dispose();
  }

  Future<void> initData() async {
    
    if(widget.data == null) return;
    logModel.exerciseId = widget.data?.uid;
    if(mounted) widget.listener?.onStep?.call(logModel);
    quizModelConfig = widget.data?.config ?? QuizModelConfig();
    if(widget.data?.stems == null) return;
    if(widget.data!.stems!.isEmpty) return;
    QuizModelStems? stems = widget.data?.stems?.first;
    if(stems == null) return;
    audio = stems.audioUrl;
    audioFile = stems.audioFileUrl;
    image = stems.imageUrl;
    imageFile = stems.imageFileUrl;
      stemVideo = stems.video;
      stemVideoController = stemVideo?.hasPlayableSource == true ? TipsVideoWidgetController() : null;
    stemContentText = stems.text;
    stemContentPhonetic = stems.altText;
    gloss = stems.gloss;

    if(stemContentText == null) return;
    for(int i = 0; i < stemContentText!.length; i++){
      stemLetterList.add(BreakdownOptionLetterModel(
        letter: stemContentText![i],
        key: GlobalKey(),
      ));
    }

    if(widget.data?.options == null) return;
    if(widget.data!.options!.isEmpty) return;
    List<QuizModelOptions?> options = widget.data?.options ?? [];
    if(options.isEmpty) return;

    for(int i = 0; i < options.length; i++){
      QuizModelOptions? option = options[i];
      if(option == null) continue;
      if(option.text == null) continue;


      BreakdownOptionModel model = BreakdownOptionModel(
        text: option.text!,
        audio: option.audioUrl,
        audioFile: option.audioFileUrl,
        phonetic: option.altText,
        positions: (option.altText??"").isEmpty ? [] : option.positions??[],
      );
      optionList.add(model);
    }

  }

  void stateListener() {
    if (QuizPlayConfig.of(context).isDemo) return;
    bool hideResultAutoEnd = QuizPlayConfig.of(context).oralEvaluationConfig.hideResultAutoEnd; 
    
    stateController = QuizPlayConfig.of(context).stateController?.stream.listen((state) async{
      isPause = state == QuizStateType.pauseAllState;
      if (mounted) setState(() {});
      if (state == QuizStateType.pauseAllState) {
        RecordingServerUtils.instance.stopARecord(isResult: false);
        microphoneController.setType(MicrophoneEnum.disabled);
        await audioPlayerEx.stop();
          await stemVideoController?.stopAndReset();
          _setStemPlaying(false);
        
      } else if (state == QuizStateType.resumeAllState) {
        if(!isShowResult){
          nextOption(isNext: currentOptionIndex == -1);
        }else{
          if(!hideResultAutoEnd){
            microphoneController.setType(MicrophoneEnum.reStart);
          }else{
            microphoneController.setType(MicrophoneEnum.disabled);
          }
        }
        
        
      }
    });
  }

  /// 监听录音结果
  Future<void> listenerRecord() async {
    streamSubscription = RecordingServerUtils.instance.resultStreamController.stream.listen((event) async{
      await recordResultFun(event);
    });
    waveAmplitudeSubscription = RecordingServerUtils.instance.waveAmplitudeStreamController.stream.listen((event) {
      if (event > -60) {
        // 基于iOS Recorder.swift中的实际振幅范围：-160.0dB（安静）到 0.0dB（最大音量）
        // 实际使用时，我们关注的时候是人声范围，大约在 -60dB 到 -10dB 之间
        // 将分贝值限制在 -60 到 0 之间
        double clampedDb = event.clamp(-60.0, 0.0);

        // 将负分贝值映射到0-1的比例（接近0表示声音大，接近-60表示声音小）
        double normalizedRatio = (clampedDb + 60) / 60;

        // 将比例应用到波纹大小计算上
        double spread = 180.wMin + (300.wMin - 180.wMin) * normalizedRatio;

        // 确保spread不小于childSize且不大于spreadSize
        waveAmplitudeSize = spread.clamp(180.wMin, 300.wMin);
      }else{
        waveAmplitudeSize = null;
      }

      checkVolumeZero(event);

      if(mounted) setState(() {});
      
    });
  }

  /// 如果录音的音量为0 那么开始定时器 5秒没有收到音 那么就认为录音失败 就提示用户
  Future<void> checkVolumeZero(double event) async{
    if(event != -160 || isPause){
      isVolumeZero = false;
      volumeTimer?.cancel();
      volumeTimer = null;
      return;
    }
    if(volumeTimer != null) return;
    isVolumeZero = true;
    volumeTimer?.cancel();
    volumeTimer = null;
    volumeTimer = Timer.periodic(const Duration(seconds: 5), (timer) async{
      timer.cancel();
      volumeTimer = null;
      if(mounted) setState(() {});
      await RecordingServerUtils.instance.stopARecord(isResult: false);
      if(isEvalStem){
        _showRecordingIssue("没有检测到声音，请检查麦克风是否可用", canSkip: true);
        return;
      }
        _showRecordingIssue("没有检测到声音，请检查麦克风是否可用");
      await Future.delayed(const Duration(milliseconds: 300));
      _clearRecordingIssue();
      nextOption();
    });
  }

  /// 处理录音的结果
  Future<void> recordResultFun(RecordingServerData event) async {
    if(isVolumeZero) return;
    volumeTimer?.cancel();
    volumeTimer = null;
    if (isPause) return;
    double passScore = QuizPlayConfig.of(context).oralEvaluationConfig.passScore;
    bool isJudgeScore = QuizPlayConfig.of(context).oralEvaluationConfig.isJudgeScore;
    bool hideResultAutoEnd = QuizPlayConfig.of(context).oralEvaluationConfig.hideResultAutoEnd;
    int age = QuizPlayConfig.of(context).oralEvaluationConfig.age;

    audioWavPath = event.wavPath;
    if(!isEvalStem){ // 选项的录音 不走评测 
      microphoneController.setType(MicrophoneEnum.loading);
      RecordingServerUtils.instance.stopARecord(isResult: false);
      await Future.delayed(const Duration(milliseconds: 500));
      microphoneController.setType(MicrophoneEnum.disabled);
      _clearRecordingIssue();
      nextOption();
      return;
    }

    microphoneController.setType(MicrophoneEnum.loading);

    logStep.endTime = DateTime.now();
    
    // WavFileWriter writer = WavFileWriter(File(audioWavPath!), event.sampleRate, event.numChannels, 16);
    // await writer.initialize();
    // await writer.appendAudioData(File(event.pcmPath).readAsBytesSync());
    // writer.close();

    try {
      /// 放大播放音量
      await EvalUtil.convertPcmToWav(
        File(event.pcmPath).readAsBytesSync(),
        event.wavPath,
        event.sampleRate,
        event.numChannels,
        2.5,
      ).timeout(_convertWavTimeout);
    } on TimeoutException catch (e) {
      widget.listener?.onLog?.call("quiz：录音转 wav 超时 $e");
      await _handleStemEvaluationFailed("录音处理超时，请稍后重试");
      return;
    } catch (e) {
      widget.listener?.onLog?.call("quiz：录音转 wav 失败 $e");
      await _handleStemEvaluationFailed("录音处理失败，请稍后重试");
      return;
    }

    try {
      shengTongResponse = await OralEvaluationHttpService.instance.evaluate(
        word: stemContentText??"",
        phonetic: stemContentPhonetic??"",
        audioFilePath: event.wavPath,
        sampleRate: event.sampleRate,
        age: age,
        onLog: widget.listener?.onLog,
      );
    } catch (e) {
      widget.listener?.onLog?.call("quiz：评测请求失败 $e");
      await _handleStemEvaluationFailed("评测失败，请稍后重试");
      return;
    }

    if(shengTongResponse == null || shengTongResponse?.errId != null) {
      await _handleStemEvaluationFailed("评测失败，请稍后重试");
      return;
    }

    _clearRecordingIssue();
    
    logStep.details?.similarity = shengTongResponse!.result?.overall?.toDouble();
    logStep.details?.recordId = shengTongResponse?.recordId;

    if (logStep.startTime != null) {
      logModel.steps.add(logStep.copyWith());
      widget.listener?.onStep?.call(logModel);
    }


    if(passScore <= (shengTongResponse!.result?.overall??0) || !isJudgeScore){
      
      resultTableList = PronunciationBreakdownFun.getTableList(//字母的tpye没有赋值
        shengTongResponse,
        quizModelConfig.breakdownLevel??"",
        passScore,
        optionList,
        stemLetterList,
      );

      /// 评测完成不显示结果自动结束 则评测完成后 1秒后 自动关闭评测
      if(hideResultAutoEnd && isJudgeScore){
        microphoneController.setType(MicrophoneEnum.success);
        await AssetAudioUtils.playBingo();
        await Future.delayed(const Duration(seconds: 1));
        logModel.endTime = DateTime.now();
        widget.listener?.onFinish?.call(logModel);
        return;
      }


      if(resultTableList.isEmpty){
        // 如果为空说明和声通的音标对不上 不显示 结果
        isShowResult = true;
        for(int i = 0; i < optionList.length; i++){
          optionList[i].type = OralEvaluationUtils.getWordJudgmentStr(shengTongResponse!.result?.overall?.toDouble(), passScore);
        }
      }else{
        // 及格 显示结果
        isShowResult = true;
      }
      
      microphoneController.setType(MicrophoneEnum.reStart);
      if (mounted) setState(() {});

      logModel.endTime = DateTime.now();
      if(mounted) widget.listener?.onLogMidwayReport?.call(logModel);
      return;
    }

    microphoneController.setType(MicrophoneEnum.disabled);
    isShakeStem = true;
    if (mounted) setState(() {});

    await AssetAudioUtils.playErr();

    isShakeStem = false;
    if (mounted) setState(() {});
    
    errorCount ++;
    bool isContinue = await widget.listener?.onErrorCount?.call(errorCount) ?? true;
    if(!isContinue) return;

    nextOption(isNext: false);
  }

  /// 开始流程
  Future<void> startFlow() async {
    _clearRecordingIssue();
    await Future.delayed(const Duration(milliseconds: 800));
    if(isPause) return;
    if(optionList.isNotEmpty){
      await playStemAudio();
      await Future.delayed(const Duration(milliseconds: 200));
      if(isPause) return;
    }

    if(mounted) setState(() {});
    if(isPause) return;

    nextOption();
  }


  Future<void> nextOption({bool isNext = true, bool isDelayed = true}) async{
    if(isDelayed) await Future.delayed(const Duration(milliseconds: 500));
    microphoneController.setType(MicrophoneEnum.disabled);
    _clearRecordingIssue();
    if(isPause) return;
    if(currentOptionIndex >= optionList.length - 1) {
      isEvalStem = true;
      if(mounted) setState(() {});
      await playStemAudio();
      
      // 选项评测完毕
      if(mounted) setState(() {});
      if(mounted){
        RecordingServerUtils.instance.startRecord(
          context: context,
          timerSeconds: 5,
          onStart: (String pcmPath, String wavPath, int sampleRate, int channels) {
            widget.listener?.onLog?.call("quiz： 评测---- 开始录音");
            microphoneController.setType(MicrophoneEnum.recording);
            logStep = QuizLogStepModel(
              startTime: DateTime.now(),
              mode: QuizLogMode.similarity,
              trigger: QuizLogTrigger.voice,
              details: QuizLogStepDetails(
                target: stemContentText,
              ),
            ); 
          },
          onFailed: (data) {
            _handleRecordStartFailed(data, isStemRecord: true);
          },
        );
      }
      
      return;
    }
    if(isNext) {
      currentOptionIndex ++;
    }
    if(mounted) setState(() {});

    if(!mounted) return;

    if((optionList[currentOptionIndex].phonetic??"").isEmpty){
      nextOption(isDelayed: false);
      return;
    }

    await playOptionAudio(optionList[currentOptionIndex]);

    if(mounted){
      RecordingServerUtils.instance.startRecord(
        context: context,
        onStart: (String pcmPath, String wavPath, int sampleRate, int channels) {
          microphoneController.setType(MicrophoneEnum.recording);
        },
        onFailed: (data) {
          _handleRecordStartFailed(data, isStemRecord: false);
        },
      );
    }
  }


  Future<void> playStemAudio() async{
    if(!quizModelConfig.isStemAudioPermitted){
      return;
    }
    
      await audioPlayerEx.stop();
      await stemVideoController?.stopAndReset();
      _setStemPlaying(true);
    if(mounted){
      try {
        await audioPlayerEx.playFileOrNetSync(
          url: audio,
          filePath: audioFile,
          playbackRate: QuizPlayConfig.of(context).playSpeed,
        );
      } catch (_) {}
    }
    

      _setStemPlaying(false);
  }

  Future<void> playOptionAudio(BreakdownOptionModel data) async{
    if(QuizPlayConfig.of(context).isDemo) return;
      _setStemPlaying(false);
    try {
      await audioPlayerEx.playFileOrNetSync(
        url: data.audio,
        filePath: data.audioFile,
        playbackRate: QuizPlayConfig.of(context).playSpeed,
      );
    } catch (_) {}
  }
  

  /// 回放录音
  Future<void> playReplayRecording() async{
    if(audioWavPath == null) return;
    _setStemPlaying(false);
    await audioPlayerEx.setPlaybackRate(1.0);
    try {
      await audioPlayerEx.playFileOrNetSync(
        url: shengTongResponse?.audioUrl,
        filePath: audioWavPath!,
      );
    } catch (_) {}
  }

  /// 播放正确选项声音
  Future<void> playCorrectOptionAudio(PronunciationBreakdownResultTableModel data) async{
    _setStemPlaying(false);
    await audioPlayerEx.setPlaybackRate(1.0);
    audioPlayerEx.playFileOrNetSync(
      url: data.sysAudioUrl,
      filePath: data.sysAudioFilePath,
    ).catchError((_){});
  }

  /// 播放用户选项声音
  Future<void> playUserOptionAudio(PronunciationBreakdownResultTableModel data) async{

    if(data.start == null || data.end == null) return;
    if(data.start == 0 && data.end == 0) return;
    if(audioWavPath == null) return;

    _setStemPlaying(false);
    await audioPlayerEx.setPlaybackRate(1.0);
    audioPlayerEx.playSegment(
      source: DeviceFileSource(audioWavPath!),
      startTime: Duration(milliseconds: (data.start??0) * 10),
      endTime: Duration(milliseconds: (data.end??0) * 10),
    ).catchError((_){});
  }

  /// 重置所有状态 再来一遍
  void resetAllState(){
    volumeTimer?.cancel();
    volumeTimer = null;
    isVolumeZero = false;
    isShowResult = false;
    isEvalStem = false;
    currentOptionIndex = -1;
    canSkipAfterRecordingIssue = false;
    resultTableList.clear();
    shengTongResponse = null;
    audioWavPath = null;
      _setStemPlaying(false);
    isShakeStem = false;
    microphoneController.setType(MicrophoneEnum.disabled);
      unawaited(stemVideoController?.stopAndReset());
    for(var item in optionList){
      item.type = "";
    }
    if (mounted) setState(() {});
    logStep = QuizLogStepModel();
    logModel = QuizLogModel();
    logModel.startTime = DateTime.now();
    logModel.mode = QuizLogMode.similarity;
    if(mounted) widget.listener?.onStep?.call(logModel);
    startFlow();
  }
  

  @override
  Widget build(BuildContext context) {
    double resultWidth = 715.wMin + 68.wMin + MediaQuery.of(context).padding.right;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: LayoutBuilder(
        builder: (context, constraints) {
          double height = constraints.maxHeight;
          return Stack(
            alignment: Alignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                padding: EdgeInsets.only(right: isShowResult ? resultWidth : 0),
                child: _buildBodyWidget(),
              ),
              AnimatedPositioned(
                duration: const Duration(milliseconds: 300),
                right: isShowResult ? 0 : -resultWidth,
                height: height,
                child: AnimatedOpacity(
                  opacity: isShowResult ? 1 : 0,
                  duration: const Duration(milliseconds: 300),
                  child: Container(
                    padding: EdgeInsets.only(right: 68.wMin, top: 20.wMin),
                    child: PronunciationBreakdownResultWidget(
                      totalScore: shengTongResponse?.result?.overall??0,
                      tableList: resultTableList,
                      testType: widget.data?.type,
                      onPlayAudio: () async{
                        await playReplayRecording();
                      },
                      onTapTableItem: (colum, row, data) {
                        if(row == 0){
                          playCorrectOptionAudio(data);
                        }else if(row == 1){
                          playUserOptionAudio(data);
                        }
                      },
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: _buildFlotButtonWidget(),
    );
  }

  Widget _buildFlotButtonWidget(){
    if(!isShowResult && !canSkipAfterRecordingIssue) return const SizedBox();
    return QuizNextButtonWidget(
      testId: '${widget.data?.type ?? 'unknown'}_next_button',
      testLabel: '下一题',
      onTap: () {
        logModel.endTime = DateTime.now();
        logModel.isReport = false;
        widget.listener?.onFinish?.call(logModel);
      },
    );

    
  }

  Widget _buildBodyWidget(){
    return SizedBox(
      width: double.infinity,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _buildBodyStemWidget(),
          _buildBodyStemContainerWidget(),

          MicrophoneWidget(
            controller: microphoneController,
            spread: waveAmplitudeSize,
            mainBoxSize: 280.wMin,
            iconSize: 180.wMin,
            recordTestId: '${widget.data?.type ?? 'unknown'}_record_button',
            recordTestLabel: stemContentText ?? "",
            restartTestId: '${widget.data?.type ?? 'unknown'}_record_button_${1}',
            restartTestLabel: '重新录音',
            onTapRecord: () {
              volumeTimer?.cancel();
              volumeTimer = null;
              isVolumeZero = false;
              _clearRecordingIssue();
              RecordingServerUtils.instance.stopARecord();
              widget.listener?.onLog?.call("quiz： 评测---- 停止录音");
            },
            onTapReStart: () {
              resetAllState();
            },
          ),
        ],
      ),
    );
  }

  /// 记录当前录音异常，并根据场景决定是否允许直接下一题。
  void _showRecordingIssue(String message, {bool canSkip = false}) {
    widget.listener?.onLog?.call("quiz：录音异常 $message");
    canSkipAfterRecordingIssue = canSkip;
    microphoneController.setType(MicrophoneEnum.reStart);
    if (mounted) setState(() {});
    ToastUtils.showToast(message);
  }

  /// 清空录音异常提示，恢复正常题目态。
  void _clearRecordingIssue() {
    if (!canSkipAfterRecordingIssue) return;
    canSkipAfterRecordingIssue = false;
    if (mounted) setState(() {});
  }

  /// 处理录音启动失败，避免界面停在不可操作状态。
  Future<void> _handleRecordStartFailed(
    RecordingStartFailedData data, {
    required bool isStemRecord,
  }) async {
    await RecordingServerUtils.instance.stopARecord(isResult: false);
    if(isPause) return;
    if(data.type == RecordingStartFailedType.permissionDenied){
      _showRecordingIssue(data.message);
      return;
    }
    if(isStemRecord){
      _showRecordingIssue(data.message, canSkip: true);
      return;
    }
    _showRecordingIssue(data.message);
    await Future.delayed(const Duration(milliseconds: 300));
    _clearRecordingIssue();
    nextOption();
  }

  /// 处理整词评测失败，避免重复回到整词录音形成死循环。
  Future<void> _handleStemEvaluationFailed(String message) async {
    microphoneController.setType(MicrophoneEnum.reStart);
    await RecordingServerUtils.instance.stopARecord(isResult: false);
    _showRecordingIssue(message, canSkip: true);
  }

  Widget _buildBodyStemContainerWidget(){
    final quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
      final bool isPhoneme =
          QuizModelConfigBreakdownLevelEnum.phoneme == quizModelConfig.breakdownLevel;
      final bool showStemReplayButton = isShowResult &&
          quizModelConfig.isStemAudioPermitted &&
          ((audio?.trim().isNotEmpty ?? false) || (audioFile?.trim().isNotEmpty ?? false));
      final double actionButtonSize = 64.wMin;
      final double actionSlotWidth = actionButtonSize + 16.wMin;

    bool optionListHasPhonetic = optionList.any((element) => element.phonetic != null);
  
    // stemContentText

    return ErrShakeWidget(
      shake: isShakeStem,
      shakeOffset: 5,
      scaleOneTime: false,
      shakeCount: 3,
      showAnimation: true,
      shakeDuration: const Duration(milliseconds: 300),
      scale: false,
      child: Column(
        children: [
          // 音节划分
            Padding(
              padding: EdgeInsets.only(top: isPhoneme ? 0 : 16.wMin),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(width: actionSlotWidth),
                  if (!isPhoneme)
                    Row(
                      spacing: 16.wMin,
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: _buildSyllableWidgetsWithHyphens(),
                    )
                  else
                    CustomPaint(
                      painter: DecodingGradingPainter(
                        strokeWidth: 5.wMin,
                        curveRadius: 25.wMin,
                        letterBottomHeight: 12.wMin,
                        color: quizPlayStyle.cTextBrand,
                        models: List.generate(stemLetterList.length, (index){
                          return DecodingGradingLetterModel(
                            letter: stemLetterList[index].letter,
                            key: stemLetterList[index].key,
                          );
                        }),
                        positions: List.generate(optionList.length, (index) {
                          return optionList[index].positions;
                        }),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(stemLetterList.length, (index){
                          return _buildBodyStemContainerItemWidget(stemLetterList[index], index);
                        }),
                      ),
                    ),
                  SizedBox(
                    width: actionSlotWidth,
                    child: Visibility(
                      visible: showStemReplayButton,
                      maintainState: true,
                      maintainAnimation: true,
                      maintainSize: true,
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: Padding(
                          padding: EdgeInsets.only(left: 16.wMin),
                          child: PlayIconButton(
                            size: actionButtonSize,
                            playing: stemPlaying,
                            testId: '${widget.data?.type ?? 'unknown'}_play_audio_button',
                            testLabel: stemContentText ?? "",
                            onTap: () {
                              if(isPause) return;
                              playStemAudio();
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
          ),
          SizedBox(height: 16.wMin),

          Text.rich(TextSpan(
            style: TextStyle(
              fontSize: 42.wMin,
              color: isEvalStem && !isShowResult ? quizPlayStyle.cTextBrand : quizPlayStyle.cTextPrimary,
              fontWeight: FontWeight.w400,
              fontFamily: quizPlayStyle.fontPhonetic,
            ),
            children: [
              TextSpan(text: optionListHasPhonetic ? "/ " : ""),
              ...List.generate(optionList.length, (index){
                Color textColor = quizPlayStyle.cTextPrimary;

                if(isShowResult){
                  if(optionList[index].type == OralEvaluationResultPronunciationEnum.miss){
                    textColor = quizPlayStyle.cFeedbackErrorText;
                  }else if(optionList[index].type == OralEvaluationResultPronunciationEnum.correct){
                    textColor = quizPlayStyle.cFeedbackSuccessText;
                  }else if(optionList[index].type == OralEvaluationResultPronunciationEnum.confuse){
                    textColor = quizPlayStyle.cFeedbackWarningText;
                  }
                } else if(isEvalStem){
                  textColor = quizPlayStyle.cTextBrand;
                }else if(currentOptionIndex == index && !isEvalStem){
                  textColor = quizPlayStyle.cTextBrand;
                }

                return TextSpan(
                  text: optionList[index].phonetic,
                  style: TextStyle(
                    fontSize: 42.wMin,
                    color: textColor,
                    fontWeight: FontWeight.w400,
                    fontFamily: quizPlayStyle.fontPhonetic,
                  ),
                );
              }),
              TextSpan(text: optionListHasPhonetic ? " /" : ""),
            ],
          )),
        
        
        ],
      ),
    );
  }

  /// 构建包含连字符的音节 widget 列表
  List<Widget> _buildSyllableWidgetsWithHyphens() {
    final quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
    List<Widget> widgets = [];
    
    for (int index = 0; index < optionList.length; index++) {
      // 添加音节 widget
      widgets.add(_buildBodyStemContainerSItemWidget(optionList[index], index));
      
      // 检查当前 option 和下一个 option 之间是否有连字符
      if (index < optionList.length - 1 && stemContentText != null) {
        final currentPositions = optionList[index].positions;
        final nextPositions = optionList[index + 1].positions;
        
        if (currentPositions.isNotEmpty && nextPositions.isNotEmpty) {
          final currentEnd = currentPositions.last ?? 0;
          final nextStart = nextPositions.first ?? 0;
          
          // 如果有间隙，检查间隙中的字符
          for (int pos = currentEnd + 1; pos < nextStart; pos++) {
            if (pos < stemContentText!.length) {
              final char = stemContentText![pos];
              if (char == '-') {
                widgets.add(
                  Text(
                    '-',
                    style: TextStyle(
                      fontSize: 80.wMin * quizPlayStyle.fontSizeMultiple,
                      color: quizPlayStyle.cTextPrimary,
                      fontWeight: FontWeight.w600,
                      fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
                    ),
                  ),
                );
              }
            }
          }
        }
      }
    }
    
    return widgets;
  }


  /// 音节划分item
  Widget _buildBodyStemContainerSItemWidget(BreakdownOptionModel data, int index){
    final quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;

    Color bgColor = quizPlayStyle.cBgTertiary;
    if(isShowResult){
      if(data.type == OralEvaluationResultPronunciationEnum.miss){
        bgColor = quizPlayStyle.cFeedbackErrorBackground;
      }else if(data.type == OralEvaluationResultPronunciationEnum.correct){
        bgColor = quizPlayStyle.cFeedbackSuccessBackground;
      }else if(data.type == OralEvaluationResultPronunciationEnum.confuse){
        bgColor = quizPlayStyle.cFeedbackWarningBackground;
      }
    }else{
      if(currentOptionIndex == index || isEvalStem){
        bgColor = quizPlayStyle.cTextBrand.withValues(alpha: 0.8);
      }else{
        bgColor = quizPlayStyle.cBgTertiary;
      }
    }

    return TapScaleWidget(
      onTap: () {
        if(!isShowResult) return;
        playOptionAudio(data);
      },
      testId: '${widget.data?.type ?? 'unknown'}_word_chip_$index',
      testLabel: data.text,
      scale: 1.01,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 10.wMin),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12.wMin),
          color: bgColor,
        ),
        child: AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 200),
          style: TextStyle(
            fontSize: 80.wMin * quizPlayStyle.fontSizeMultiple,
            color: quizPlayStyle.cTextPrimary,
            fontWeight: FontWeight.w600,
            fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
            height: 1.25,
          ),
          child: Text(data.text),
        ),
      ),
    );
  }

  Widget _buildBodyStemContainerItemWidget(BreakdownOptionLetterModel data, int index){
    final quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;

    Color textColor = quizPlayStyle.cTextPrimary;

    if(currentOptionIndex != -1){
      List<int?> positions = optionList[currentOptionIndex].positions;
      
      if(isShowResult){
        if(data.type == OralEvaluationResultPronunciationEnum.miss){
          textColor = quizPlayStyle.cFeedbackErrorText;
        }else if(data.type == OralEvaluationResultPronunciationEnum.correct){
          textColor = quizPlayStyle.cFeedbackSuccessText;
        }else if(data.type == OralEvaluationResultPronunciationEnum.confuse){
          textColor = quizPlayStyle.cFeedbackWarningText;
        }
      }else if(isEvalStem){
        textColor = quizPlayStyle.cTextBrand;
      }else if(!isEvalStem && positions.contains(index)){
        textColor = quizPlayStyle.cTextBrand;
      }
      
    }

    return Container(
      key: data.key,
      padding: EdgeInsets.symmetric(horizontal: 2.wMin),
      child: AnimatedDefaultTextStyle(
        duration: const Duration(milliseconds: 200),
        style: TextStyle(
          fontSize: 80.wMin * quizPlayStyle.fontSizeMultiple,
          color: textColor,
          fontWeight: FontWeight.w600,
          fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
          height: 1.25,
        ),
        child: Text(data.letter),
      ),
    );
  }

  Widget _buildBodyStemWidget(){
    if(quizModelConfig.isImageText){
      return _buildBodyStenImageWidget();
    }else if(quizModelConfig.stemIsImage){
      return _buildBodyStenImageWidget();
    }else if(quizModelConfig.stemIsText){
      return _buildStemPlayIconWidget();
    }
    return _buildBodyStenImageWidget();
  }

  bool get _showStemVideoInResultStage {
    if(!isShowResult) return false;
    return stemVideo?.hasPlayableSource == true;
  }

  bool get _hasStemVideoSource {
    return stemVideo?.hasPlayableSource == true;
  }

  void _setStemPlaying(bool value) {
    if (stemPlaying == value) return;
    stemPlaying = value;
    if (mounted) setState(() {});
  }

  Widget _buildBodyStenImageWidget(){
    if(_hasStemVideoSource){
      final String posterPath = (image?.trim().isNotEmpty ?? false) ? image!.trim() : "";
      final bool playable = _showStemVideoInResultStage;
      return TipsVideoWidget(
        width: 450.wMin,
        height: 450.wMin,
        posterPath: posterPath,
        videoPath: stemVideo?.videoFileUrl ?? stemVideo?.videoUrl ?? "",
        autoPlayMuted: stemVideo?.isMute ?? false,
        glossList: gloss,
        controller: stemVideoController,
        hideCenterPlayButtonUntilFirstPlay: false,
        enableInternalTapToPlay: playable,
        showCenterPlayButton: playable,
        showExpandButton: playable,
        startSeconds: stemVideo?.startSeconds,
        endSeconds: stemVideo?.endSeconds,
        lines: stemVideo?.lines,
        ass: stemVideo?.ass,
        translateAss: stemVideo?.chineseTranslateAss,
        onWillPlay: () async{
          await audioPlayerEx.stop();
        },
        onPlayingChanged: (playing) {
          _setStemPlaying(playing);
        },
      );
    }
    return TipsImageWidget(
      width: 450.wMin,
      height: 450.wMin,
      path: image??"",
      filePath: imageFile,
      showTrumpet: false,
      playing: stemPlaying,
      glossList: gloss,
      testId: '${widget.data?.type ?? 'unknown'}_word_chip',
      testLabel: stemContentText ?? "",
      onTap: () {
        if(!isShowResult) return;
        playStemAudio();
      },
    ); 
  }

  Widget _buildStemPlayIconWidget(){
    return PlayIconButton(
      playing: stemPlaying,
      testId: '${widget.data?.type ?? 'unknown'}_word_chip',
      testLabel: stemContentText ?? "",
      onTap: () {
        if(!isShowResult) return;
        playStemAudio();
      },
    );
  }


}

class BreakdownOptionModel{
  String text;
  String? audio;
  String? audioFile;

  /// 音标
  String? phonetic;

  /// 是否正在播放
  bool isPlaying = false;

  /// 位置
  List<int?> positions;

  /// [PronunciationBreakdownResultEnum]
  String type = "";

  BreakdownOptionModel({
    required this.text,
    required this.positions,
    this.audio,
    this.audioFile,
    this.phonetic,
  });
}

class BreakdownOptionLetterModel{
  String letter;
  GlobalKey key;
  /// [PronunciationBreakdownResultEnum]
  String type = "";

  BreakdownOptionLetterModel({
    required this.letter,
    required this.key,
  });
}
