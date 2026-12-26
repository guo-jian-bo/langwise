import 'dart:async';
import 'dart:io';

import 'package:audio_player_ex/audio_player_ex.dart';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:common_utils/common_utils.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/material.dart';
import 'package:quiz_play/component/errShakeWidget.dart';
import 'package:quiz_play/component/play_icon_button.dart';
import 'package:quiz_play/component/play_text_widget.dart';
import 'package:quiz_play/quiz_play.dart';
import 'package:quiz_play/utils/animation_utils.dart';
import 'package:ui_essentials/ui_essentials.dart';

import '../component/successful_pairing_widget.dart';
import '../models/quiz_operation_steps_model.dart';
import '../models/quiz_play_style.dart';
import '../utils/config.dart';
import '../utils/input_filter_utils.dart';
import '../utils/karaoke_subtitles_utils.dart';
import '../utils/keyboard_utils.dart';
import '../utils/singleton_play_file_or_net.dart';
import '../utils/utils.dart';



Map<String, dynamic> test = {
        "uid": 409242,
        "type": "CONTRAST_CLOZE",
        "purpose": "LEARN",
        "contentList": [
          {
            "uid": 154702,
            "type": "EN_SENTENCE",
            "semanticId": 731876
          },
          {
            "uid": 154699,
            "type": "EN_SENTENCE",
            "semanticId": 731873
          },
          {
            "uid": 107000,
            "type": "EN_WORD",
            "semanticId": 668321
          },
          {
            "uid": 130027,
            "type": "EN_WORD",
            "semanticId": 729860
          }
        ],
        "stems": [
          {
            "text": "I go to school {{1}} foot.",
            "textAss": "Dialogue: 0,0:00:00.00,0:00:01.53,Default,,0,0,0,,{\\k31}I {\\k21}go {\\k9}to {\\k38}school {\\k17}on {\\k37}foot.",
            "gloss": [
              {
                "lang": "zh",
                "text": "我步行去上学。"
              }
            ],
            "audioUrl": "https://track.timelywise.cn/knowledge/speech/AEDD5FAE8385C84792BEA5B72F074850.mp3?auth_key=1780853974-r5cwthg4dsw7-0-74c5ae5116ee9d8aade62040e28f0533",
            "styleId": 10,
            "imageUrl": "https://img.timelywise.cn/knowledge/semantic/53283327642080DFA224AE030ADDAAC8.webp?auth_key=1780853974-kprf33yb6ux0-0-9a6fb4c195e55988c00279f8fb635540",
            "imageKey": "knowledge/semantic/53283327642080DFA224AE030ADDAAC8.webp",
            "imageMd5": "53283327642080DFA224AE030ADDAAC8",
            "video": {
              "styleId": 10,
              "videoId": 1827515,
              "videoUrl": "https://video.timelywise.cn/video/generated/AF60AA00CDB41551D38DBCAB61C415CE.mp4?auth_key=1780853974-e2u3rhd3teyc-0-78a3969381f86f672b537f3a1e6d3246",
              "videoKey": "video/generated/AF60AA00CDB41551D38DBCAB61C415CE.mp4",
              "duration": 5.16,
              "startSeconds": 0,
              "endSeconds": 2.58,
              "md5": "AF60AA00CDB41551D38DBCAB61C415CE",
              "isMute": false,
              "firstFrameUrl": "https://img.timelywise.cn/knowledge/semantic/53283327642080DFA224AE030ADDAAC8.webp?auth_key=1780853974-kprf33yb6ux0-0-9a6fb4c195e55988c00279f8fb635540",
              "firstFrameKey": "knowledge/semantic/53283327642080DFA224AE030ADDAAC8.webp",
              "firstFrameMd5": "53283327642080DFA224AE030ADDAAC8",
              "ass": "Dialogue: 0,0:00:00.00,0:00:01.66,Default,,0,0,0,,{\\k71}I{\\k26}walk{\\k11}to{\\k57}school!",
              "translateAss": [
                {
                  "lang": "zh",
                  "text": "Dialogue: 0,0:00:00.00,0:00:01.66,Default,,0,0,0,,我走路上学！"
                }
              ]
            }
          },
          {
            "text": "I go to school {{2}} bus.",
            "textAss": "Dialogue: 0,0:00:00.00,0:00:01.95,Default,,0,0,0,,{\\k46}I {\\k20}go {\\k11}to {\\k37}school {\\k18}by {\\k63}bus.",
            "gloss": [
              {
                "lang": "zh",
                "text": "我乘公共汽车去上学。"
              }
            ],
            "audioUrl": "https://track.timelywise.cn/knowledge/speech/2AA78760B4E1683FA8B971004FA89804.mp3?auth_key=1780853974-pusrew8r6qd6-0-ff128f5fcb004badc6912ff8d918d809",
            "styleId": 10,
            "imageUrl": "https://img.timelywise.cn/knowledge/semantic/602D52B1D632D0591A570378C9502586.webp?auth_key=1780853974-pmumbkb62n1c-0-35dc16a9decad84ca78d4e64d474759c",
            "imageKey": "knowledge/semantic/602D52B1D632D0591A570378C9502586.webp",
            "imageMd5": "602D52B1D632D0591A570378C9502586",
            "video": {
              "styleId": 10,
              "videoId": 1786080,
              "videoUrl": "https://video.timelywise.cn/video/generated/F8954289F94741E5AE4FB2322FE2829A.mp4?auth_key=1780853974-el7vdygmje90-0-a8a749cb987f5a4f49454c5ce9d6566d",
              "videoKey": "video/generated/F8954289F94741E5AE4FB2322FE2829A.mp4",
              "duration": 5.16,
              "startSeconds": 0,
              "endSeconds": 3.12,
              "md5": "F8954289F94741E5AE4FB2322FE2829A",
              "isMute": false,
              "firstFrameUrl": "https://img.timelywise.cn/knowledge/semantic/602D52B1D632D0591A570378C9502586.webp?auth_key=1780853974-pmumbkb62n1c-0-35dc16a9decad84ca78d4e64d474759c",
              "firstFrameKey": "knowledge/semantic/602D52B1D632D0591A570378C9502586.webp",
              "firstFrameMd5": "602D52B1D632D0591A570378C9502586",
              "ass": "Dialogue: 0,0:00:00.00,0:00:00.64,Default,,0,0,0,,{\\k23}Good{\\k41}morning!\nDialogue: 0,0:00:00.74,0:00:01.31,Default,,0,0,0,,{\\k20}Hop{\\k37}on!\nDialogue: 0,0:00:01.57,0:00:02.67,Default,,0,0,0,,{\\k22}Have{\\k6}a{\\k33}great{\\k49}day!",
              "translateAss": [
                {
                  "lang": "zh",
                  "text": "Dialogue: 0,0:00:00.00,0:00:00.64,Default,,0,0,0,,早上好！\nDialogue: 0,0:00:00.74,0:00:01.31,Default,,0,0,0,,快上来吧！\nDialogue: 0,0:00:01.57,0:00:02.67,Default,,0,0,0,,祝你今天过得愉快！"
                }
              ]
            }
          }
        ],
        "options": [
          {
            "text": "on",
            "audioUrl": "https://track.timelywise.cn/knowledge/speech/065641D27B1C967767B52E125AD616DE.mp3?auth_key=1780853974-s6vszm03dnuv-0-75f44a9204a374ee242b5ef507e271c7",
            "imageUrl": "https://img.timelywise.cn/knowledge/semantic/8B89E3EFDDCE6416D6FE82B96181D9F4.webp?auth_key=1780853974-87pqt7u0j3ne-0-da90475a30dca63aafc4260bde41bfb8",
            "imageKey": "knowledge/semantic/8B89E3EFDDCE6416D6FE82B96181D9F4.webp",
            "imageMd5": "8B89E3EFDDCE6416D6FE82B96181D9F4",
            "video": {
              "styleId": 10,
              "videoId": 1826675,
              "videoUrl": "https://video.timelywise.cn/video/generated/B1EB5786916B37BF0247DA6505ABCD4E.mp4?auth_key=1780853974-sl7cra8stf8t-0-cf34cab0a48ccab29fb2a15d1b3d2d24",
              "videoKey": "video/generated/B1EB5786916B37BF0247DA6505ABCD4E.mp4",
              "duration": 2.92,
              "startSeconds": 0,
              "endSeconds": 2.34,
              "md5": "B1EB5786916B37BF0247DA6505ABCD4E",
              "isMute": false,
              "firstFrameUrl": "https://img.timelywise.cn/knowledge/semantic/8B89E3EFDDCE6416D6FE82B96181D9F4.webp?auth_key=1780853974-87pqt7u0j3ne-0-da90475a30dca63aafc4260bde41bfb8",
              "firstFrameKey": "knowledge/semantic/8B89E3EFDDCE6416D6FE82B96181D9F4.webp",
              "firstFrameMd5": "8B89E3EFDDCE6416D6FE82B96181D9F4",
              "ass": "Dialogue: 0,0:00:00.88,0:00:02.37,Default,,0,0,0,,{\\k10}The{\\k48}apple{\\k17}is{\\k9}on{\\k6}the{\\k56}table.",
              "translateAss": [
                {
                  "lang": "zh",
                  "text": "Dialogue: 0,0:00:00.88,0:00:02.37,Default,,0,0,0,,苹果放在桌子上。"
                }
              ]
            },
            "positions": [
              1
            ]
          },
          {
            "text": "by",
            "audioUrl": "https://track.timelywise.cn/knowledge/speech/D2FEF3D3C5C6799E01FC9884D79A30D7.mp3?auth_key=1780853974-h1pncgm0qpkv-0-15dc24289ef0db42c0e26a40f7073ce4",
            "imageUrl": "https://img.timelywise.cn/knowledge/semantic/E3CB9A407B31544A240E8BB0451603AE.webp?auth_key=1780853974-xx4jvkcjd24g-0-907d9574c6b0c01a5b6c82a5c18d91e8",
            "imageKey": "knowledge/semantic/E3CB9A407B31544A240E8BB0451603AE.webp",
            "imageMd5": "E3CB9A407B31544A240E8BB0451603AE",
            "video": {
              "styleId": 10,
              "videoId": 1932782,
              "videoUrl": "https://video.timelywise.cn/video/generated/9950036A2020C1185E579B07B502F364.mp4?auth_key=1780853974-pvlbyg1b7cn5-0-a712b2c2adcc45eab8fb4ae3c6d29e69",
              "videoKey": "video/generated/9950036A2020C1185E579B07B502F364.mp4",
              "duration": 2.92,
              "startSeconds": 0,
              "endSeconds": 2.92,
              "md5": "9950036A2020C1185E579B07B502F364",
              "isMute": false,
              "firstFrameUrl": "https://img.timelywise.cn/knowledge/semantic/E3CB9A407B31544A240E8BB0451603AE.webp?auth_key=1780853974-xx4jvkcjd24g-0-907d9574c6b0c01a5b6c82a5c18d91e8",
              "firstFrameKey": "knowledge/semantic/E3CB9A407B31544A240E8BB0451603AE.webp",
              "firstFrameMd5": "E3CB9A407B31544A240E8BB0451603AE"
            },
            "positions": [
              2
            ]
          }
        ],
        "config": {
          "uid": 1308,
          "stemDisplay": "IMAGE_TEXT",
          "optionDisplay": "TEXT",
          "preTeaching": null,
          "stemAudio": true,
          "optionAudio": true,
          "questionAudio": null,
          "inputMode": "CHOICE",
          "highlight": null,
          "followSentence": null,
          "breakdownLevel": null,
          "optionCount": null,
          "errorCount": null
        },
        "guide": [
          {
            "lang": "en",
            "text": "Look at the differences between the pictures and sentences, then choose the correct word to fill in the blanks. You can tap to listen to the sentences."
          },
          {
            "lang": "zh",
            "text": "观察图片和句子的不同，选择正确的词填空。可点击听句子发音。"
          }
        ],
        "estimatedTime": 7,
        "access": "NORMAL"
      };


