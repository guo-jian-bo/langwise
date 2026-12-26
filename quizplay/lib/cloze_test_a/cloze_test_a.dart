
import 'dart:async';

import 'package:audio_player_ex/audio_player_ex.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/material.dart';
import 'package:quiz_play/utils/animation_utils.dart';
import 'package:quiz_play/utils/config.dart';
import 'package:quiz_play/utils/utils.dart';
import 'package:ui_essentials/ui_essentials.dart';
import 'package:video_player/video_player.dart' as vp hide PlayerState;

import '../component/answer_analysis_widget.dart';
import '../component/button_widgets.dart';
import '../component/errShakeWidget.dart';
import '../component/player_page_type_button.dart';
import '../component/tap_scale_widget.dart';
import '../models/quiz_operation_steps_model.dart';
import '../models/quiz_play_style.dart';
import '../quiz_play.dart';
import '../utils/input_filter_utils.dart';
import '../utils/karaoke_subtitles_utils.dart';
import '../utils/singleton_play_file_or_net.dart';




Map<String, dynamic> test = {
          "uid": 951921,
          "type": "CLOZE_TEST",
          "purpose": "PRACTICE",
          "contentList": [
            {
              "type": "SCRIPT",
              "uid": 1000019,
              "valid": true
            }
          ],
          "stems": [
            {
              "text": "It was a sunny {{1}} before the festival.\nLily: Look! Hanfu!\nGrandma: Yes, this is Hanfu.\n\nGrandma looked at the Hanfu carefully.\nGrandma: Oh no! A {{2}}.\nLily: Can we fix it?\n\nThey went to the study to find thread.\nLily: Here! Pink thread.\nGrandma: Good. Pink and white.\n\nGrandma started to {{3}} the tear.\nLily: Slow and careful.\nGrandma: Yes, slow and careful.\n\nThe Hanfu was {{4}}. Grandma held it up.\nLily: Yay! No tear!\nGrandma: Now, wear it.\n\nAt the festival, Lily wore her Hanfu {{5}}.\nLily: My Hanfu is pink and white.\nGrandma: Beautiful Hanfu.",
              "textAss": "Dialogue:0,0:00:0.00,0:00:2.35,Default,,0,0,0,,{\\k12}It{\\k18}was{\\k7}a{\\k41}sunny{\\k46}morning{\\k37}before{\\k9}the{\\k65}festival.\nDialogue:0,0:00:2.89,0:00:4.08,Default,,0,0,0,,{\\k43}Look!{\\k15}{\\k61}Hanfu!\nDialogue:0,0:00:4.18,0:00:6.49,Default,,0,0,0,,{\\k62}Yes,{\\k44}this{\\k17}is{\\k80}Hanfu.\nDialogue:0,0:00:7.59,0:00:9.66,Default,,0,0,0,,{\\k46}Grandma{\\k28}looked{\\k8}at{\\k12}the{\\k46}Hanfu{\\k67}carefully.\nDialogue:0,0:00:10.53,0:00:13.09,Default,,0,0,0,,{\\k8}Oh{\\k60}no!{\\k47}{\\k14}A{\\k62}tear.\nDialogue:0,0:00:13.22,0:00:14.98,Default,,0,0,0,,{\\k31}Can{\\k51}we{\\k46}fix{\\k45}it?\nDialogue:0,0:00:16.03,0:00:17.95,Default,,0,0,0,,{\\k12}They{\\k27}went{\\k9}to{\\k10}the{\\k38}study{\\k15}to{\\k31}find{\\k50}thread.\nDialogue:0,0:00:18.52,0:00:20.10,Default,,0,0,0,,{\\k55}Here!{\\k17}{\\k31}Pink{\\k55}thread.\nDialogue:0,0:00:20.20,0:00:22.15,Default,,0,0,0,,{\\k49}Good.{\\k42}{\\k31}Pink{\\k13}and{\\k60}white.\nDialogue:0,0:00:23.17,0:00:25.17,Default,,0,0,0,,{\\k52}Grandma{\\k42}started{\\k9}to{\\k35}sew{\\k10}the{\\k52}tear.\nDialogue:0,0:00:26.06,0:00:27.71,Default,,0,0,0,,{\\k65}Slow{\\k16}and{\\k65}careful.\nDialogue:0,0:00:27.81,0:00:30.63,Default,,0,0,0,,{\\k59}Yes,{\\k70}slow{\\k23}and{\\k68}careful.\nDialogue:0,0:00:31.65,0:00:33.12,Default,,0,0,0,,{\\k12}The{\\k47}Hanfu{\\k25}was{\\k63}fixed.\nDialogue:0,0:00:33.39,0:00:34.55,Default,,0,0,0,,{\\k55}Grandma{\\k23}held{\\k11}it{\\k27}up.\nDialogue:0,0:00:35.11,0:00:36.39,Default,,0,0,0,,{\\k44}Yay!{\\k18}{\\k26}No{\\k40}tear!\nDialogue:0,0:00:36.49,0:00:38.28,Default,,0,0,0,,{\\k63}Now,{\\k40}wear{\\k36}it.\nDialogue:0,0:00:39.40,0:00:42.65,Default,,0,0,0,,{\\k15}At{\\k10}the{\\k81}festival,{\\k42}Lily{\\k33}wore{\\k18}her{\\k52}Hanfu{\\k60}happily.\nDialogue:0,0:00:43.16,0:00:45.50,Default,,0,0,0,,{\\k24}My{\\k60}Hanfu{\\k30}is{\\k38}pink{\\k21}and{\\k40}white.\nDialogue:0,0:00:45.60,0:00:47.16,Default,,0,0,0,,{\\k63}Beautiful{\\k90}Hanfu.",
              "audioUrl": "https://track.timelywise.cn/audio/project/F83A0A8C96856BD914B8F203FC784600.mp3?auth_key=1782390358-wpd7dl067aev-0-43c44ea6d47a5f444a8416f6238d5f81",
              "styleId": 10,
              "imageUrl": "https://img.timelywise.cn/script/storyboard_sheet_frames/FC3F9B5745616522E111C831FBB6F4A8.webp?auth_key=1782390358-ezpwybynaafs-0-ccdc90bc7decc4906a2dcde50a8121bc",
              "imageKey": "script/storyboard_sheet_frames/FC3F9B5745616522E111C831FBB6F4A8.webp",
              "video": {
                "styleId": 10,
                "videoId": 2023962,
                "videoUrl": "https://video.timelywise.cn/visual_project/5/composed/5431EB0CC089FC01844001874C1FF28C.mp4?auth_key=1782390358-k5pp0tu3pxfa-0-594d599ac61d987e370d0a9ea040aa07",
                "videoKey": "visual_project/5/composed/5431EB0CC089FC01844001874C1FF28C.mp4",
                "duration": 35.37,
                "md5": "5431EB0CC089FC01844001874C1FF28C",
                "isMute": false,
                "ass": "Dialogue: 0,0:00:00.52,0:00:01.23,Default,,0,0,0,,{\\k71}Look!\nDialogue: 0,0:00:01.39,0:00:02.42,Default,,0,0,0,,{\\k103}Hanfu!\nDialogue: 0,0:00:02.82,0:00:05.46,Default,,0,0,0,,{\\k82}Yes,{\\k40}this{\\k16}is{\\k98}Hanfu.\nDialogue: 0,0:00:06.54,0:00:07.51,Default,,0,0,0,,{\\k17}Oh{\\k80}no!\nDialogue: 0,0:00:07.61,0:00:09.11,Default,,0,0,0,,{\\k21}A{\\k129}tear.\nDialogue: 0,0:00:09.21,0:00:10.28,Default,,0,0,0,,{\\k15}Can{\\k14}we{\\k35}fix{\\k43}it?\nDialogue: 0,0:00:13.93,0:00:14.61,Default,,0,0,0,,{\\k68}Here!\nDialogue: 0,0:00:15.06,0:00:15.98,Default,,0,0,0,,{\\k28}Pink{\\k63}thread.\nDialogue: 0,0:00:16.69,0:00:17.63,Default,,0,0,0,,{\\k94}Good.\nDialogue: 0,0:00:17.83,0:00:19.42,Default,,0,0,0,,{\\k55}Pink{\\k25}and{\\k76}white.\nDialogue: 0,0:00:19.67,0:00:21.13,Default,,0,0,0,,{\\k49}Slow{\\k21}and{\\k76}careful.\nDialogue: 0,0:00:21.23,0:00:23.67,Default,,0,0,0,,{\\k5}Yes,{\\k106}slow{\\k48}and{\\k78}careful.\nDialogue: 0,0:00:25.13,0:00:25.38,Default,,0,0,0,,{\\k25}Yay!\nDialogue: 0,0:00:25.48,0:00:27.03,Default,,0,0,0,,{\\k21}No{\\k122}tear!\nDialogue: 0,0:00:27.16,0:00:28.36,Default,,0,0,0,,{\\k38}Now,{\\k43}wear{\\k39}it.\nDialogue: 0,0:00:31.52,0:00:33.27,Default,,0,0,0,,{\\k23}My{\\k49}Hanfu{\\k20}is{\\k33}pink{\\k16}and{\\k34}white.\nDialogue: 0,0:00:33.59,0:00:35.16,Default,,0,0,0,,{\\k79}Beautiful{\\k78}Hanfu.",
                "translateAss": [
                  {
                    "lang": "zh",
                    "text": "Dialogue: 0,0:00:00.52,0:00:01.23,Default,,0,0,0,,看！\nDialogue: 0,0:00:01.39,0:00:02.42,Default,,0,0,0,,汉服！\nDialogue: 0,0:00:02.82,0:00:05.46,Default,,0,0,0,,没错，这就是汉服。\nDialogue: 0,0:00:06.54,0:00:07.51,Default,,0,0,0,,哦不好！\nDialogue: 0,0:00:07.61,0:00:09.11,Default,,0,0,0,,破了个口子。\nDialogue: 0,0:00:09.21,0:00:10.28,Default,,0,0,0,,我们还能修好吗？\nDialogue: 0,0:00:13.93,0:00:14.61,Default,,0,0,0,,这里！\nDialogue: 0,0:00:15.06,0:00:15.98,Default,,0,0,0,,粉色的线。\nDialogue: 0,0:00:16.69,0:00:17.63,Default,,0,0,0,,很好。\nDialogue: 0,0:00:17.83,0:00:19.42,Default,,0,0,0,,粉白相间。\nDialogue: 0,0:00:19.67,0:00:21.13,Default,,0,0,0,,慢慢来，仔细点。\nDialogue: 0,0:00:21.23,0:00:23.67,Default,,0,0,0,,对，慢慢来，仔细点。\nDialogue: 0,0:00:25.13,0:00:25.38,Default,,0,0,0,,耶！\nDialogue: 0,0:00:25.48,0:00:27.03,Default,,0,0,0,,没破洞了！\nDialogue: 0,0:00:27.16,0:00:28.36,Default,,0,0,0,,现在穿上它吧。\nDialogue: 0,0:00:31.52,0:00:33.27,Default,,0,0,0,,我的汉服是粉白相间的。\nDialogue: 0,0:00:33.59,0:00:35.16,Default,,0,0,0,,好美的汉服啊。"
                  }
                ]
              }
            }
          ],
          "options": [
            {
              "text": "sew",
              "positions": [
                3
              ],
              "explanation": [
                {
                  "lang": "en",
                  "text": "'sew' means to use a needle and thread to repair the tear. Grandma starts to sew the tear."
                },
                {
                  "lang": "zh",
                  "text": "'sew' 意思是使用针线修补破洞。奶奶开始缝补裂口。"
                }
              ]
            },
            {
              "text": "tear",
              "positions": [
                2
              ],
              "explanation": [
                {
                  "lang": "en",
                  "text": "'tear' is a hole or rip in the Hanfu that Grandma discovers. It is the problem they need to fix."
                },
                {
                  "lang": "zh",
                  "text": "'tear' 是汉服上的破洞或裂缝，奶奶发现了它。这是他们需要修补的问题。"
                }
              ]
            },
            {
              "text": "happily",
              "positions": [
                5
              ],
              "explanation": [
                {
                  "lang": "en",
                  "text": "'happily' describes how Lily wore her Hanfu at the festival – with joy and happiness."
                },
                {
                  "lang": "zh",
                  "text": "'happily' 描述了莉莉在节日里穿着汉服的状态——快乐而开心。"
                }
              ]
            },
            {
              "text": "morning",
              "positions": [
                1
              ],
              "explanation": [
                {
                  "lang": "en",
                  "text": "'morning' is the time of day when the story begins, indicating it was early in the day before the festival."
                },
                {
                  "lang": "zh",
                  "text": "'morning' 是一天中的早晨，故事开始的时间，表示节日前的清晨。"
                }
              ]
            },
            {
              "text": "fixed",
              "positions": [
                4
              ],
              "explanation": [
                {
                  "lang": "en",
                  "text": "'fixed' means repaired. After sewing, the Hanfu is no longer torn; it is fixed."
                },
                {
                  "lang": "zh",
                  "text": "'fixed' 意思是修好了。缝补之后，汉服不再有破洞，它被修好了。"
                }
              ]
            }
          ],
          "config": {
            "uid": 1274,
            "stemDisplay": "TEXT",
            "optionDisplay": "TEXT",
            "preTeaching": null,
            "stemAudio": true,
            "optionAudio": false,
            "questionAudio": null,
            "inputMode": "CHOICE",
            "highlight": null,
            "followSentence": true,
            "breakdownLevel": null,
            "optionCount": null,
            "errorCount": null
          },
          "guide": [
            {
              "lang": "en",
              "text": "Listen to the passage and read the context, then choose the correct words to fill in the blanks. You can tap to listen again."
            },
            {
              "lang": "zh",
              "text": "听短文并阅读上下文，选择正确的词填空。可点击再次听发音。"
            }
          ],
          "estimatedTime": 194.916,
          "access": "NORMAL"
        };