class SituationalDialogue extends StatefulWidget {
  final QuizModel? data;
  final QuizPlayListener? listener;
  /// 句子补完
  const SituationalDialogue({super.key, this.data, this.listener});

  @override
  State<StatefulWidget> createState() => _SituationalDialogueState();
}

class _SituationalDialogueState extends State<SituationalDialogue> with TickerProviderStateMixin, WidgetsBindingObserver{
  /// 日志
  QuizLogModel logModel = QuizLogModel();
  QuizLogStepModel logStep = QuizLogStepModel();
  /// 错误次数
  int errorCount = 0;
  
  /// 虚线框初始默认大小
  Size boxDefaultSize = Size(75.wMin, 60.wMin);

  TextStyle textStyle = TextStyle(
    fontSize: 56.wMin,
    color: Colors.white,
    fontWeight: FontWeight.w700,
  );

  final EdgeInsets optionPadding = EdgeInsets.symmetric(horizontal: 14.wMin);

  QuizModelConfig quizModelConfig = QuizModelConfig();
  List<_SituationalDialogueData> dataList = [];
  

  List<_SituationalDialogueOptionData> optionList = [];

  /// 当前执行到的小题
  int questionIndex = 0;

  /// 当前执行到的行数下标
  int fillInIndex1 = 0;
  /// 当前执行到的空格下标
  int fillInIndex2 = 0;

  /// 蓝色框位置
  Offset flotBoxOffset = Offset.zero;

  GlobalKey mainGlobalKey = GlobalKey();


  bool isRead = false;

  bool allFinish = false;

  /// 正在执行动画 不允许选择
  bool executeAnimation = false;

  /// 显示成功动画
  bool showSuccessAnimation = false;

  /// 悬浮蓝色虚线框的大小
  Size flotBoxSize = Size(75.wMin, 50.wMin);

  /// 0=正确 1=错误
  int correctError = -1;

  GlobalKey mainAllKey = GlobalKey();

  Size mainAllSize = Size.zero;

  StreamSubscription<QuizStateType>? stateController;

  AudioPlayerEx audioPlayerEx = AudioPlayerEx(businessKey: QuizAudioErrorMonitor.instance.businessKey);

  _SituationalDialogueData? playStemData;

  /// 选项是否读完
  bool isReadOption = true;

  /// 是否暂停
  bool isPause = false;

  bool resultFlag = false;

  @override
  void initState() {
    super.initState();
    // widget.data = QuizModel.fromJson(test);
    WidgetsBinding.instance.addObserver(this);
    if(widget.data != null){
      logModel.exerciseId = widget.data!.uid;
      WidgetsBinding.instance.addPostFrameCallback((_) async{
        stateListener();
        setParamData();
        await _preloadStemVideos();
        if(mounted) setState(() {});
        RenderBox? box = mainAllKey.currentContext?.findRenderObject() as RenderBox?;
        if(box == null) return;
        mainAllSize = box.size;

        WidgetsBinding.instance.addPostFrameCallback((_) async{
          await _preloadStemVideos();
          KeyboardUtils.showKeyboard();
          getInitRowsData();
          if(mounted) setState(() {});
          getNextIndex();
          if(mounted) setState(() {});
          getInitFlotBoxOffset();
          initAudio();
          await Future.delayed(const Duration(milliseconds: 500));
          initPlayNetStemAudio();

          logModel.startTime = DateTime.now();
          if(mounted) widget.listener?.onStep?.call(logModel);
        });
       
      });
    }
  }

  Future<void> _preloadStemVideos() async{
    if(!quizModelConfig.stemIsVideo) return;
    for(final data in dataList){
      final controller = data.videoController;
      final url = data.video?.videoFileUrl?.trim() ?? data.video?.videoUrl?.trim();
      if(controller == null || url == null || url.isEmpty) continue;
      try {
        await controller.preload();
      } catch (_) {
        // ignore preload errors
      }
    }
  }

  @override
  void dispose() {
    stateController?.cancel();
    audioPlayerEx.dispose();
    for (final item in dataList) {
      unawaited(item.videoController?.release());
    }
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void initAudio(){
    if(!mounted) return;
    if(QuizPlayConfig.of(context).isDemo) return;
    // if(quizModelConfig.stemIsVideo) return;
    
    audioPlayerEx.onPositionChanged.listen((duration) {
      if(audioPlayerEx.isPlaying){
        _updateStemHighlight(duration);
      }

    });
  }

  void _updateStemHighlight(Duration duration){
    _SituationalDialogueData? data = playStemData;
    if(data == null) return;
    if(data.words.isEmpty) return;
    int mill = duration.inMilliseconds;
    for (int i = 0; i < data.words.length; i++) {
      if (mill >= data.words[i].startTime && mill <= data.words[i].endTime) {
        data.words[i].isRead = true;
      } else {
        data.words[i].isRead = false;
      }
    }
    if(mounted) setState(() {});
  }

  void _clearStemHighlight([_SituationalDialogueData? target]){
    final data = target ?? playStemData;
    if(data == null) return;
    for (final word in data.words) {
      word.isRead = false;
    }
  }

  void stateListener() {
    stateController = QuizPlayConfig.of(context).stateController?.stream.listen((state) async{
      isPause = state == QuizStateType.pauseAllState;
      if (state == QuizStateType.pauseAllState) {
        for(int i = 0; i < dataList.length; i++){
          dataList[i].isPlaying = false;
          await dataList[i].videoController?.stopAndReset();
        }
        for(int i = 0; i < optionList.length; i++){
          optionList[i].isPlaying = false;
        }
        audioPlayerEx.stop();
        if (mounted) setState(() {});
      } else if (state == QuizStateType.resumeAllState) {
        if(!showSuccessAnimation){
          initPlayNetStemAudio();
        }
      }
    });
  }

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    getInitFlotBoxOffset();
  }

  void setParamData(){
    dataList.clear();
    optionList.clear();
    List<QuizModelStems?> stems = widget.data!.stems??[];
    if(stems.isEmpty) return;
    
    quizModelConfig = widget.data!.config??QuizModelConfig();
    // quizModelConfig.inputMode = "TYPING";
    // quizModelConfig.stemDisplay = "TEXT";

    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
    if(quizModelConfig.stemIsText){// 如果stem只有TEXT 那么放大文字
      boxDefaultSize = Size(100.wMin * quizPlayStyle.fontSizeMultiple, 92.wMin * quizPlayStyle.fontSizeMultiple);
      flotBoxSize = Size(100.wMin * quizPlayStyle.fontSizeMultiple, 92.wMin * quizPlayStyle.fontSizeMultiple);
      textStyle = TextStyle(
        fontSize: 70.wMin * quizPlayStyle.fontSizeMultiple,
        color: Colors.white,
        fontWeight: FontWeight.w600,
        height: 1.25,
      );
    }else{
      boxDefaultSize = Size(90.wMin * quizPlayStyle.fontSizeMultiple, 72.wMin * quizPlayStyle.fontSizeMultiple);
      flotBoxSize = Size(90.wMin * quizPlayStyle.fontSizeMultiple, 72.wMin * quizPlayStyle.fontSizeMultiple);
      textStyle = TextStyle(
        fontSize: 56.wMin * quizPlayStyle.fontSizeMultiple,
        color: Colors.white,
        fontWeight: FontWeight.w600,
        height: 1.25,
      );
    }

    List<QuizModelOptions?> options = widget.data!.options??[];

    List<TextOptionModel> optionTexts = [];

    for(int i = 0; i < options.length; i++){
      if(options[i] == null) continue;
      if((options[i]?.positions??[]).isEmpty) continue;
      int position = options[i]?.positions?.first??0;
      optionTexts.add(TextOptionModel(position, options[i]!.text??""));
    }
    
    // final regExp = RegExp(r'{{(\d+)}}');
    
    for(int i = 0; i < stems.length; i++){
      if(stems[i] == null) continue;
      String cententText = stems[i]!.text??"";
      if(cententText == "") continue;

      List<AssSubtitle> assSubtitles = KaraokeSubtitlesUtils.parseKaraokeSubtitles(stems[i]!.textAss??"");

      List<AssBlankSubtitle> subtitles = KaraokeSubtitlesUtils.convertAssToModel(cententText, assSubtitles, options: optionTexts);

      // List<AssBlankSubtitle> subtitles = [];
      // if(stems[i]!.textAss == null || stems[i]!.textAss == "" || stems[i]!.textAss == "null") {
      //   subtitles = KaraokeSubtitlesUtils.splitBlankText(cententText, rege: regExp, regeSize: 5);
      // }else{
      //   subtitles = KaraokeSubtitlesUtils.parseTextAndAss(cententText, stems[i]!.textAss, rege: regExp, regeSIze: 5);
      // }

      List<_SituationalDialogueWordData> wordDataList = [];

      for(int j = 0; j < subtitles.length; j++){
        if(subtitles[j].isCloze){
          String itemText = subtitles[j].text;
          String numberStr = itemText.substring(2, itemText.length - 2);
          QuizModelOptions? fill = getOptionFillData(int.tryParse(numberStr));
          if(fill == null) continue;
          wordDataList.add(_SituationalDialogueWordData(
            text: fill.text??"",
            leftSpace: subtitles[j].leftSpace,
            rightSpace: subtitles[j].rightSpace,
            startTime: subtitles[j].startTime,
            endTime: subtitles[j].endTime,
            isFillIn: subtitles[j].isCloze,
            key: GlobalKey(),
            width: boxDefaultSize.width,
            height: boxDefaultSize.height,
            input: TextEditingController(),
            focusNode: FocusNode(),
          ));
        }else{
          wordDataList.add(_SituationalDialogueWordData(
            text: subtitles[j].text,
            leftSpace: subtitles[j].leftSpace,
            rightSpace: subtitles[j].rightSpace,
            startTime: subtitles[j].startTime,
            endTime: subtitles[j].endTime,
            isFillIn: subtitles[j].isCloze,
            key: GlobalKey(),
            width: boxDefaultSize.width,
            height: boxDefaultSize.height,
            input: TextEditingController(),
            focusNode: FocusNode(),
          ));
        }
        
      }

      dataList.add(_SituationalDialogueData(
        words: wordDataList,
        image: stems[i]!.imageUrl,
        imageFile: stems[i]!.imageFileUrl,
        audio: stems[i]!.audioUrl,
        audioFile: stems[i]!.audioFileUrl,
        video: stems[i]!.video,
        videoController: (quizModelConfig.stemIsVideo || quizModelConfig.stemIsVideoText)
            ? TipsVideoWidgetController()
            : null,
        gloss: stems[i]!.gloss,
      ));
    }


    for(int i = 0; i < options.length; i++){
      if(options[i] == null) continue;
      optionList.add(_SituationalDialogueOptionData(
        text: options[i]!.text??"",
        key: GlobalKey(),
        audio: options[i]!.audioUrl,
        audioFile: options[i]!.audioFileUrl,
      ));
    }
    
    optionList.shuffle();
    
    initShowOption();
  }

  QuizModelOptions? getOptionFillData(int? n){
    if(n == null) return null;
    List<QuizModelOptions?> options = widget.data!.options??[];
    if(options.isEmpty) return null;
    for(int i = 0; i < options.length; i++){
      if(options[i] == null) continue;
      List<int?> positions = options[i]!.positions??[];
      if(positions.isEmpty) continue;
      int? pos = positions.first;
      if(pos == null) continue;
      if(pos == n){
        return options[i];
      }
    }
    return null;
  }

  void initPlayNetStemAudio(){
    _schedulePlayCurrentStem(onRes: () {
      if(quizModelConfig.isTyping){
        getNextFocus();
      }
    });
    
  }

  bool _hasStemPlayableMedia(_SituationalDialogueData data){
    return (data.audio?.trim().isNotEmpty ?? false) ||
        (data.audioFile?.trim().isNotEmpty ?? false);
  }

  /// Ensure the current sentence has been read completely before finishing.
  Future<void> _ensureCurrentStemReadBeforeFinish() async{
    if(!quizModelConfig.isStemAudioPermitted) return;
    if(questionIndex < 0 || questionIndex >= dataList.length) return;

    final current = dataList[questionIndex];
    if(!_hasStemPlayableMedia(current)) return;

    if(audioPlayerEx.isPlaying && playStemData == current){
      await _waitForStemPlaybackCompletion();
      return;
    }

    if(current.isCompleteRead){
      return;
    }

    final completer = Completer<void>();
    playNetStemAudio(
      onRes: () {
        if(!completer.isCompleted){
          completer.complete();
        }
      },
    );
    await completer.future;
  }

  /// Wait only for any currently playing stem audio to finish; interrupted playback is ignored.
  Future<void> _waitForStemPlaybackCompletion() async{
    if(!quizModelConfig.isStemAudioPermitted) return;
    while (audioPlayerEx.isPlaying) {
      await Future.delayed(const Duration(milliseconds: 200));
    }
  }

  /// Check whether all fill-in blanks from every question have been filled.
  bool _areAllFillInsFinished(){
    for(int i = 0; i < dataList.length; i++){
      for(int j = 0; j < dataList[i].words.length; j++){
        final word = dataList[i].words[j];
        if(word.isFillIn && !word.isFinish){
          return false;
        }
      }
    }
    return true;
  }