class ClozeTestA extends StatefulWidget {
  final QuizModel? data;
  final QuizPlayListener? listener;
  /// 完形填空A
  const ClozeTestA({super.key, this.data, this.listener});

  @override
  State<ClozeTestA> createState() => _ClozeTestAState();
}

class _ClozeTestAState extends State<ClozeTestA> with TickerProviderStateMixin{
  /// 日志
  QuizLogModel logModel = QuizLogModel();
  QuizLogStepModel logStep = QuizLogStepModel();
  /// 错误次数
  int errorCount = 0;

  QuizModelConfig quizModelConfig = QuizModelConfig();
  QuizModelStems? stemData;
  TipsVideoWidgetController? stemVideoController;

  AudioPlayerEx audioPlayerEx = AudioPlayerEx(businessKey: QuizAudioErrorMonitor.instance.businessKey);
  Duration _stemAudioDuration = Duration.zero;
  Duration _stemAudioPosition = Duration.zero;
  bool _stemAudioIsPlaying = false;
  double _stemAudioSpeed = 1.0;
  StreamSubscription<PlayerState>? _stemAudioStateSub;

  /// 段落
  List<ClozeTestDataParagraphModel> paragraphList = [];

  /// 选项
  List<ClozeTestOptionModel> optionList = [];

  /// 选中的单词 用作答案解析显示
  ClozeTestDataWordModel? selectWordData;
  /// 每道小题错误次数 正确之后清空
  int errorCountItem = 0;
  /// 每道小题可以错误的次数
  int errorCountItemMax = 2;


  String? audioFilePath;
  String? audioPath;

  /// 是否显示答案解析
  bool isShowAnswerAnalysis = false;

  bool backFlag = false;

  StreamSubscription<QuizStateType>? stateController;

  bool isDemo = true;

  /// 最近一次滚动的段落/句子下标（节流）
  int? _lastScrollParIndex;
  int? _lastScrollSenIndex;

  /// 是否有ass
  bool isHasAss = true;

  @override
  void initState() {
    super.initState();
    // widget.data = QuizModel.fromJson(test);

    logModel.exerciseId = widget.data?.uid;
    
    WidgetsBinding.instance.addPostFrameCallback((_) async{
      isDemo = QuizPlayConfig.of(context).isDemo;
      setParamData();
      stateListener();
      if (!isDemo) {
        await Future.delayed(const Duration(milliseconds: 500));
        try {
          await initAudio();
        } catch (_) {}
      }
      logModel.startTime = DateTime.now();
      if(mounted) widget.listener?.onStep?.call(logModel);
      logStep.startTime = DateTime.now();
    });
  }

  @override
  void dispose() {
    unawaited(stemVideoController?.release());
    for (final option in optionList) {
      unawaited(option.videoController?.release());
    }
    for (final paragraph in paragraphList) {
      for (final sentence in paragraph.sentences) {
        for (final word in sentence.words) {
          word.input?.dispose();
          word.focusNode?.dispose();
        }
      }
    }
    if(mounted){
      audioPlayerEx.dispose();
    }
    
    stateController?.cancel();
    _stemAudioStateSub?.cancel();
    super.dispose();
  }

  void stateListener() {
    if(isDemo) return;
    stateController = QuizPlayConfig.of(context).stateController?.stream.listen((state) async{
      if (state == QuizStateType.pauseAllState) {
        await audioPlayerEx.pause();
        await stemVideoController?.stopAndReset();
        await _stopAllOptionVideos();
        cleanAssColor();
      } 
    });
  }

  void setParamData(){
    if(widget.data == null) return;
    quizModelConfig = widget.data!.config??QuizModelConfig();
    QuizModelStems? stem = widget.data?.stems?.first;
    if(stem == null) return;
    stemData = stem;
    stemVideoController = quizModelConfig.stemIsVideo && !isDemo ? TipsVideoWidgetController() : null;
    audioFilePath = stem.audioFileUrl;
    audioPath = stem.audioUrl;
    if((audioFilePath??"").isEmpty && (audioPath??"").isEmpty && !quizModelConfig.stemIsVideo) {
      quizModelConfig.stemAudio = false;
    }
    String? stemText = stem.text;
    if(stemText == null) return;

    List<TextOptionModel> textOptionModels = [];
    for(QuizModelOptions? item in widget.data?.options??[]){
      if(item == null) continue;
      textOptionModels.add(TextOptionModel(
        item.positions?.first??0,
        item.text??"",
      ));
    }

    /// 是否有ass
    isHasAss = stem.textAss?.isNotEmpty??false;

    /// 段落
    List<SubtitlesParagraphModel> parseAssParagraph = KaraokeSubtitlesUtils.parseAssParagraph(
      stemText, 
      stem.textAss, 
      options: textOptionModels,
    );
    paragraphList.clear();
    for(int i = 0; i < parseAssParagraph.length; i++){
      List<SubtitlesSentenceModel> assSentences = parseAssParagraph[i].sentences;

      List<ClozeTestDataSentenceModel> sentences = [];

      for(int j = 0; j < assSentences.length; j++){
        List<AssBlankSubtitle> blankWords = assSentences[j].blankWords;

        List<ClozeTestDataWordModel> words = [];

        for(int t = 0; t < blankWords.length; t++){

          QuizModelOptions? fill;
          if(blankWords[t].isCloze){
            String itemText = blankWords[t].text;
            String numberStr = itemText.substring(2, itemText.length - 2);
            fill = getFillOptionText(int.tryParse(numberStr));
            if(fill == null) continue;
          }

          words.add(ClozeTestDataWordModel(
            word: blankWords[t],
            wordIndex: t,
            sentenceIndex: j,
            paragraphIndex: i,
            correctAnswer: fill?.text,
            answerAnalysis: fill?.explanation,
            input: !isDemo && quizModelConfig.isTyping ? TextEditingController() : null,
            focusNode: !isDemo && quizModelConfig.isTyping ? FocusNode() : null,
            key: !isDemo ? GlobalKey() : null,
          ));

        }

        sentences.add(ClozeTestDataSentenceModel(
          words: words,
          sentenceIndex: j,
          show: !(quizModelConfig.followSentence??false),
          startTime: assSentences[j].sentenceStartTime,
          endTime: assSentences[j].sentenceEndTime,
        ));

      }

      paragraphList.add(ClozeTestDataParagraphModel(
        sentences: sentences,
        paragraphIndex: i,
      ));
    }

    List<QuizModelOptions?> options = widget.data?.options??[];
    for(int i = 0; i < options.length; i++){
      if(options[i] == null) continue;
      optionList.add(ClozeTestOptionModel(
        option: options[i]?.text??"",
        position: options[i]?.positions?.first??0,
        audio: options[i]?.audioUrl,
        audioFile: options[i]?.audioFileUrl,
        image: options[i]?.imageUrl,
        video: options[i]?.video,
        videoController: quizModelConfig.optionIsVideo && !isDemo ? TipsVideoWidgetController() : null,
        key: !isDemo ? GlobalKey() : null
      ));
    }
    optionList.shuffle();
    setShowNextSentence();
  }