  /// Unified completion flow for both choice and typing paths.
  Future<void> _finishCurrentQuiz() async{
    if(resultFlag) return;
    resultFlag = true;
    allFinish = true;
    await Future.delayed(const Duration(seconds: 1));
    await _ensureCurrentStemReadBeforeFinish();
    await _waitForStemPlaybackCompletion();
    if(mounted) FocusScope.of(context).unfocus();
    showSuccessAnimation = true;
    if(mounted) setState(() {});
    await AssetAudioUtils.playBingo();
    logModel.endTime = DateTime.now();
    if(mounted) widget.listener?.onFinish?.call(logModel);
  }

  Future<void> _schedulePlayCurrentStem({void Function()? onRes}) async{
    WidgetsBinding.instance.addPostFrameCallback((_) async{
      if(!mounted || isPause) return;
      await Future.delayed(const Duration(milliseconds: 50));
      if(!mounted || isPause) return;
      playNetStemAudio(onRes: onRes);
    });
  }

  /// 提前计算好每一行的宽度 防止内容变长后换行
  void getInitRowsData(){
    RenderBox? mainRender = mainGlobalKey.currentContext?.findRenderObject() as RenderBox?;
    if(mainRender == null) return;
    double expandedW = (mainRender.size.width - 100.wMin) / dataList.length;
    for(int i = 0; i < dataList.length; i++){

      _SituationalDialogueData item = dataList[i];
      List<List<_SituationalDialogueWordData>> rowsWords = [];
      List<_SituationalDialogueWordData> row = [];
      double currentWidth = 0;
      for(int j = 0; j < item.words.length; j++){

        double itemW = getRowsDataWidth('${item.words[j].leftSpace}${item.words[j].text}${item.words[j].rightSpace}');
        if(item.words[j].isFillIn) itemW += optionPadding.horizontal;

        if(currentWidth + itemW >= expandedW){//判断加起来的宽度是否超出容器
          rowsWords.add(row.toList());
          row.clear();
          currentWidth = 0;
        }
        currentWidth += itemW;
        row.add(item.words[j]);
        if(j == item.words.length - 1){
          rowsWords.add(row.toList());
        }
      }
      dataList[i].wordsRows = rowsWords;
    }
  }

  double getRowsDataFillinWidth(String text){
    _SituationalDialogueOptionData? data;
    for(int i = 0; i < optionList.length; i++){
      if(text == optionList[i].text){
        data = optionList[i];
        break;
      }
    }
    if(data == null) return 0;
    RenderBox? renderBox = data.key.currentContext?.findRenderObject() as RenderBox?;
    if(renderBox == null) return 0;
    return renderBox.size.width;
  }