  Future<void> initAudio() async{
    if(QuizPlayConfig.of(context).isDemo) return;
    if(quizModelConfig.stemIsVideo) return;
    double playSpeed = QuizPlayConfig.of(context).playSpeed;
    _stemAudioSpeed = playSpeed;
    if(audioFilePath == null && audioPath == null) return;
    await audioPlayerEx.setAudioContext();
    audioPlayerEx.setReleaseMode(ReleaseMode.stop);
    audioPlayerEx.setPlaybackRate(playSpeed);

    audioPlayerEx.onPositionChanged.listen((position) async{
      _stemAudioPosition = position;
      if (_stemAudioDuration == Duration.zero) {
        final d = await audioPlayerEx.getDuration();
        _stemAudioDuration = d ?? Duration.zero;
      }
      assColorant(position);
    });
    _stemAudioStateSub?.cancel();
    _stemAudioStateSub = audioPlayerEx.onPlayerStateChanged.listen((state) {
      _stemAudioIsPlaying = state == PlayerState.playing;
      if (mounted) setState(() {});
    });
    try {
      if(audioFilePath != null){
        await audioPlayerEx.setSource(DeviceFileSource(audioFilePath!));
      }else if(audioPath != null){
        await audioPlayerEx.setSource(UrlSource(audioPath!));
      }
    } catch (_) {}
    final d = await audioPlayerEx.getDuration();
    _stemAudioDuration = d ?? Duration.zero;

    
    if(mounted) setState(() {});
  }

  Future<void> _stopAllOptionVideos({ClozeTestOptionModel? except}) async{
    for (final option in optionList) {
      if (option != except) {
        await option.videoController?.stopAndReset();
      }
      option.isPlaying = false;
    }
    if(mounted) setState(() {});
  }

  Future<void> _prepareStemVideoPlay() async{
    await audioPlayerEx.pause();
    cleanAssColor();
    await _stopAllOptionVideos();
  }

  Future<void> _prepareOptionVideoPlay(ClozeTestOptionModel data) async{
    await audioPlayerEx.pause();
    cleanAssColor();
    await stemVideoController?.stopAndReset();
    await _stopAllOptionVideos(except: data);
  }

  Future<void> _playOptionVideo(ClozeTestOptionModel data) async{
    await _prepareOptionVideoPlay(data);
    data.isPlaying = true;
    if(mounted) setState(() {});
    try {
      await data.videoController?.playOnce();
    } finally {
      data.isPlaying = false;
      if(mounted) setState(() {});
    }
  }

  void assColorant(Duration position) async{
    if(audioPlayerEx.state != PlayerState.playing) return;
    if(position.inMilliseconds == 0) return;
    int mill = position.inMilliseconds;

    for(int i = 0; i < paragraphList.length; i++){
      List<ClozeTestDataSentenceModel> sentenceList = paragraphList[i].sentences;

      for(int j = 0; j < sentenceList.length; j++){
        List<ClozeTestDataWordModel> words = sentenceList[j].words;

        for (int t = 0; t < words.length; t++) {
          if (mill > words[t].word.startTime && mill <= words[t].word.endTime) {
            words[t].word.isRead = true;
          } else {
            words[t].word.isRead = false;
          }
        }
        
        if(mill >= (sentenceList[j].startTime??0) && mill <= (sentenceList[j].endTime??0)){
          sentenceList[j].isReadSelect = true;
          // 进入新句子时滚动到该句子（节流）
          if (_lastScrollParIndex != i || _lastScrollSenIndex != j) {
            scrollToSentence(i, j);
          }
        }else{
          sentenceList[j].isReadSelect = false;
        }

      }

    }

    if(mounted) setState(() {});
  }


  void cleanAssColor(){

    for(int i = 0; i < paragraphList.length; i++){
      List<ClozeTestDataSentenceModel> sentenceList = paragraphList[i].sentences;

      for(int j = 0; j < sentenceList.length; j++){
        sentenceList[j].isReadSelect = false;
        List<ClozeTestDataWordModel> words = sentenceList[j].words;
        for (int t = 0; t < words.length; t++) {
          words[t].word.isRead = false;
        }
      }
    }


    if(mounted) setState(() {});
  }

  QuizModelOptions? getFillOptionText(int? n){
    if(n == null) return null;
    List<QuizModelOptions?> options = widget.data?.options??[];
    if(options.isEmpty) return null;
    for(int i = 0; i < options.length; i++){
      if(options[i] == null) continue;
      List<int?> pos = options[i]!.positions??[];
      if(pos.isEmpty) continue;
      if(pos.first == null) continue;
      if(n == pos.first){
        return options[i];
      }
    }
    return null;
  }


  /// 获取是否有未完成的
  bool getNotComplete(){

    for(int i = 0; i < paragraphList.length; i++){
      List<ClozeTestDataSentenceModel> sentenceList = paragraphList[i].sentences;

      for(int j = 0; j < sentenceList.length; j++){
        List<ClozeTestDataWordModel> words = sentenceList[j].words;
        for (int t = 0; t < words.length; t++) {
          if(words[t].word.isCloze && !words[t].isComplete){
            return true;
          }
        }
      }
    }

    return false;
  }
  
  void _onPanStart(DragStartDetails details, ClozeTestOptionModel data) async{
    selectWordData = null;
    data.isMove = true;
    

    if(mounted) setState(() {});
    if(quizModelConfig.optionIsVideo){
      unawaited(_playOptionVideo(data));
    }else if(quizModelConfig.optionAudio??true){
      SingletonPlayFileOrNet.playFileOrNet(
        filePath: data.audioFile,
        url: data.audio,
        playbackRate: QuizPlayConfig.of(context).playSpeed,
        isMain: false,
      );
    }
  }

  void _onPanUpdate(DragUpdateDetails details, ClozeTestOptionModel data) {
    
    data.offset += details.delta;
    cleanEnterStatus();
    if(mounted) setState(() {});
    ClozeTestDataWordModel? resp = getEnterTheRange(data);
    if(resp == null) return;
    resp.isWillAccept = true;

    if(mounted) setState(() {});
  }

  void _onPanEnd(ClozeTestOptionModel data){
    ClozeTestDataWordModel? resp = getEnterTheRange(data);
    if(resp == null) {// 没有进入填空返回 返回
      optionBackLoacl(data);
      return;
    }
    /// 进入范围 
    RenderBox? respRen = resp.key?.currentContext?.findRenderObject() as RenderBox?;
    RenderBox? dataRen = data.key?.currentContext?.findRenderObject() as RenderBox?;
    if (respRen == null || dataRen == null) return;
    Offset respRenOffset = respRen.localToGlobal(Offset.zero);
    Offset dataGlobalOffset = dataRen.localToGlobal(Offset.zero);
    Offset offset = respRenOffset - dataGlobalOffset;
    double dataH = dataRen.size.height;
    double dataW = dataRen.size.height;
    double respH = respRen.size.height;
    double respW = respRen.size.height;
    AnimationUtils.toOffset(
      begin: data.offset,
      end: offset,
      milliseconds: 50,
      that: this,
      onUpdate: (p0, p1) {
        data.offset = p0 - Offset((dataW - respW) / 2, (dataH - respH) / 2);
        if(mounted) setState(() {});
        return mounted;
      },
      onCompleted: () {
        resp.isWillAccept = false;
        
        resp.fillStr = data.option;

        if(mounted) setState(() {});

        checkBlank(resp.paragraphIndex, resp.sentenceIndex, resp.wordIndex, data, trigger: QuizLogTrigger.drag);
      },
    );
  }

  void optionBackLoacl(ClozeTestOptionModel data, {int milliseconds = 200}){
    AnimationUtils.toOffset(
      begin: data.offset,
      end: data.initOffset,
      that: this,
      milliseconds: milliseconds,
      onUpdate: (p0, p1) {
        data.offset = p0;
        if(mounted) setState(() {});
        return mounted;
      },
      onCompleted: () {
        data.isMove = false;
        if(mounted) setState(() {});
      },
    );
  }

  /// 判断答案
  Future<void> checkBlank(int paragraphIndex, int sentenceIndex, int wordIndex, ClozeTestOptionModel? data, {String trigger = QuizLogTrigger.click}) async{
    ClozeTestDataWordModel resp = paragraphList[paragraphIndex].sentences[sentenceIndex].words[wordIndex];

    double playSpeed = QuizPlayConfig.of(context).playSpeed;

    data?.isFill = true;
    data?.isGreen = false;

    logStep.endTime = DateTime.now();
    logStep.trigger = trigger;
    logStep.details = QuizLogStepDetails(
      target: resp.correctAnswer,
      match: resp.fillStr,
    );
    logModel.steps.add(logStep.copyWith());
    if(mounted) widget.listener?.onStep?.call(logModel);
    logStep.startTime = DateTime.now();
    
    if(resp.fillStr == resp.correctAnswer){//正确
      errorCountItem = 0;
      resp.isComplete = true;
      data?.isComplete = true;
      resp.answerStatus = 1;
      if(mounted) setState(() {});

      await AssetAudioUtils.playBingo(isPlay: !isDemo);

      resp.answerStatus = -1;
     
      if(mounted) setState(() {});

      setShowNextSentence();

      if(!getNotComplete()){
        if(!quizModelConfig.stemIsVideo){
          try {
            await audioPlayerEx.playFileOrNet(
              filePath: audioFilePath,
              url: audioPath,
              playbackRate: playSpeed,
            );
          } catch (_) {}
        }
      }

      optionList.remove(data);
      if(mounted) setState(() {});

      
      
    }else{ //错误
      
      resp.answerStatus = 0;
      if(mounted) setState(() {});

      await AssetAudioUtils.playErr(isPlay: !isDemo);

      
      errorCount ++;
      if(mounted) widget.listener?.onErrorCount?.call(errorCount);
      errorCountItem ++;
      if(errorCountItem >= errorCountItemMax){
        errorCountItem = 0;
        selectWordData = resp;
        showAnswerAnalysis();
        /// 把正确答案设置为绿色
        for(int i = 0; i < optionList.length; i++){
          if(optionList[i].option == resp.correctAnswer){
            optionList[i].isGreen = true;
          }else{
            optionList[i].isGreen = false;
          }
        }
      }

      resp.fillStr = null;
      resp.answerStatus = -1;
      resp.input?.clear();
      if(mounted) setState(() {});
      
      if(data != null){
        data.isFill = false;
        optionBackLoacl(data);
      }
      
      if(quizModelConfig.isTyping){
        await Future.delayed(const Duration(milliseconds: 500));
        resp.focusNode?.requestFocus();
      }
      

    }

  }

  /// 弹出答案解析
  void showAnswerAnalysis(){
    isShowAnswerAnalysis = true;
    unawaited(stemVideoController?.stopAndReset());
    unawaited(_stopAllOptionVideos());
    if(mounted) setState(() {});
  }

  void _closeBottomSheet({bool refresh = true}) {
    isShowAnswerAnalysis = false;
    selectWordData = null;
    if(!refresh) return;
    if(mounted) setState(() {});
  }

  /// 清除进入范围的状态
  void cleanEnterStatus(){
    for(int i = 0; i < paragraphList.length; i++){
      List<ClozeTestDataSentenceModel> sentenceList = paragraphList[i].sentences;

      for(int j = 0; j < sentenceList.length; j++){
        List<ClozeTestDataWordModel> words = sentenceList[j].words;
        for (int t = 0; t < words.length; t++) {
          words[t].isWillAccept = false;
        }
      }
    }

  }

  /// 是否进入范围
  ClozeTestDataWordModel? getEnterTheRange(ClozeTestOptionModel data){
    RenderBox? dataRen = data.key?.currentContext?.findRenderObject() as RenderBox?;
    if (dataRen == null) return null;
    final dataRenRect = data.offset & dataRen.size;

    for(int i = 0; i < paragraphList.length; i++){
      List<ClozeTestDataSentenceModel> sentenceList = paragraphList[i].sentences;

      for(int j = 0; j < sentenceList.length; j++){
        if(!sentenceList[j].show) continue;
        List<ClozeTestDataWordModel> words = sentenceList[j].words;
        for (int t = 0; t < words.length; t++) {
          if(!words[t].word.isCloze) continue;
          if(words[t].isComplete) continue;
          RenderBox? itemRen = words[t].key?.currentContext?.findRenderObject() as RenderBox?;
          if(itemRen == null) continue;
          final itemRenOffsetInDataRen = dataRen.globalToLocal(
            itemRen.localToGlobal(Offset.zero),
          );
          final itemRenRect = itemRenOffsetInDataRen & itemRen.size;
          if (dataRenRect.overlaps(itemRenRect)) {
            return words[t];
          }

        }
      }
    }


    return null;
  }

  /// 查找本行以下是否有未完成的句子，如果有，设置show为true，直到遇见没有完成的
  /// 只有当当前行的所有填空都完成后，才会显示下一行
  void setShowNextSentence(){
    try {
      bool hasUpdated = false;
      for(int i = 0; i < paragraphList.length; i++){
        List<ClozeTestDataSentenceModel> sentenceList = paragraphList[i].sentences;
        for(int j = 0; j < sentenceList.length; j++){
          List<ClozeTestDataWordModel> words = sentenceList[j].words;
          bool shouldShow = false;

          for (int t = 0; t < words.length; t++) {
            if(!words[t].word.isCloze) {
              shouldShow = true;
              continue;
            }
            if(!words[t].isComplete) {
              shouldShow = true;
              if (sentenceList[j].show != shouldShow) {
                sentenceList[j].show = shouldShow;
                hasUpdated = true;
              }
              scrollToSentence(i, j);
              if(hasUpdated && mounted) setState(() {});
              return;
            }
          }
          if (sentenceList[j].show != shouldShow) {
            sentenceList[j].show = shouldShow;
            hasUpdated = true;
          }
        }
      }
      if(hasUpdated && mounted) setState(() {});
    } catch (_) {}
    
  }


  /// 点击某一行
  Future<void> onTapSentence(ClozeTestDataSentenceModel model) async{
    cleanAssColor();

    if(getNotComplete()) return;
    if(quizModelConfig.stemIsVideo) return;

    model.isReadSelect = true;
    if(mounted) setState(() {});
    await audioPlayerEx.seek(Duration(milliseconds: model.startTime??0));
    await audioPlayerEx.resume();
    
  }