  double getRowsDataWidth(String text){
    final textPainter = TextPainter(
      text: TextSpan(
        text: text, 
        style: textStyle,
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    return textPainter.size.width + 10.wMin;
  }

  void getInitFlotBoxOffset(){
    WidgetsBinding.instance.addPostFrameCallback((_) async{
      
      _SituationalDialogueWordData? resp = dataList[questionIndex].wordsRows?[fillInIndex1][fillInIndex2];
      if(resp == null) return;
      if(!mounted) return;
      RenderBox? renderBox = resp.key.currentContext?.findRenderObject() as RenderBox?;
      RenderBox? mainRenderBox = mainGlobalKey.currentContext?.findRenderObject() as RenderBox?;

      if(renderBox == null || mainRenderBox == null) return;
      Offset resOffset = renderBox.localToGlobal(Offset.zero);
      flotBoxOffset = mainRenderBox.globalToLocal(resOffset);
      flotBoxSize = renderBox.size;
      if(mounted) setState(() {});
      
    });
    
  }

  Offset? getNextFlotBoxOffset(){
    if(!mounted) return null;
    _SituationalDialogueWordData? resp;
    for(int i = 0; i < dataList.length; i++){
      for(int j = 0; j < dataList[i].words.length; j++){
        if(dataList[i].words[j].isFillIn && !dataList[i].words[j].isFinish){
          resp = dataList[i].words[j];
          break;
        }
      }
      if(resp != null) break;
    }
    if(resp == null) return null; // 说明全部完成
    
    RenderBox? renderBox = resp.key.currentContext?.findRenderObject() as RenderBox?;
    RenderBox? mainRenderBox = mainGlobalKey.currentContext?.findRenderObject() as RenderBox?;

    if(renderBox == null || mainRenderBox == null) return null;
    Offset resOffset = renderBox.localToGlobal(Offset.zero);
    return mainRenderBox.globalToLocal(resOffset);

  }

  void getNextIndex(){
    for(int i = 0; i < dataList.length; i++){
      List<List<_SituationalDialogueWordData>>? wordsRow = dataList[i].wordsRows;
      if(wordsRow == null) continue;
      for(int j = 0; j < wordsRow.length; j++){
        List<_SituationalDialogueWordData> wordsRowItem = wordsRow[j];
        for(int t = 0; t < wordsRowItem.length; t++){
          if(wordsRowItem[t].isFillIn && !wordsRowItem[t].isFinish){
            questionIndex = i;
            fillInIndex1 = j;
            fillInIndex2 = t;

            logStep.startTime = DateTime.now();
            logStep.details = QuizLogStepDetails(
              target: wordsRowItem[t].text,
            );
            return;
          }
        }
      }
    }
  }

  /// 获取每道小题的fillInIndex2 + 1下标是不是第一个填空
  bool getFillInIndex2IsFist(int index, int index1){
    if(index > dataList.length - 1) return false;
    if(index1 > (dataList[index].wordsRows??[]).length - 1) {
      return getFillInIndex2IsFist(index + 1, 0);
    }
    // 获取当前小题当前行的填空数据
    List<_SituationalDialogueWordData>? list2 = dataList[index].wordsRows?[index1];
    if (list2 == null || list2.isEmpty) return false; // 如果数据为空，返回false

    int nextFillInIndex = -1;
    for (int i = 0; i < list2.length; i++) {
      if (list2[i].isFillIn && !list2[i].isFinish) {
        nextFillInIndex = i;
        break;
      }
    }

    if(nextFillInIndex == -1){
      return getFillInIndex2IsFist(index, index1 + 1);
    }

    // 查找第一个填空项的位置
    int firstFillInIndex = -1;
    for (int i = 0; i < list2.length; i++) {
      if (list2[i].isFillIn) {
        firstFillInIndex = i;
        break;
      }
    }

    // 如果没有找到填空项，返回false
    if (firstFillInIndex == -1) return false;

    // 判断 nextFillInIndex 是否是第一个填空项
    return nextFillInIndex == firstFillInIndex;

  }

  // 获取每道小题的fillInIndex2下标是不是第一个填空
  bool getFillInIndex2IsFist1(){
    List<List<_SituationalDialogueWordData>>? wordsRows = dataList[questionIndex].wordsRows;
    if (wordsRows == null || wordsRows.isEmpty) return false;
    // 遍历所有行，找到第一个填空的位置
    for (int row = 0; row < wordsRows.length; row++) {
      for (int col = 0; col < wordsRows[row].length; col++) {
        if (wordsRows[row][col].isFillIn) {
          // 找到第一个填空，判断是否是当前位置
          return fillInIndex1 == row && fillInIndex2 == col;
        }
      }
    }
    return false;

  }



  Future<void> initShowOption() async{
    for(int i = 0; i < optionList.length; i++){
      await Future.delayed(const Duration(milliseconds: 150));
      optionList[i].initShow = true;
      if(mounted) setState(() {});
    }
  }


  void playNetStemAudio({void Function()? onRes}){
    _SituationalDialogueData current = dataList[questionIndex];
    if(quizModelConfig.isStemAudioPermitted && _hasStemPlayableMedia(current)){
      playAudio(
        data: current,
        playFinish: () {
          current.isCompleteRead = true;
          onRes?.call();
        },
      );
    }else{
      onRes?.call();
    }

  }

  Future<void> _prepareStemMediaPlay(_SituationalDialogueData data) async{
    await audioPlayerEx.stop();
    for(int i = 0; i < dataList.length; i++){
      await dataList[i].videoController?.stopAndReset();
      dataList[i].isPlaying = false;
      _clearStemHighlight(dataList[i]);
    }

    playStemData = data;
    if(mounted) setState(() {});
  }

  Future<void> _interruptStemVideos({_SituationalDialogueData? keepData}) async {
    for (int i = 0; i < dataList.length; i++) {
      if (keepData != null && dataList[i] == keepData) continue;
      await dataList[i].videoController?.stopAndReset();
      dataList[i].isPlaying = false;
      _clearStemHighlight(dataList[i]);
    }
    if (keepData == null) {
      playStemData = null;
    }
    if (mounted) setState(() {});
  }

  Future<void> _interruptStemVideosOnly() async {
    for (int i = 0; i < dataList.length; i++) {
      await dataList[i].videoController?.stopAndReset();
      _clearStemHighlight(dataList[i]);
    }
  }


  Future<void> playAudio({
    required _SituationalDialogueData data,
    void Function()? playFinish,
  }) async{
    if(!mounted) return;
    final playSpeed = QuizPlayConfig.of(context).playSpeed;
    if(QuizPlayConfig.of(context).isDemo) {
      playFinish?.call();
      return;
    }
    if((ObjectUtil.isEmpty(data.audio) && ObjectUtil.isEmpty(data.audioFile))) {
      playFinish?.call();
      return;
    }
    // 文本考核题型统一为：题干播放只播 TTS，视频保持手动播放。
    await _prepareStemMediaPlay(data);

    data.isCompleteRead = false;
    data.isPlaying = true;
    if(mounted) setState(() {});

    audioPlayerEx.playFileOrNetSync(
      filePath: data.audioFile,
      url: data.audio,
      playbackRate: playSpeed,
    ).then((_){
      data.isPlaying = false;
      if(mounted) setState(() {});
      playFinish?.call();
    }).catchError((e){
      data.isPlaying = false;
      if(mounted) setState(() {});
      playFinish?.call();
    });


  }

  void playOptionAudio({
    required _SituationalDialogueOptionData data,
  }) async{

    if(quizModelConfig.isOptionAudioPermitted){
      await _interruptStemVideos();
      data.isPlaying = true;
      if(mounted) setState(() {});
      SingletonPlayFileOrNet.playFileOrNet(
        filePath: data.audioFile, 
        url: data.audio,
        playbackRate: QuizPlayConfig.of(context).playSpeed,
        isMain: false,
      ).then((_){
        data.isPlaying = false;
        if(mounted) setState(() {});
      }).catchError((e){
        data.isPlaying = false;
        if(mounted) setState(() {});
      });
    }

  }



  /// 是否进入范围
  _SituationalDialogueWordData? getEnterTheRange(_SituationalDialogueOptionData data){
    RenderBox? dataRen = data.key.currentContext?.findRenderObject() as RenderBox?;
    if (dataRen == null) return null;
    final dataRenRect = data.offset & dataRen.size;

    for(int i = 0; i < dataList.length; i++){
      if(questionIndex != i) continue;
      List<List<_SituationalDialogueWordData>>? list = dataList[i].wordsRows;
      if(list == null) continue;
      for(int j = 0; j < list.length; j++){
        if(fillInIndex1 != j) continue;
        List<_SituationalDialogueWordData> listItem = list[j];
        for(int t = 0; t < listItem.length; t++){
          if(fillInIndex2 != t) continue;
          if(!listItem[t].isFillIn) continue;
          if(listItem[t].isFinish) continue;
          RenderBox? itemRen = listItem[t].key.currentContext?.findRenderObject() as RenderBox?;
          if(itemRen == null) continue;
          final itemRenOffsetInDataRen = dataRen.globalToLocal(
            itemRen.localToGlobal(Offset.zero),
          );
          final itemRenRect = itemRenOffsetInDataRen & itemRen.size;
          if (dataRenRect.overlaps(itemRenRect)) {
            return listItem[t];
          }
        }

      }
    }
    return null;
  }

  void resetDataScale(){
    for(int i = 0; i < dataList.length; i++){
      List<_SituationalDialogueWordData> list = dataList[i].words;
      for(int j = 0; j < list.length; j++){
        list[j].isTouch = false;
      }
    }
    if(mounted) setState(() {});
  }


  void _onPanStart(DragStartDetails details, _SituationalDialogueOptionData data){
    if(executeAnimation) return;
    unawaited(_interruptStemVideosOnly());
    playOptionAudio(data: data);
  }

  void _onPanUpdate(DragUpdateDetails details, _SituationalDialogueOptionData data){
    if(executeAnimation) return;
    data.offset += details.delta;
    if(mounted) setState(() {});

    resetDataScale();
    _SituationalDialogueWordData? resp = getEnterTheRange(data);
    if(resp == null) return;
    resp.isTouch = true;
    if(mounted) setState(() {});

  }

  void _onPanEnd(DragEndDetails details, _SituationalDialogueOptionData data) async{
    resetDataScale();
    _SituationalDialogueWordData? resp = getEnterTheRange(data);
    if(resp == null) {
      AnimationUtils.toOffset(
        begin: data.offset, 
        end: Offset.zero, 
        that: this,
        onUpdate: (p0, p1) {
          data.offset = p0;
          if(mounted) setState(() {});
          return mounted;
        },
      );
      return;
    }

    logStep.endTime = DateTime.now();
    logStep.trigger = QuizLogTrigger.drag;
    logStep.details?.match = data.text;
    logModel.steps.add(logStep.copyWith());
    if(mounted) widget.listener?.onStep?.call(logModel);

    if(resp.text == data.text){

      resp.isFinish = true;
      finishedAnimation(resp, data);
    }else{

      errorCount ++;
      widget.listener?.onErrorCount?.call(errorCount);

      executeAnimation = true;
      data.correctError = 1;
      correctError = 1;
      if(mounted) setState(() {});

      AssetAudioUtils.playErr().then((_){
        data.correctError = -1;
        correctError = -1;
        executeAnimation = false;
        if(mounted) setState(() {});
      });


      AnimationUtils.toOffset(
        begin: data.offset, 
        end: Offset.zero, 
        that: this,
        onUpdate: (p0, p1) {
          data.offset = p0;
          if(mounted) setState(() {});
          return mounted;
        },
      );
    }
  }

  Future<void> _onTap(_SituationalDialogueOptionData data) async{
    if(executeAnimation) return;
    _SituationalDialogueWordData? resp = dataList[questionIndex].wordsRows?[fillInIndex1][fillInIndex2];
    if(resp == null) return;
    final playSpeed = QuizPlayConfig.of(context).playSpeed;
    unawaited(_interruptStemVideosOnly());

    logStep.endTime = DateTime.now();
    logStep.trigger = QuizLogTrigger.click;
    logStep.details?.match = data.text;
    logModel.steps.add(logStep.copyWith());
    if(mounted) widget.listener?.onStep?.call(logModel);
    executeAnimation = true;
    if(quizModelConfig.optionAudio??false){
      isReadOption = false;
      SingletonPlayFileOrNet.playFileOrNet(
        filePath: data.audioFile,
        url: data.audio,
        playbackRate: playSpeed,
        isMain: false,
      ).then((_){
        isReadOption = true;
      });
    }

    if(resp.text == data.text){
      
      resp.isFinish = true;

      finishedAnimation(resp, data);
    }else{

      errorCount ++;
      widget.listener?.onErrorCount?.call(errorCount);

      data.correctError = 1;
      correctError = 1;
      if(mounted) setState(() {});

      AssetAudioUtils.playErr().then((_){
        data.correctError = -1;
        correctError = -1;
        executeAnimation = false;
        if(mounted) setState(() {});
      });
      
    }
  }


  Future<void> finishedAnimation(_SituationalDialogueWordData resp, _SituationalDialogueOptionData data) async{
    RenderBox? respRender = resp.key.currentContext?.findRenderObject() as RenderBox?;
    if(respRender == null) {
      executeAnimation = false;
      return;
    }

    RenderBox? respRen = resp.key.currentContext?.findRenderObject() as RenderBox?;
    RenderBox? dataRen = data.key.currentContext?.findRenderObject() as RenderBox?;
    if (respRen == null || dataRen == null) {
      executeAnimation = false;
      return;
    }
    Offset respRenOffset = respRen.localToGlobal(Offset.zero);
    Offset dataGlobalOffset = dataRen.localToGlobal(Offset.zero);

    // 获取 data 和 resp 的宽度
    double dataW = dataRen.size.width + 4.wMin;
    double respW = resp.width;

    // 计算 resp 的中心位置
    double respCenterX = respRenOffset.dx + (respW - dataW) / 2;

    // 计算 x 偏移量，确保对齐
    // 假设 `dataGlobalOffset.dx` 是 `data` 起始位置与屏幕的偏移量
    Offset offset = Offset(respCenterX - dataGlobalOffset.dx + 2.wMin, respRenOffset.dy - dataGlobalOffset.dy);
    

    Offset? next = getNextFlotBoxOffset();
    Offset? boxOffset;
    if(next != null){
      bool isChange = getFillInIndex2IsFist(questionIndex, fillInIndex1);
      if(!isChange){
        double diff = (respW - dataW) / 2;
        boxOffset = Offset(next.dx - diff, next.dy);
      }else{
        boxOffset = Offset(next.dx, next.dy);
      }
      AnimationUtils.toOffset(
        begin: flotBoxOffset, 
        end: boxOffset, 
        that: this,
        milliseconds: 500,
        onUpdate: (offset, t) {
          if(boxOffset != null){
            flotBoxOffset = offset;
          }
          if(mounted) setState(() {});
          return mounted;
        },
      );
    }else{
      allFinish = true;
      if(mounted) setState(() {});
    }
    
    
    AnimationUtils.toOffset(
      begin: data.offset, 
      end: offset, 
      that: this,
      milliseconds: 300,
      onUpdate: (offset, t) {
        resp.width = resp.width + (dataW - resp.width) * t;
        data.offset = offset;
        if(mounted) setState(() {});
        return mounted;
      },
      onCompleted: () async{
        Future.delayed(const Duration(milliseconds: 100), (){
          data.isFinish = true;
          executeAnimation = false;
          resp.animationIsFinish = true;
          if(mounted) setState(() {});
        });
        
        final bool isAllFinished = _areAllFillInsFinished();
        allFinish = isAllFinished;
        if(!isAllFinished){
          getNextIndex(); // 赋值下一个空格 的 下标换新
        }

        if(mounted) setState(() {});

        if(isAllFinished){
          unawaited(_finishCurrentQuiz());
        }else{
          
          bool playFlag = getFillInIndex2IsFist1();
          if(playFlag){

            while (!isReadOption || audioPlayerEx.isPlaying) {
              await Future.delayed(const Duration(milliseconds: 100));
            }

            _schedulePlayCurrentStem(); 
          }
        }
      },
    );
    
  }

  /// 输入框提交
  void _onSubmitted(_SituationalDialogueWordData data){
    unawaited(_prepareStemMediaPlay(dataList[questionIndex]));

    logStep.endTime = DateTime.now();
    logStep.trigger = QuizLogTrigger.keyboard;
    logStep.details?.match = data.input.text;
    logModel.steps.add(logStep.copyWith());
    if(mounted) widget.listener?.onStep?.call(logModel);


    if(data.text != data.input.text){

      errorCount ++;
      widget.listener?.onErrorCount?.call(errorCount);


      executeAnimation = true;
      data.correctError = 1;
      correctError = 1;
      if(mounted) setState(() {});

      AssetAudioUtils.playErr().then((_){
        data.correctError = -1;
        correctError = -1;
        executeAnimation = false;
        data.input.clear();
        getInitFlotBoxOffset();
        if(mounted) setState(() {});
        Future.delayed(const Duration(milliseconds: 500), (){
          if(isPause) return;
          data.focusNode.requestFocus();
        });
      });

    }else{

      executeAnimation = true;
      data.correctError = 0;
      correctError = 0;
      data.isFinish = true;
      if(mounted) setState(() {});

      Future.delayed(const Duration(milliseconds: 500), (){
        data.correctError = -1;
        correctError = -1;
        executeAnimation = false;
        if(mounted) setState(() {});
        final bool isAllFinished = _areAllFillInsFinished();
        allFinish = isAllFinished;
        if(!isAllFinished){
          getNextIndex();
        }
        Offset? next = isAllFinished ? null : getNextFlotBoxOffset();
        if(next != null){
          AnimationUtils.toOffset(
            begin: flotBoxOffset, 
            end: next, 
            that: this,
            milliseconds: 500,
            onUpdate: (offset, t) {
              flotBoxSize = Size(
                flotBoxSize.width + (boxDefaultSize.width - flotBoxSize.width) * t, 
                flotBoxSize.height + (boxDefaultSize.height - flotBoxSize.height) * t,
              );
              flotBoxOffset = offset;
              if(mounted) setState(() {});
              return mounted;
            },
            onCompleted: () {
              data.animationIsFinish = true;
              if(mounted) setState(() {});
              bool playFlag = getFillInIndex2IsFist1();
              if(playFlag && fillInIndex1 == 0){
                _schedulePlayCurrentStem(onRes: () {
                  getNextFocus();
                });
              }else{
                getNextFocus();
              }
            },
          );
        }

        if(isAllFinished){
          unawaited(_finishCurrentQuiz());
        }
        
      });
    }
  }

  void getNextFocus(){
    for(int i = 0; i < dataList.length; i++){
      List<List<_SituationalDialogueWordData>>? wordsRow = dataList[i].wordsRows;
      if(wordsRow == null) continue;
      for(int j = 0; j < wordsRow.length; j++){
        List<_SituationalDialogueWordData> wordsRowItem = wordsRow[j];
        for(int t = 0; t < wordsRowItem.length; t++){
          if(wordsRowItem[t].isFillIn && !wordsRowItem[t].isFinish){
            if(isPause) return;
            wordsRowItem[t].focusNode.requestFocus();
            return;
          }
        }
      }
    }
  }
  

  


  @override
  Widget build(BuildContext context) {
    if(widget.data == null) return Container();

    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;

    String buildQuestionLabel(_SituationalDialogueData data) {
      return data.words.map((item) => '${item.leftSpace}${item.text}${item.rightSpace}').join().trim();
    }

    Widget buildFillIn(_SituationalDialogueWordData data, int index, int ci, int ri){
      
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AutoSizeText(
            data.leftSpace,
            minFontSize: 6,
            style: textStyle,
          ),
          Container(
            // padding: EdgeInsets.symmetric(horizontal: 5.wMin),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6.wMin),
              color: data.isRead ? quizPlayStyle.cTextBrand.withValues(alpha: 0.8) : Colors.transparent,
            ),
            child: TestBoxWidget(
              id: '${widget.data?.type ?? 'unknown'}_blank_slot_${index}_${ci}_${ri}',
              label: data.text,
              child: AnimatedScale(
                duration: const Duration(milliseconds: 100),
                scale: data.isTouch ? 1 : 1,
                key: data.key,
                child: DottedBorder(
                  borderType: BorderType.RRect,
                  radius: Radius.circular(12.wMin),
                  dashPattern: [5.wMin, 5.wMin],
                  padding: EdgeInsets.zero,
                  strokeCap: StrokeCap.round,
                  strokeWidth: 2.wMin,
                  color: data.animationIsFinish ? Colors.transparent : quizPlayStyle.cTextPrimary,
                  child: SizedBox(
                    width: data.width,
                    height: data.height,
                    child: AnimatedOpacity(
                      opacity: data.animationIsFinish ? 1 : 0,
                      duration: const Duration(milliseconds: 100),
                      child: Center(
                        child: Text(
                          data.text,
                          // minFontSize: 6,
                          style: TextStyle(
                            fontSize: textStyle.fontSize,
                            fontWeight: textStyle.fontWeight,
                            color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                            height: textStyle.height,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          AutoSizeText(
            data.rightSpace,
            minFontSize: 6,
            style: textStyle,
          ),
        ],
      );
    }

    Widget buildFillInInput(_SituationalDialogueWordData data, int index, int ri, int ri1){
      if(quizModelConfig.isChoice) return Container();
      Color borderColor = QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary;
      Color textColor = QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary;
      if(questionIndex == index && fillInIndex1 == ri && fillInIndex2 == ri1){
        // borderColor = const Color(0xff2FB2FF);
        // borderColor = Colors.transparent;
        if(data.correctError == 1){
          borderColor = Colors.red;
          textColor = Colors.red;
        }else if(data.correctError == 0){
          borderColor = Colors.green;
          textColor = Colors.green;
        }
        
      }
      if(data.animationIsFinish){
        borderColor = Colors.transparent;
      }

      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AutoSizeText(
            data.leftSpace,
            minFontSize: 6,
            style: textStyle,
          ),
          TestBoxWidget(
            id: '${widget.data?.type ?? 'unknown'}_blank_slot_${index}_${ri}_${ri1}',
            label: data.text,
            child: Container(
              key: data.key,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6.wMin),
                color: data.isRead ? quizPlayStyle.cTextBrand.withValues(alpha: 0.8) : Colors.transparent,
              ),
              child: DottedBorder(
                borderType: BorderType.RRect,
                radius: Radius.circular(12.wMin),
                dashPattern: [5.wMin, 5.wMin],
                padding: EdgeInsets.zero,
                strokeCap: StrokeCap.round,
                strokeWidth: 2.wMin,
                color: borderColor,
                child: IntrinsicWidth(
                  child: Container(
                    height: data.height,
                    constraints: BoxConstraints(
                      minWidth: data.width,
                      maxWidth: 300.wMin,
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Visibility(
                          visible: data.isFinish,
                          child: Center(
                            child: Text(
                              data.text,
                              style: TextStyle(
                                fontSize: textStyle.fontSize,
                                fontWeight: textStyle.fontWeight,
                                color: quizPlayStyle.cTextPrimary,
                                height: textStyle.height,
                              ),
                            ),
                          ),
                        ),
                        Visibility(
                          visible: !data.isFinish,
                          child: ErrShakeWidget(
                            shakeOffset: 3,
                            scaleOneTime: false,
                            shakeCount: 2,
                            showAnimation: true,
                            shakeDuration: const Duration(milliseconds: 200),
                            shake: data.correctError == 1,
                            scale: false,
                            child: IgnorePointer(
                              ignoring: !(questionIndex == index && fillInIndex1 == ri && fillInIndex2 == ri1) || QuizPlayConfig.of(context).isDemo,
                              child: TestBoxWidget(
                                id: '${widget.data?.type ?? 'unknown'}_blank_input_${index}_${ri}_${ri1}',
                                label: data.text,
                                child: TextField(
                                  controller: data.input,
                                  focusNode: data.focusNode,
                                  textAlign: TextAlign.center,
                                  textAlignVertical: TextAlignVertical.center,
                                  textInputAction: TextInputAction.done,
                                  keyboardAppearance: Brightness.dark,


                                  keyboardType: TextInputType.text,
                                  enableIMEPersonalizedLearning: false, // 是否启用IME更新个性化数据，如打字历史和用户词典数据。
                                  autocorrect: false, // 禁用自动更正
                                  // enableSuggestions: false, // 禁用预测文本/建议
                                  textCapitalization: TextCapitalization.none, // 不自动大写
                                  smartDashesType: SmartDashesType.disabled,
                                  smartQuotesType: SmartQuotesType.disabled,

                                  inputFormatters: [
                                    InputFilterUtils.getEnglishNumberAndSymbol(),
                                  ],
                                  maxLength: 50,
                                  cursorHeight: textStyle.fontSize,
                                  readOnly: !(questionIndex == index && fillInIndex1 == ri && fillInIndex2 == ri1) || QuizPlayConfig.of(context).isDemo,
                                  style: TextStyle(
                                    fontSize: textStyle.fontSize,
                                    color: textColor,
                                    fontWeight: textStyle.fontWeight,
                                    height: textStyle.height,
                                  ),
                                  decoration: InputDecoration(
                                    isDense: true,
                                    counterText: "",
                                    border: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    contentPadding: EdgeInsets.symmetric(horizontal: 5.wMin),
                                  ),
                                  onChanged: (value) {
                                    getInitFlotBoxOffset();

                                  },
                                  onSubmitted: (value) {
                                    if(value == "") return;
                                    _onSubmitted(data);
                                  },
                                  onTapOutside: (event) {
                                    if(Platform.isMacOS || Platform.isWindows){
                                      if(data.focusNode.hasFocus){
                                        if(isPause) return;
                                        data.focusNode.requestFocus();
                                      }
                                    }

                                  },
                                ),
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
          AutoSizeText(
            data.rightSpace,
            minFontSize: 6,
            style: textStyle,
          ),
        ],
      );
    }

    List<InlineSpan> getInputRowWord(List<List<_SituationalDialogueWordData>>? wordsRows, int index){
      List<InlineSpan> respSpan = [];
      if(wordsRows == null) return [];

      for(int i = 0; i < wordsRows.length; i++){
        List<_SituationalDialogueWordData> words = wordsRows[i];
        for(int j = 0; j < words.length; j++){

          if(!words[j].isFillIn){
            respSpan.add(WidgetSpan(
              child: Text(
                words[j].leftSpace,
                style: TextStyle(
                  fontSize: textStyle.fontSize,
                  fontWeight: textStyle.fontWeight,
                  color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                  height: textStyle.height,
                ),
              )
            ));
            respSpan.add(WidgetSpan(
              alignment: PlaceholderAlignment.baseline,
              baseline: TextBaseline.alphabetic,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6.wMin),
                  color: words[j].isRead ? quizPlayStyle.cTextBrand.withValues(alpha: 0.8) : Colors.transparent,
                ),
                child: Text(
                  words[j].text,
                  style: TextStyle(
                    fontSize: textStyle.fontSize,
                    fontWeight: textStyle.fontWeight,
                    color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                    height: textStyle.height,
                  ),
                ),
              )
            ));
            respSpan.add(WidgetSpan(
              child: Text(
                words[j].rightSpace,
                style: TextStyle(
                  fontSize: textStyle.fontSize,
                  fontWeight: textStyle.fontWeight,
                  color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                  height: textStyle.height,
                ),
              )
            ));
          }else{
            respSpan.add(WidgetSpan(
              alignment: PlaceholderAlignment.baseline,
              baseline: TextBaseline.alphabetic,
              child: buildFillInInput(words[j], index, i, j),
            ));
          }

        }
      }

      return respSpan;
    }


    Widget buildQuestion(_SituationalDialogueData data, int index){
      final bool showStemTextPlayButton =
          quizModelConfig.isStemAudioPermitted &&
              (quizModelConfig.stemIsVideo || quizModelConfig.stemIsVideoText);

      Widget buildStemPlayButton() {
        return PlayIconButton(
          playing: data.isPlaying,
          testId: '${widget.data?.type ?? 'unknown'}_play_audio_button_${index}',
          testLabel: buildQuestionLabel(data),
          onTap: () {
            unawaited(_interruptStemVideos(keepData: data));
            playAudio(data: data);
          },
        );
      }
      
      return Expanded(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Visibility(
              visible: quizModelConfig.isImageText || quizModelConfig.stemIsVideo || quizModelConfig.stemIsVideoText,
              child: Expanded(
                flex: 52,
                child: Container(
                  alignment: Alignment.bottomCenter,
                  margin: EdgeInsets.only(bottom: 32.wMin),
                  child: Container(
                    width: 440.wMin,
                    height: 440.wMin,
                    alignment: Alignment.bottomCenter,
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: (quizModelConfig.stemIsVideo || quizModelConfig.stemIsVideoText)
                          ? TipsVideoWidget(
                              posterPath: (data.image?.trim().isNotEmpty ?? false)
                                  ? data.image!.trim()
                                  : "",
                              videoPath: data.video?.videoFileUrl ?? data.video?.videoUrl ?? "",
                              autoPlayMuted: data.video?.isMute ?? false,
                              glossList: data.gloss,
                              width: 440.wMin,
                              height: 440.wMin,
                              startSeconds: data.video?.startSeconds,
                              endSeconds: data.video?.endSeconds,
                              lines: data.video?.lines,
                              ass: data.video?.ass,
                              translateAss: data.video?.chineseTranslateAss,
                              lightEffect: questionIndex == index,
                              borderLight: questionIndex == index,
                              enableInternalTapToPlay: true,
                              controller: data.videoController,
                              onWillPlay: () async{
                                await _prepareStemMediaPlay(data);
                              },
                              // onPositionChanged: (position) {
                              //   if (playStemData == data) {
                              //     _updateStemHighlight(position);
                              //   }
                              // },
                              onPlayingChanged: (playing) {
                                data.isPlaying = playing;
                                if (!playing) {
                                  _clearStemHighlight(data);
                                }
                                if(mounted) setState(() {});
                              },
                            )
                          : TipsImageWidget(
                              path: data.image??"",
                              filePath: data.imageFile,
                              glossList: data.gloss,
                              width: 440.wMin,
                              height: 440.wMin,
                              showTrumpet: quizModelConfig.isStemAudioPermitted,
                              lightEffect: questionIndex == index,
                              borderLight: questionIndex == index,
                              playing: data.isPlaying,
                              testId: '${widget.data?.type ?? 'unknown'}_option_${index}',
                              testLabel: buildQuestionLabel(data),
                              onTap: !quizModelConfig.isStemAudioPermitted ? null : () {
                                if(!quizModelConfig.isStemAudioPermitted) return;
                                unawaited(_interruptStemVideos(keepData: data));
                                playAudio(data: data);
                              },
                            ),
                    ),
                  ),
                ),
              ),
            ),
            

            Visibility(
              visible: quizModelConfig.isChoice,
              child: Expanded(
                flex: 48,
                child: Container(
                  alignment: quizModelConfig.isImageText ? Alignment.topCenter : Alignment.center,
                  child: Column(
                    spacing: 6.wMin,
                    mainAxisAlignment: quizModelConfig.isImageText ? MainAxisAlignment.start : MainAxisAlignment.center,
                    children: [
                      ...List.generate(data.wordsRows?.length??0, (ci){
                        List<_SituationalDialogueWordData> row = data.wordsRows?[ci]??[];
                        final bool isLastRow = ci == (data.wordsRows?.length ?? 0) - 1;
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            ...List.generate(row.length, (ri){
                              if(!row[ri].isFillIn){
                                return Row(
                                  children: [
                                    Text(
                                      row[ri].leftSpace,
                                      style: TextStyle(
                                        fontSize: textStyle.fontSize,
                                        fontWeight: textStyle.fontWeight,
                                        color: quizPlayStyle.cTextPrimary,
                                        height: textStyle.height,
                                      ),
                                    ),
                                    Container(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(6.wMin),
                                        color: row[ri].isRead ? quizPlayStyle.cTextBrand.withValues(alpha: 0.8) : Colors.transparent,
                                      ),
                                      child: Text(
                                        row[ri].text,
                                        style: TextStyle(
                                          fontSize: textStyle.fontSize,
                                          fontWeight: textStyle.fontWeight,
                                          color: quizPlayStyle.cTextPrimary,
                                          height: textStyle.height,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      row[ri].rightSpace,
                                      style: TextStyle(
                                        fontSize: textStyle.fontSize,
                                        fontWeight: textStyle.fontWeight,
                                        color: quizPlayStyle.cTextPrimary,
                                        height: textStyle.height,
                                      ),
                                    ),
                                    
                                  ],
                                );
                              }
                              return buildFillIn(row[ri], index, ci, ri);
                            }),
                            if (showStemTextPlayButton && isLastRow) ...[
                              SizedBox(width: 24.wMin),
                              buildStemPlayButton(),
                            ],
                          ],
                        );
                      }),
                    ],
                  ),
                ),
              ),
            ),
            Visibility(
              visible: quizModelConfig.isTyping,
              child: Expanded(
                flex: 48,
                child: Container(
                  alignment: quizModelConfig.isImageText ? Alignment.topCenter : Alignment.center,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: quizModelConfig.isImageText ? MainAxisAlignment.start : MainAxisAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text.rich(
                            TextSpan(
                              style: TextStyle(
                                fontSize: textStyle.fontSize,
                                fontWeight: textStyle.fontWeight,
                                color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                                height: textStyle.height,
                              ),
                              children: getInputRowWord(data.wordsRows, index),
                            ),
                            textAlign: TextAlign.center,
                          ),
                          if (showStemTextPlayButton) ...[
                            SizedBox(width: 24.wMin),
                            buildStemPlayButton(),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    

    Widget buildOptionItem(_SituationalDialogueOptionData data, int optionIndex){
      return ErrShakeWidget(
        shakeOffset: 3,
        scaleOneTime: false,
        shakeCount: 2,
        showAnimation: true,
        shakeDuration: const Duration(milliseconds: 200),
        shake: data.correctError == 1,
        scale: false,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 100),
          opacity: data.isFinish ? 0 : 1,
          child: AnimatedScale(
            duration: const Duration(milliseconds: 300),
            scale: data.initShow ? 1 : 0,
            child: TestBoxWidget(
              id: '${widget.data?.type ?? 'unknown'}_option_drag_item_${optionIndex}',
              label: data.text,
              child: GestureDetector(
                onPanStart: (details) => _onPanStart(details, data),
                onPanUpdate: (details) => _onPanUpdate(details, data),
                onPanEnd: (details) => _onPanEnd(details, data),
                onTap: () => _onTap(data),
                child: Transform.translate(
                  offset: data.offset,
                  key: data.key,
                    child: PlayTextWidget(
                      onTapPlay: () => playOptionAudio(data: data),
                      isPlay: data.isPlaying,
                      playTestId: '${widget.data?.type ?? 'unknown'}_play_audio_button_${optionIndex}',
                      playTestLabel: data.text,
                      text: data.text,
                      testLabel: data.text,
                      fontSize: textStyle.fontSize,
                      fontColor: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                      // hideAudio: !quizModelConfig.isOptionAudioPermitted,
                      hideAudio: true,
                      padding: optionPadding,
                      borderRadius: 12.wMin,
                      height: boxDefaultSize.height,
                      iconSize: boxDefaultSize.height - 15.wMin,
                      borders: data.correctError != 1 ? null : [
                        const Color(0xffFF5F61).withValues(alpha: 0.152),
                        const Color(0xffFF525D).withValues(alpha: 0.38),
                      ],
                      backColor: data.correctError != 1 ? null : [
                        const Color(0xffFF5F61).withValues(alpha: 0.152),
                        const Color(0xffFF525D).withValues(alpha: 0.38),
                      ],
                    ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    Widget buildFlotBox(){

      Color borderColor = const Color(0xff2FB2FF);
      if(correctError == 1){
        borderColor = Colors.red;
      }else if(correctError == 0){
        borderColor = Colors.green;
      }

      return AnimatedOpacity(
        duration: const Duration(milliseconds: 100),
        opacity: allFinish ? 0 : 1,
        child: Transform.translate(
          offset: flotBoxOffset,
          child: SizedBox(
            width: flotBoxSize.width,
            height: flotBoxSize.height,
            child: DottedBorder(
              borderType: BorderType.RRect,
              radius: Radius.circular(12.wMin),
              dashPattern: [5.wMin, 5.wMin],
              padding: EdgeInsets.zero,
              strokeCap: StrokeCap.round,
              strokeWidth: 2.wMin,
              color: borderColor,
              child: Container(),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      key: mainAllKey,
      body: SingleChildScrollView(
        clipBehavior: Clip.none,
        child: SizedBox(
          height: mainAllSize.height,
          child: Stack(
            alignment: Alignment.center,
            children: [
              IgnorePointer(
                ignoring: allFinish,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: showSuccessAnimation ? 0 : 1,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Container(
                          padding: EdgeInsets.symmetric(horizontal: 30.wMin),
                          child: Stack(
                            key: mainGlobalKey,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceAround,
                                children: List.generate(dataList.length, (index){
                                  return buildQuestion(dataList[index], index);
                                }),
                              ),
                              buildFlotBox(),
                            ],
                          ),
                        ),
                      ),
                      Visibility(
                        visible: quizModelConfig.isChoice,
                        child: Container(
                          padding: EdgeInsets.only(
                            left: 80.wMin, 
                            right: 80.wMin, 
                            top: 6.wMin,
                            bottom: MediaQuery.of(context).padding.bottom,
                          ),
                          constraints: BoxConstraints(
                            minHeight: 150.wMin,
                          ),
                          child: Wrap(
                            spacing: 40.wMin,
                            alignment: WrapAlignment.center,
                            children: List.generate(optionList.length, (index){
                              return buildOptionItem(optionList[index], index);
                            }),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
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

class _SituationalDialogueData{
  String? image;
  String? imageFile;
  String? audio;
  String? audioFile;
  QuizModelVideo? video;
  TipsVideoWidgetController? videoController;
  bool isPlaying = false;
  List<_SituationalDialogueWordData> words;
  List<List<_SituationalDialogueWordData>>? wordsRows;
  List<QuizModelGloss?>? gloss;

  /// 是否完成 读完才算完成
  bool isCompleteRead = false;

  _SituationalDialogueData({
    required this.words,
    this.image,
    this.imageFile,
    this.audio,
    this.audioFile,
    this.video,
    this.videoController,
    this.gloss,
    
  });
}

class _SituationalDialogueWordData{
  String text;
  String leftSpace;
  String rightSpace;
  bool isFillIn;
  bool isFinish = false;
  GlobalKey key;
  double width;
  double height;
  bool isTouch = false;
  bool animationIsFinish = false;
  bool isRead = false;
  int startTime;
  int endTime;

  TextEditingController input;
  FocusNode focusNode;
  /// 0=正确 1=错误
  int correctError = -1;

  _SituationalDialogueWordData({
    required this.text,
    required this.leftSpace,
    required this.rightSpace,
    required this.startTime,
    required this.endTime,
    required this.key,
    required this.isFillIn,
    required this.width,
    required this.height,
    required this.input,
    required this.focusNode,
  });
}

class _SituationalDialogueOptionData{
  String text;
  String? audio;
  String? audioFile;
  GlobalKey key;
  Offset offset = Offset.zero;
  bool initShow = false;
  bool isFinish = false;
  bool isPlaying = false;
  /// 0=正确 1=错误
  int correctError = -1;
  _SituationalDialogueOptionData({
    required this.text,
    this.audio,
    this.audioFile,
    required this.key,
  });
}