  /// 滚动到指定句子
  Future<void> scrollToSentence(int parIndex, int senIndex) async{
    if(!mounted) return;
    if(QuizPlayConfig.of(context).isDemo) return;
    if(!isHasAss) return;
    if(parIndex < 0 || parIndex >= paragraphList.length) return;
    if(senIndex < 0 || senIndex >= paragraphList[parIndex].sentences.length) return;

    final BuildContext? ctx = paragraphList[parIndex].sentences[senIndex].key.currentContext;
    if (ctx != null) {
      try {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 300),
          alignment: 0.5,
        );
      } catch (_) {}
    }
    _lastScrollParIndex = parIndex;
    _lastScrollSenIndex = senIndex;
  }

  @override
  Widget build(BuildContext context) {
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
    
    return Container(
      padding: EdgeInsets.all(24.wMin),
      margin: EdgeInsets.only(
        bottom: MediaQuery.of(context).padding.bottom,
        left: MediaQuery.of(context).padding.left,
        right: MediaQuery.of(context).padding.right,
      ),
      child: Column(children: [
      
        Expanded(
          child: Row(
            children: [
              _buildStemWidget(),
              Container(width: 2.wMin, color: quizPlayStyle.cBorderSecondary),
              _buildOptionsWidget(),
            ],
          ),
        ),
        if(!getNotComplete())
        _buildBottomPlayerController(),
      ],),
    );
  }


  Widget _buildOptionsWidget(){
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;

    return Expanded(
      flex: 40,
      child: LayoutBuilder(
        builder: (context, constraints) {
          double maxHeight = constraints.maxHeight;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                height: maxHeight,
                margin: EdgeInsets.symmetric(horizontal: 24.wMin),
                child: Column(
                  children: [
                    Visibility(
                      visible: getNotComplete() && quizModelConfig.isChoice,
                      child: Expanded(
                        child: SizedBox(
                          width: double.infinity,
                          child: SingleChildScrollView(
                            padding: EdgeInsets.symmetric(vertical: 10.wMin),
                            clipBehavior: Clip.none,
                            child: SizedBox(
                              width: double.infinity,
                              child: Column(
                                spacing: 32.wMin,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: List.generate(optionList.length, (index){
                                  return optionItemWidget(optionList[index]);
                                }),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Visibility(
                      visible: !getNotComplete(),
                      child: const Expanded(
                        child: CompleterTipsTextWidget(),
                      ),
                    ),
                    Visibility(
                      visible: !getNotComplete(),
                      child: ButtonWidget(
                        width: double.infinity,
                        height: 80.wMin,
                        borderRadius: 8.wMin,
                        text: "完成",
                        color: quizPlayStyle.cBgBrand,
                        fontColor: quizPlayStyle.cInverseTextLight,
                        fontSize: 32.wMin,
                        fontWeight: FontWeight.w500,
                        sclae: 1.01,
                        testId: '${widget.data?.type ?? 'unknown'}_next_button',
                        testLabel: '完成',
                        onTap: () {
                          if(mounted) FocusScope.of(context).unfocus();
                          unawaited(stemVideoController?.stopAndReset());
                          unawaited(_stopAllOptionVideos());
                          logModel.endTime = DateTime.now();
                          widget.listener?.onFinish?.call(logModel);
                        },
                      ),
                    ),
                  ],
                ),
              ),
              AnimatedPositioned(
                duration: const Duration(milliseconds: 200),
                left: 0,
                right: 0,
                bottom: isShowAnswerAnalysis ? 0 : -maxHeight - 300.wMin,
                child: TapScaleWidget(
                  scale: 1,
                  onTap: () {
                    _closeBottomSheet();
                  },
                  child: AnswerAnalysisWidget(
                    height: !quizModelConfig.isChoice ? maxHeight : null,
                    boxMaxHeight: maxHeight,
                    correctAnswer: selectWordData?.correctAnswer,
                    answerAnalysis: selectWordData?.answerAnalysis,
                    overlayTestId: '${widget.data?.type ?? 'unknown'}_overlay_mask',
                    overlayTestLabel: '遮罩',
                    closeTestId: '${widget.data?.type ?? 'unknown'}_close_button',
                    closeTestLabel: '关闭',
                    onClose: () {
                      _closeBottomSheet();
                    },
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget optionItemWidget(ClozeTestOptionModel data){
    if (isDemo) {
      return optionItemDragWidget(data);
    }
    
    return TestBoxWidget(
      id: '${widget.data?.type ?? 'unknown'}_option_drag_item_${data.position}',
      label: data.option,
      child: GestureDetector(
        key: data.key,
        onPanStart: data.isFill ? null : (details) => _onPanStart(details, data),
        onPanUpdate: data.isFill ? null : (details) => _onPanUpdate(details, data),
        onPanEnd: (details) => _onPanEnd(data),
        child: Transform.translate(
          offset: data.offset,
          child: optionItemDragWidget(data),
        ),
      ),
    );
  }

  Widget optionItemDragWidget(ClozeTestOptionModel data){
    QuizPlayStyle style = QuizPlayConfig.of(context).quizPlayStyle;

    final String? packageFont = Theme.of(context).textTheme.bodyMedium?.fontFamily;

    Color borderColor = style.cBorderSecondary;
    if(data.isGreen){
      borderColor = style.cFeedbackSuccessBorder;
    }
    if(data.isMove){
      borderColor = style.cFeedbackInfoBorder;
    }

    TextStyle textStyle = TextStyle(
      fontSize: 46.wMin * style.fontSizeMultiple,
      color: data.isGreen ? style.cFeedbackSuccessText : style.cTextPrimary,
      fontWeight: FontWeight.w600,
      fontFamily: packageFont,
    );
    return Opacity(
      opacity: data.isFill ? 0 : 1,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12.wMin, vertical: 10.wMin),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10.wMin),
          color: style.cSurfaceTertiary,
          border: Border.all(
            color: borderColor,
            width: 2.wMin,
          ),
        ),
        child: quizModelConfig.optionIsVideo
            ? SizedBox(
                width: 140.wMin,
                height: 140.wMin,
                child: TipsVideoWidget(
                  posterPath: (data.image?.trim().isNotEmpty ?? false)
                      ? data.image!.trim()
                      : "",
                  videoPath: data.video?.videoFileUrl ?? data.video?.videoUrl ?? "",
                  autoPlayMuted: data.video?.isMute ?? false,
                  width: 140.wMin,
                  height: 140.wMin,
                  showLight: false,
                  controller: data.videoController,
                  startSeconds: data.video?.startSeconds,
                  endSeconds: data.video?.endSeconds,
                  lines: data.video?.lines,
                  ass: data.video?.ass,
                  translateAss: data.video?.chineseTranslateAss,
                  enableInternalTapToPlay: false,
                  onWillPlay: () async{
                    await _prepareOptionVideoPlay(data);
                  },
                  onPlayingChanged: (playing) {
                    data.isPlaying = playing;
                    if(mounted) setState(() {});
                  },
                ),
              )
            : Text(data.option, style: textStyle),
      ),
    );
  }

    // paragraphList
  Widget _buildStemWidget(){
    return Expanded(
      flex: 60,
      child: SizedBox(
        width: double.infinity,
        height: double.infinity,
        child: SingleChildScrollView(
          padding: EdgeInsets.all(32.wMin),
          child: Column(
            spacing: 16.wMin,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Visibility(
                visible: quizModelConfig.stemIsVideo,
                child: Center(
                  child: Container(
                    margin: EdgeInsets.only(bottom: 24.wMin),
                    child: TipsVideoWidget(
                      posterPath: (stemData?.imageUrl?.trim().isNotEmpty ?? false)
                          ? stemData!.imageUrl!.trim()
                          : "",
                      videoPath: stemData?.video?.videoFileUrl ?? stemData?.video?.videoUrl ?? "",
                      autoPlayMuted: stemData?.video?.isMute ?? false,
                      width: 280.wMin,
                      height: 280.wMin,
                      glossList: stemData?.gloss,
                      startSeconds: stemData?.video?.startSeconds,
                      endSeconds: stemData?.video?.endSeconds,
                      lines: stemData?.video?.lines,
                      ass: stemData?.video?.ass,
                      translateAss: stemData?.video?.chineseTranslateAss,
                      controller: stemVideoController,
                      onWillPlay: _prepareStemVideoPlay,
                    ),
                  ),
                ),
              ),
              ...List.generate(paragraphList.length, (paragrapIndex){
                return _buildStemSentenceWidget(paragraphList[paragrapIndex]);
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomPlayerController() {
    final style = QuizPlayConfig.of(context).quizPlayStyle;
    final showPageTypeButton =
        QuizPlayConfig.of(context).listener?.onPageTypeTap != null;
    return Visibility(
      visible: !quizModelConfig.stemIsVideo,
      child: Container(
        padding: EdgeInsets.all(24.wMin),
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: style.cBorderSecondary,
              width: 2.wMin,
            ),
          ),
        ),
        child: vp.PlayerControllerWidget(
          style: vp.PlayerControllerStyle(
            cSurfaceLayerElevated: style.cSurfaceLayerElevated,
            cBorderDark: style.cBorderDark,
            cBorderDefault: style.cBorderDefault,
            cBorderPrimary: style.cBorderPrimary,
            cFeedbackInfoBackground: style.cFeedbackInfoBackground,
            cSurfaceBrand: style.cSurfaceBrand,
            cSurfacePlayerBackground: style.cSurfacePlayerBackground,
            cSurfacePlayerOverlay: style.cSurfacePlayerOverlay,
            cTextBrand: style.cTextBrand,
            cTextPrimary: style.cTextPrimary,
            cTextSecondary: style.cTextSecondary,
            cTextTertiary: style.cTextTertiary,
          ),
          playerConfig: vp.PlayerControllerConfig(
            isPlaying: _stemAudioIsPlaying,
            duration: _stemAudioDuration,
            position: _stemAudioPosition,
            isShowPreviousNext: false,
            isShowPreviousNextSentence: false,
            onPlayPause: (playing) async {
              if (getNotComplete()) return;
              if (playing) {
                await audioPlayerEx.resume();
              } else {
                await audioPlayerEx.pause();
              }
              if (mounted) setState(() {});
            },
            onSeek: (position) async {
              await audioPlayerEx.seek(position);
            },
          ),
          speedMultiplierConfig: vp.PlayerControllerSpeedMultiplierConfig(
            isShowSpeedMultiplier: true,
            speedMultiplier: _stemAudioSpeed,
            speedList: QuizPlayConfig.of(context).playSpeedList,
            onSpeedMultiplierChange: (value) async {
              _stemAudioSpeed = value;
              await audioPlayerEx.setPlaybackRate(value);
              if (mounted) setState(() {});
            },
          ),
          customCenterWidget:
              showPageTypeButton ? const PlayerPageTypeButton(testLabel: '练') : null,
        ),
      ),
    );
  }


  Widget _buildStemSentenceWidget(ClozeTestDataParagraphModel paragrap){
  
    return Wrap(
      runSpacing: 16.wMin,
      children: _buildGetStemSentenceWidgets(paragrap),
    );
  }

  List<Widget> _buildGetStemSentenceWidgets(ClozeTestDataParagraphModel paragrap){
    List<ClozeTestDataSentenceModel> sentences = paragrap.sentences;
    List<Widget> widgets = [];
    for(int i = 0; i < sentences.length; i++){
      List<ClozeTestDataWordModel> words = sentences[i].words;

      for(int j = 0; j < words.length; j++){
        if(j == 0) {
          widgets.add(Container(width: 10.wMin, key: sentences[i].key));
        }

        if(words[j].word.isCloze){
          widgets.add(_buildStemItemSpaceWidget(sentences[i], words[j]));
        }else{
          widgets.add(_buildStemItemTextWidget(sentences[i], words[j]));
        }

      }
    }

    return widgets;
  }


  /// 题干中的单词
  Widget _buildStemItemTextWidget(ClozeTestDataSentenceModel sentence, ClozeTestDataWordModel model){
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
    return TapScaleWidget(
      onTap: () {
        onTapSentence(sentence);
      },
      testId: '${widget.data?.type ?? 'unknown'}_option_${model.wordIndex}',
      testLabel: model.word.text,
      scale: 1,
      child: AnimatedOpacity(
        opacity: sentence.show ? 1 : 0.65,
        duration: const Duration(milliseconds: 100),
        child: Container(
          color: quizPlayStyle.cTextBrand.withValues(alpha: sentence.isReadSelect ? 0.2 : 0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                model.word.leftSpace,
                style: TextStyle(
                  fontSize: 48.wMin * quizPlayStyle.fontSizeMultiple,
                  color: quizPlayStyle.cTextPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 100),
                // height: 80.wMin * quizPlayStyle.fontSizeMultiple,
                alignment: Alignment.center,
                color: model.word.isRead ? quizPlayStyle.cTextBrand.withValues(alpha: 0.8) : null,
                child: Text(
                  model.word.text,
                  style: TextStyle(
                    fontSize: 48.wMin * quizPlayStyle.fontSizeMultiple,
                    color: quizPlayStyle.cTextPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Text(
                model.word.rightSpace,
                style: TextStyle(
                  fontSize: 48.wMin * quizPlayStyle.fontSizeMultiple,
                  color: quizPlayStyle.cTextPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 题干中的空格
  Widget _buildStemItemSpaceWidget(ClozeTestDataSentenceModel sentence, ClozeTestDataWordModel word){
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
    Color borderColor = quizPlayStyle.cBorderTertiary;
    Color textColor = quizPlayStyle.cTextPrimary;

    if(word.answerStatus == 0){
      borderColor = quizPlayStyle.cSurfaceError;
      textColor = quizPlayStyle.cSurfaceError;
    }else if(word.answerStatus == 1){
      borderColor = quizPlayStyle.cSurfaceSuccess;
      textColor = quizPlayStyle.cSurfaceSuccess;
    }

    if(word.isWillAccept){
      borderColor = quizPlayStyle.cSurfaceBrand;
    }


    TextStyle textStyle = TextStyle(
      fontSize: 48.wMin * quizPlayStyle.fontSizeMultiple,
      color: textColor,
      fontWeight: FontWeight.w500,
    );

    Widget cententWidget = Container();
      if(isDemo || !quizModelConfig.isTyping){
      cententWidget = Container(
        // height: 80.wMin ,
        alignment: Alignment.center,
        padding: EdgeInsets.symmetric(horizontal: 10.wMin),
        constraints: BoxConstraints(
          minWidth: 240.wMin,
        ),
        child: Text(word.fillStr??"", style: textStyle),
      );
    }else {
      cententWidget = IntrinsicWidth(
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 10.wMin),
          // height: 80.wMin,
          alignment: Alignment.center,
          constraints: BoxConstraints(
            minWidth: 240.wMin,
            maxWidth: 500.wMin,
          ),
          child: TestBoxWidget(
            id: '${widget.data?.type ?? 'unknown'}_blank_input_${word.paragraphIndex}_${word.sentenceIndex}_${word.wordIndex}',
            label: word.correctAnswer ?? word.word.text,
            child: TextField(
              style: textStyle,
              controller: word.input,
              focusNode: word.focusNode,
              textAlign: TextAlign.center,
              textAlignVertical: TextAlignVertical.center,
              textInputAction: TextInputAction.done,
              enabled: !QuizPlayConfig.of(context).isDemo && !word.isComplete,
              inputFormatters: [
                InputFilterUtils.getEnglishNumberAndSymbol(),
              ],
              decoration: const InputDecoration(
                isDense: true,
                counterText: "",
                border: InputBorder.none,
                focusedBorder: InputBorder.none,
                enabledBorder: InputBorder.none,
              ),
              onChanged: (value) {
                word.fillStr = value;
                if(mounted) setState(() {});
              },
              onSubmitted: (value) {
                if(value.isEmpty) return;
                checkBlank(word.paragraphIndex, word.sentenceIndex, word.wordIndex, null, trigger: QuizLogTrigger.keyboard);
              },
            ),
          ),
        ),
      );
    }

    return IntrinsicWidth(
      child: TapScaleWidget(
        onTap: () {
          if(!word.isComplete) return;
          if(selectWordData == word) return;
          selectWordData = word;
          showAnswerAnalysis();
          if(mounted) setState(() {});
        },
        testId: '${widget.data?.type ?? 'unknown'}_blank_slot_${word.wordIndex}',
        testLabel: word.correctAnswer ?? word.word.text,
        scale: 1,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 100),
          opacity: sentence.show ? 1 : 0.65,
          child: Container(
            color: quizPlayStyle.cTextBrand.withValues(alpha: sentence.isReadSelect ? 0.2 : 0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(word.word.leftSpace, style: textStyle),
                Container(
                  key: word.key,
                  child: ErrShakeWidget(
                    shakeOffset: 5,
                    scaleOneTime: false,
                    shakeCount: 2,
                    showAnimation: true,
                    shakeDuration: const Duration(milliseconds: 200),
                    shake: word.answerStatus == 0,
                    scale: false,
                    child: AnimatedScale(
                      duration: const Duration(milliseconds: 200),
                      scale: word.isWillAccept ? 1.03 : 1,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6.wMin),
                          color: quizPlayStyle.cSurfaceTertiary.withValues(alpha: selectWordData == word ? 1 : 0.6),
                        ),
                        child: DottedBorder(
                          borderType: BorderType.RRect,
                          radius: Radius.circular(6.wMin),
                          dashPattern: [5.wMin, 5.wMin],
                          padding: EdgeInsets.zero,
                          strokeCap: StrokeCap.round,
                          strokeWidth: 2.wMin,
                          color: borderColor,
                          child: Stack(
                            children: [
                              Container(
                                color: quizPlayStyle.cTextBrand.withValues(alpha: word.word.isRead ? 0.8 : 0),
                                child: cententWidget,
                              ),
                              Visibility(
                                visible: word.isComplete,
                                child: Positioned(
                                  right: 1.wMin,
                                  top: 1.wMin,
                                  child: Container(
                                    padding: EdgeInsets.symmetric(horizontal: 4.wMin),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.only(
                                        topLeft: Radius.circular(2.wMin),
                                        bottomRight: Radius.circular(2.wMin),
                                        topRight: Radius.circular(6.wMin),
                                        bottomLeft: Radius.circular(6.wMin),
                                      ),
                                      color: quizPlayStyle.cSurfaceQuaternary,
                                    ),
                                    child: Text(
                                      "解析",
                                      style: TextStyle(
                                        fontSize: 18.wMin,
                                        color: quizPlayStyle.cTextSecondary,
                                        fontWeight: FontWeight.w400,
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
                Text(word.word.rightSpace, style: textStyle),
              ],
            ),
          ),
        ),
      ),
    );


  }


}

/// 段落
class ClozeTestDataParagraphModel{
  List<ClozeTestDataSentenceModel> sentences;
  int paragraphIndex;
  ClozeTestDataParagraphModel({
    required this.sentences,
    required this.paragraphIndex,
  });
}

class ClozeTestDataSentenceModel{
  List<ClozeTestDataWordModel> words;
  int sentenceIndex;
  bool show;
  bool isReadSelect = false;
  /// 键用于滚动定位
  final GlobalKey key = GlobalKey();
    /// 句子开始时间
  int? startTime;

  /// 句子结束时间
  int? endTime;

  ClozeTestDataSentenceModel({
    required this.words,
    required this.sentenceIndex,
    this.show = false,
    this.startTime,
    this.endTime,
  });
}

class ClozeTestDataWordModel{
  final AssBlankSubtitle word;
  int wordIndex;
  int sentenceIndex;
  int paragraphIndex;
  /// 填充的内容
  String? fillStr;
  /// 正确答案
  String? correctAnswer;
  /// 答案解析
  List<QuizModelOptionsExplanation?>? answerAnalysis;
  /// 是否错误 -1 未填写 0 错误 1 正确
  int answerStatus = -1;
  /// 是否被触碰
  bool isWillAccept = false;
  /// 是否已经完成
  bool isComplete = false;
  TextEditingController? input;
  FocusNode? focusNode;
  GlobalKey? key;

  ClozeTestDataWordModel({
    required this.word,
    required this.wordIndex,
    required this.sentenceIndex,
    required this.paragraphIndex,

    this.input,
    this.focusNode,
    this.key,
    this.correctAnswer,
    this.answerAnalysis,
  });
}


class ClozeTestOptionModel{
  String option;
  int position;
  String? audio;
  String? audioFile;
  String? image;
  QuizModelVideo? video;
  TipsVideoWidgetController? videoController;
  bool isPlaying = false;
  bool isMove = false;
  bool isComplete = false;
  bool isFill = false;
  Offset offset = Offset.zero;
  Offset initOffset = Offset.zero;
  GlobalKey? key;
  /// 是否标记绿色 
  bool isGreen = false;
  
  
  ClozeTestOptionModel({
    required this.option,
    required this.position,
    this.audio,
    this.audioFile,
    this.image,
    this.video,
    this.videoController,
    this.key,
  });

}
