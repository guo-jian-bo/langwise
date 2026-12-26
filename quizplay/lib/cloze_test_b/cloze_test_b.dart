

import 'dart:async';

import 'package:audio_player_ex/audio_player_ex.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/material.dart';
import 'package:lib_common/utils/optimize_utils.dart';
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
          "uid": 960051,
          "type": "CLOZE_TEST_B",
          "purpose": "LEARN",
          "stems": [
            {
              "text": "A serious car {{1}} occurred yesterday on Highway 5 due to multiple traffic {{2}}. According to police reports, the primary causes were {{3}} and {{4}}. A truck was also found to be {{5}}, which contributed to the {{6}} of the crash. The accident caused a {{7}} traffic {{8}} that lasted for several hours, affecting hundreds of {{9}}. Authorities reminded drivers to obey traffic rules and avoid dangerous behaviors to prevent such incidents. They emphasized that following speed limits, never driving under the influence, and ensuring proper vehicle loading are {{10}} for road safety.",
              "textAss": "Dialogue: 0,0:00:00.10,0:00:04.70,Default,,0,0,0,,{\\k8}A {\\k35}serious {\\k22}car {\\k34}accident {\\k32}occurred {\\k49}yesterday {\\k15}on {\\k35}Highway {\\k44}5 {\\k11}due {\\k8}to {\\k44}multiple {\\k41}traffic {\\k82}violations.\nDialogue: 0,0:00:04.80,0:00:06.12,Default,,0,0,0,,{\\k39}According {\\k10}to {\\k32}police {\\k51}reports,\nDialogue: 0,0:00:06.22,0:00:08.82,Default,,0,0,0,,{\\k10}the {\\k44}primary {\\k45}causes {\\k10}were {\\k56}speeding {\\k15}and {\\k28}drunk {\\k51}driving.\nDialogue: 0,0:00:08.97,0:00:11.02,Default,,0,0,0,,{\\k10}A {\\k32}truck {\\k15}was {\\k33}also {\\k27}found {\\k6}to {\\k15}be {\\k67}overloading,\nDialogue: 0,0:00:11.10,0:00:13.32,Default,,0,0,0,,{\\k24}which {\\k52}contributed {\\k11}to {\\k7}the {\\k56}severity {\\k8}of {\\k8}the {\\k56}crash.\nDialogue: 0,0:00:13.78,0:00:17.46,Default,,0,0,0,,{\\k12}The {\\k45}accident {\\k31}caused {\\k4}a {\\k52}massive {\\k39}traffic {\\k26}jam {\\k17}that {\\k37}lasted {\\k12}for {\\k38}several {\\k54}hours,\nDialogue: 0,0:00:17.49,0:00:19.13,Default,,0,0,0,,{\\k45}affecting {\\k46}hundreds {\\k7}of {\\k66}commuters.\nDialogue: 0,0:00:19.29,0:00:24.51,Default,,0,0,0,,{\\k47}Authorities {\\k39}reminded {\\k41}drivers {\\k16}to {\\k23}obey {\\k46}traffic {\\k36}rules {\\k15}and {\\k32}avoid {\\k45}dangerous {\\k51}behaviors {\\k11}to {\\k36}prevent {\\k22}such {\\k62}incidents.\nDialogue: 0,0:00:24.92,0:00:26.97,Default,,0,0,0,,{\\k14}They {\\k65}emphasized {\\k17}that {\\k42}following {\\k27}speed {\\k40}limits,\nDialogue: 0,0:00:27.00,0:00:28.64,Default,,0,0,0,,{\\k28}never {\\k44}driving {\\k15}under {\\k13}the {\\k63}influence,\nDialogue: 0,0:00:28.67,0:00:31.70,Default,,0,0,0,,{\\k13}and {\\k42}ensuring {\\k35}proper {\\k38}vehicle {\\k33}loading {\\k14}are {\\k46}essential {\\k12}for {\\k24}road {\\k45}safety.",
              "gloss": [
                {
                  "lang": "en",
                  "text": "A serious car accident occurred yesterday on Highway 5 due to multiple traffic violations. According to police reports, the primary causes were speeding and drunk driving. A truck was also found to be overloading, which contributed to the severity of the crash. The accident caused a massive traffic jam that lasted for several hours, affecting hundreds of commuters. Authorities reminded drivers to obey traffic rules and avoid dangerous behaviors to prevent such incidents. They emphasized that following speed limits, never driving under the influence, and ensuring proper vehicle loading are essential for road safety."
                }
              ],
              "audioUrl": "https://track.timelywise.cn/knowledge/speech/846029BE2F43F9033883874F3FDD0E7A.mp3?auth_key=1785938736-q69axqclc198-0-8aa0b81feb1917b644304b00fc4325cf",
              "styleId": 10,
              "imageUrl": "https://img.timelywise.cn/knowledge/semantic/69D3B024389978A3084F5239E87CF476.webp?auth_key=1785938736-ecjh2lerw2qh-0-13f81e988a86caae419d591cc23ad05a",
              "imageKey": "knowledge/semantic/69D3B024389978A3084F5239E87CF476.webp",
              "imageMd5": "69D3B024389978A3084F5239E87CF476"
            }
          ],
          "questions": [
            {
              "options": [
                {
                  "text": "conditions"
                },
                {
                  "text": "accidents"
                },
                {
                  "text": "violations",
                  "isAnswer": true
                },
                {
                  "text": "problems"
                }
              ],
              "position": 2,
              "explanation": [
                {
                  "text": "After 'multiple traffic', the word needed refers to breaking rules. 'Violations' means breaches of traffic laws. 'Problems' is too broad. 'Accidents' are the results, not the causes. 'Conditions' like weather are not implied.",
                  "lang": "en"
                },
                {
                  "text": "在“multiple traffic”后，所需词指违反规则。“violations”（违规）指违反交通法规。“problems”（问题）太宽泛。“accidents”（事故）是结果而非原因。“conditions”（状况）如天气未提及。",
                  "lang": "zh"
                }
              ]
            },
            {
              "options": [
                {
                  "text": "fast driving"
                },
                {
                  "text": "drunk driving",
                  "isAnswer": true
                },
                {
                  "text": "illegal driving"
                },
                {
                  "text": "careless driving"
                }
              ],
              "position": 4,
              "explanation": [
                {
                  "text": "Along with speeding, the other cause is 'drunk driving' (driving under the influence of alcohol). 'Careless driving' is a general term, not necessarily involving alcohol. 'Illegal driving' could mean many things. 'Fast driving' is similar to speeding.",
                  "lang": "en"
                },
                {
                  "text": "与超速并列的另一原因是“drunk driving”（酒驾）。“careless driving”（粗心驾驶）不特指饮酒。“illegal driving”（非法驾驶）范围太广。“fast driving”（开快车）与超速相似。",
                  "lang": "zh"
                }
              ]
            },
            {
              "options": [
                {
                  "text": "disaster"
                },
                {
                  "text": "accident",
                  "isAnswer": true
                },
                {
                  "text": "collision"
                },
                {
                  "text": "incident"
                }
              ],
              "position": 1,
              "explanation": [
                {
                  "text": "The context describes a serious car event. 'Accident' is the most common word for an unintentional crash with damage. 'Incident' is too general and often used for minor events. 'Collision' specifically means two vehicles hitting each other, but the sentence does not specify two vehicles. 'Disaster' implies a much larger scale.",
                  "lang": "en"
                },
                {
                  "text": "上下文描述一起严重的汽车事件。“accident”（事故）是最常用的指无意造成损害的事故。“incident”（事件）太泛，常用于小事。“collision”（碰撞）特指两车相撞，但句子并未明确。“disaster”（灾难）暗示规模更大。",
                  "lang": "zh"
                }
              ]
            },
            {
              "options": [
                {
                  "text": "terrible"
                },
                {
                  "text": "massive",
                  "isAnswer": true
                },
                {
                  "text": "long"
                },
                {
                  "text": "heavy"
                }
              ],
              "position": 7,
              "explanation": [
                {
                  "text": "The traffic jam was described as very large in scale. 'Massive' means extremely large. 'Heavy' is also used with traffic but usually 'heavy traffic', not 'heavy traffic jam'. 'Terrible' means bad. 'Long' refers to duration, but the jam 'lasted for several hours' already mentions length.",
                  "lang": "en"
                },
                {
                  "text": "交通堵塞规模非常大。“massive”指巨大。“heavy”也用于交通但常说“heavy traffic”，不接jam。“terrible”（糟糕的）表示不好。“long”指持续时长，但后续已提持续几小时。",
                  "lang": "zh"
                }
              ]
            },
            {
              "options": [
                {
                  "text": "necessary"
                },
                {
                  "text": "important"
                },
                {
                  "text": "essential",
                  "isAnswer": true
                },
                {
                  "text": "helpful"
                }
              ],
              "position": 10,
              "explanation": [
                {
                  "text": "The sentence emphasizes that these rules are absolutely needed for road safety. 'Essential' means extremely important and impossible without. 'Important' is less strong. 'Necessary' is close but 'essential' carries more weight. 'Helpful' means useful but not mandatory.",
                  "lang": "en"
                },
                {
                  "text": "句子强调这些规则对道路安全绝对必需。“essential”（至关重要的）指极其重要，不可或缺。“important”（重要）程度较弱。“necessary”（必要）接近但“essential”语气更强。“helpful”（有帮助的）指有用但非强制性。",
                  "lang": "zh"
                }
              ]
            },
            {
              "options": [
                {
                  "text": "waiting"
                },
                {
                  "text": "driving"
                },
                {
                  "text": "speeding",
                  "isAnswer": true
                },
                {
                  "text": "stopping"
                }
              ],
              "position": 3,
              "explanation": [
                {
                  "text": "The primary causes listed are driving too fast and under the influence. 'Speeding' means driving over the speed limit. 'Driving' is too general. 'Stopping' and 'waiting' are unrelated to causing accidents.",
                  "lang": "en"
                },
                {
                  "text": "列出的主要原因包括开太快和酒后驾驶。“speeding”（超速）指超过限速。“driving”（驾驶）太泛。“stopping”（停车）和“waiting”（等待）与事故无关。",
                  "lang": "zh"
                }
              ]
            },
            {
              "options": [
                {
                  "text": "delay"
                },
                {
                  "text": "problem"
                },
                {
                  "text": "line"
                },
                {
                  "text": "jam",
                  "isAnswer": true
                }
              ],
              "position": 8,
              "explanation": [
                {
                  "text": "'Traffic jam' is a fixed phrase for a line of vehicles blocked. 'Delay' means a wait but not the blockage itself. 'Line' could be a queue but not specific to traffic. 'Problem' is too vague.",
                  "lang": "en"
                },
                {
                  "text": "“traffic jam”（交通堵塞）是固定搭配，指车辆被堵。“delay”（延误）指等待而非堵塞本身。“line”（队列）不特指交通。“problem”（问题）太模糊。",
                  "lang": "zh"
                }
              ]
            },
            {
              "options": [
                {
                  "text": "weighing"
                },
                {
                  "text": "unloading"
                },
                {
                  "text": "overloading",
                  "isAnswer": true
                },
                {
                  "text": "loading"
                }
              ],
              "position": 5,
              "explanation": [
                {
                  "text": "The truck was found to be carrying too much weight. 'Overloading' means exceeding the weight limit. 'Loading' simply means putting goods on. 'Unloading' is taking them off. 'Weighing' is measuring weight.",
                  "lang": "en"
                },
                {
                  "text": "卡车被发现载重过多。“overloading”（超载）指超过重量限制。“loading”（装载）仅指装货。“unloading”（卸载）是卸货。“weighing”（称重）是量重量。",
                  "lang": "zh"
                }
              ]
            },
            {
              "options": [
                {
                  "text": "commuters",
                  "isAnswer": true
                },
                {
                  "text": "passengers"
                },
                {
                  "text": "workers"
                },
                {
                  "text": "drivers"
                }
              ],
              "position": 9,
              "explanation": [
                {
                  "text": "People traveling to or from work are called commuters. 'Drivers' only includes those operating vehicles. 'Passengers' are riders. 'Workers' is too broad, not necessarily traveling.",
                  "lang": "en"
                },
                {
                  "text": "上下班的人叫通勤者。“commuters”（通勤者）最准确。“drivers”（司机）仅指操作车辆的人。“passengers”（乘客）是乘车者。“workers”（工人）太宽泛，不一定在出行。",
                  "lang": "zh"
                }
              ]
            },
            {
              "options": [
                {
                  "text": "damage"
                },
                {
                  "text": "force"
                },
                {
                  "text": "impact"
                },
                {
                  "text": "severity",
                  "isAnswer": true
                }
              ],
              "position": 6,
              "explanation": [
                {
                  "text": "The overloading contributed to the seriousness of the crash. 'Severity' means how severe it was. 'Damage' is the harm done, but the phrase is 'contributed to the ... of the crash'. 'Impact' refers to the collision moment. 'Force' is the energy involved.",
                  "lang": "en"
                },
                {
                  "text": "超载加剧了事故的严重性。“severity”指严重程度。“damage”（损害）是造成的伤害，但短语是“contributed to the ... of the crash”。“impact”（撞击）指碰撞瞬间。“force”（力量）是能量。",
                  "lang": "zh"
                }
              ]
            }
          ],
          "config": {
            "uid": 2168,
            "stemDisplay": "TEXT",
            "optionDisplay": "TEXT",
            "preTeaching": null,
            "stemAudio": false,
            "optionAudio": false,
            "questionAudio": null,
            "inputMode": "CHOICE",
            "highlight": null,
            "followSentence": false,
            "breakdownLevel": null,
            "optionCount": null,
            "errorCount": null
          },
          "guide": [
            {
              "lang": "en",
              "text": "Read the passage carefully and choose the best word to fill in each blank. You can tap to listen to the passage."
            },
            {
              "lang": "zh",
              "text": "仔细阅读文章，选择最合适的词语填空。可点击听文章朗读。"
            }
          ],
          "inLessonCount": 0,
          "editable": true,
          "regenerable": true,
          "access": "INTERNAL",
          "difficulty": {
            "max": 0,
            "min": 0
          },
          "created": "2026-08-05T07:52:55.630+00:00",
          "updated": "2026-08-05T07:52:55.630+00:00"
        };


class ClozeTestB extends StatefulWidget {
  final QuizModel? data;
  final QuizPlayListener? listener;
  /// 完形填空B
  const ClozeTestB({super.key, this.data, this.listener});

  @override
  State<ClozeTestB> createState() => _ClozeTestBState();
}

class _ClozeTestBState extends State<ClozeTestB> with TickerProviderStateMixin{

  /// 日志
  QuizLogModel logModel = QuizLogModel();
  QuizLogStepModel logStep = QuizLogStepModel();
  /// 错误次数
  int errorCount = 0;
  
  ScrollController scrollController = ScrollController();

  QuizModelConfig quizModelConfig = QuizModelConfig();
  QuizModelStems? stemData;
  TipsVideoWidgetController? stemVideoController;

  /// 段落
  List<ClozeTestDataParagraphModel> paragraphList = [];

  Map<int, List<ClozeTestOptionModel>> optionAllList = {};// 所有选项
  /// 当前选项
  List<ClozeTestOptionModel> optionList = [];
  /// 当前的填空的序号
  int currentBlankNumber = 0;

  /// 选中的单词 用作答案解析显示
  ClozeTestDataWordModel? selectWordData;
  /// 每道小题错误次数 正确之后清空
  int errorCountItem = 0;
  /// 每道小题可以错误的次数
  int errorCountItemMax = 2;
  
  /// 当前选中的段落
  int currentParagraph = 0;
  /// 当前选中的行
  int currentRow = 0;
  /// 当前选中的行中的下标
  int currentIndex = 0;


  String? audioFilePath;
  String? audioPath;
  
  AudioPlayerEx audioPlayerEx = AudioPlayerEx(businessKey: QuizAudioErrorMonitor.instance.businessKey);
  Duration _stemAudioDuration = Duration.zero;
  Duration _stemAudioPosition = Duration.zero;
  bool _stemAudioIsPlaying = false;
  double _stemAudioSpeed = 1.0;
  StreamSubscription<PlayerState>? _stemAudioStateSub;

  /// 是否显示答案分析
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
      setParamData();
      isDemo = QuizPlayConfig.of(context).isDemo;
      stateListener();
      await Future.delayed(const Duration(milliseconds: 500));
      await initAudio();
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
    if(mounted){
      audioPlayerEx.dispose();
    }
    
    stateController?.cancel();
    _stemAudioStateSub?.cancel();
    super.dispose();
  }

  void stateListener() {
    stateController = QuizPlayConfig.of(context).stateController?.stream.listen((state)async{
      if (state == QuizStateType.pauseAllState) {
        await audioPlayerEx.pause();
        await stemVideoController?.stopAndReset();
        await _stopAllOptionVideos();
        cleanAssColor();
      } else{
        
      }
    });
  }

  void setParamData(){
    
    if(widget.data == null) return;
    quizModelConfig = widget.data!.config??QuizModelConfig();
    QuizModelStems? stem = widget.data?.stems?.first;
    if(stem == null) return;
    stemData = stem;
    stemVideoController = quizModelConfig.stemIsVideo ? TipsVideoWidgetController() : null;
    audioFilePath = stem.audioFileUrl;
    audioPath = stem.audioUrl;
    if((audioFilePath??"").isEmpty && (audioPath??"").isEmpty && !quizModelConfig.stemIsVideo) {
      quizModelConfig.stemAudio = false;
    }
    String? stemText = stem.text;
    if(stemText == null) return;

    isHasAss = stem.textAss?.isNotEmpty??false;

    List<TextOptionModel> textOptionModels = [];
    for(QuizModelQuestions? item in widget.data?.questions??[]){
      if(item == null) continue;
      item.options?.forEach((element) {
        if(element?.isAnswer??false){
          textOptionModels.add(TextOptionModel(
            item.position??0,
            element?.text??"",
          ));
        }
        
      });
    }

    /// 段落
    List<SubtitlesParagraphModel> parseAssParagraph = KaraokeSubtitlesUtils.parseAssParagraph(stemText, stem.textAss, options: textOptionModels);
    paragraphList.clear();

    int blankNumber = 0;

    for(int i = 0; i < parseAssParagraph.length; i++){
      List<SubtitlesSentenceModel> assSentences = parseAssParagraph[i].sentences;

      List<ClozeTestDataSentenceModel> sentences = [];

      for(int j = 0; j < assSentences.length; j++){
        List<AssBlankSubtitle> blankWords = assSentences[j].blankWords;

        List<ClozeTestDataWordModel> words = [];

        

        for(int t = 0; t < blankWords.length; t++){

          QuizModelQuestionsOptions? fill;
          QuizModelQuestions? fillQuestion;
          if(blankWords[t].isCloze){
            blankNumber++;
            String itemText = blankWords[t].text;
            String numberStr = itemText.substring(2, itemText.length - 2);
            fill = getFillOptionText(int.tryParse(numberStr));
            fillQuestion = getQuestionForPosition(int.tryParse(numberStr));
            if(fill == null) continue;
          }

          words.add(ClozeTestDataWordModel(
            word: blankWords[t],
            wordIndex: t,
            sentenceIndex: j,
            paragraphIndex: i,
            blankNumber: blankNumber,
            correctAnswer: fill?.text,
            answerAnalysis: fillQuestion?.explanation,
            input: TextEditingController(),
            focusNode: FocusNode(),
            key: GlobalKey(),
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

    setShowNextSentence();
    

    List<QuizModelQuestions?> questions = widget.data?.questions??[];
    optionList.clear();
    if(questions.isEmpty){
      quizModelConfig.inputMode = "TYPING";
    }

    for(int i = 0; i < questions.length; i++){
      if(questions[i] == null) continue;
      List<QuizModelQuestionsOptions?> options = questions[i]!.options??[];
      if(options.isEmpty) continue;
      options.shuffle();
      List<ClozeTestOptionModel> optionItemList = [];
      for(int j = 0; j < options.length; j++){
        if(options[j] == null) continue;
        optionItemList.add(ClozeTestOptionModel(
          key: GlobalKey(),
          position: questions[i]!.position??0,
          option: options[j]!.text??"",
          audio: options[j]!.audioUrl,
          audioFile: options[j]!.audioFileUrl,
          video: options[j]!.video,
          videoController: quizModelConfig.optionIsVideo ? TipsVideoWidgetController() : null,
        ));
      }
      
      optionAllList[questions[i]!.position??0] = optionItemList;
    }

    getCurrentIndex();
    getOptionList();

  }

  bool getOptionFlag = false;

  void getOptionList(){
    if(optionAllList.isEmpty) return;
    if(currentParagraph == 999) return;
    if(currentRow == 999) return;
    if(getOptionFlag) return;
    getOptionFlag = true;

    ClozeTestDataWordModel word = paragraphList[currentParagraph].sentences[currentRow].words[currentIndex];

    String blankText = word.word.text;
    String numberStr = blankText.substring(2, blankText.length - 2);
    int number = int.tryParse(numberStr)??0;
    List<ClozeTestOptionModel> list = optionAllList[number]??[];
    optionList.clear();
    for(int i = 0; i < list.length; i++){
      optionList.add(list[i]);
    }
    optionList.shuffle();
    if(mounted) setState(() {});
    Future.delayed(const Duration(milliseconds: 200), () {
      getOptionFlag = false;
    });
  }

  Future<void> initAudio() async{
    if(QuizPlayConfig.of(context).isDemo) return;
    if(quizModelConfig.stemIsVideo) return;
    if(audioFilePath == null && audioPath == null) return;
    double playSpeed = QuizPlayConfig.of(context).playSpeed;
    _stemAudioSpeed = playSpeed;
    await audioPlayerEx.setAudioContext();
    audioPlayerEx.setReleaseMode(ReleaseMode.stop);
    audioPlayerEx.setPlaybackRate(playSpeed);

    audioPlayerEx.onPositionChanged.listen((position) async{
      _stemAudioPosition = position;
      if (_stemAudioDuration == Duration.zero) {
        final d = await audioPlayerEx.getDuration();
        _stemAudioDuration = d ?? Duration.zero;
      }
      assColorant(position, isNext: true);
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
      final d = await audioPlayerEx.getDuration();
      _stemAudioDuration = d ?? Duration.zero;
    } catch (_) {}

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

  void assColorant(Duration position, {bool isNext = false}) async{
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

  QuizModelQuestionsOptions? getFillOptionText(int? n){
    if(n == null) return null;
    List<QuizModelQuestions?> questions = widget.data?.questions??[];
    if(questions.isEmpty) return null;
    
    for(int i = 0; i < questions.length; i++){
      if(questions[i] == null) continue;
      if(questions[i]?.position == n){
        List<QuizModelQuestionsOptions?> options = questions[i]?.options??[];
        if(options.isEmpty) continue;
        for(int j = 0; j < options.length; j++){
          if(options[j] == null) continue;
          if(options[j]?.isAnswer??false){
            return options[j];
          }
        }
      }
    }
    return null;
  }

  /// 获取问题
  QuizModelQuestions? getQuestionForPosition(int? n){
    if(n == null) return null;
    List<QuizModelQuestions?> questions = widget.data?.questions??[];
    if(questions.isEmpty) return null;
    
    for(int i = 0; i < questions.length; i++){
      if(questions[i] == null) continue;
      if(questions[i]?.position == n){
        return questions[i];
      }
    }
    return null;
  }


  Future<void> getCurrentIndex() async{

    for(int i = 0; i < paragraphList.length; i++){
      List<ClozeTestDataSentenceModel> sentenceList = paragraphList[i].sentences;

      for(int j = 0; j < sentenceList.length; j++){
        List<ClozeTestDataWordModel> words = sentenceList[j].words;
        for(int t = 0; t < words.length; t ++){
          if(words[t].word.isCloze && !words[t].isComplete){
            currentParagraph = i;
            currentRow = j;
            currentIndex = t;
            currentBlankNumber = words[t].blankNumber;
            if(mounted) setState(() {});
            if(quizModelConfig.isTyping){
              Future.delayed(const Duration(milliseconds: 200), (){
                sentenceList[j].words[t].focusNode?.requestFocus();
              });
            }
            return;
          }
        }
      }
    }
    

    currentParagraph = 999;
    currentRow = 999;
    if(mounted) setState(() {});
  }

  /// 获取是否有未完成的
  bool getNotComplete(){

    for(int i = 0; i < paragraphList.length; i++){
      List<ClozeTestDataSentenceModel> sentenceList = paragraphList[i].sentences;

      for(int j = 0; j < sentenceList.length; j++){
        List<ClozeTestDataWordModel> words = sentenceList[j].words;
        for(int t = 0; t < words.length; t ++){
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

      // optionList.clear();
      resp.isComplete = true;
      data?.isComplete = true;
      resp.answerStatus = 1;
      if(mounted) setState(() {});
      await AssetAudioUtils.playBingo(isPlay: !isDemo);
      resp.answerStatus = -1;
      
      if(mounted) setState(() {});

      setShowNextSentence();

      getCurrentIndex();
      getOptionList();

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
      
      
    }else{ //错误
      
      resp.answerStatus = 0;
      if(mounted) setState(() {});

      await AssetAudioUtils.playErr(isPlay: !isDemo);

      errorCount ++;
      if(mounted) widget.listener?.onErrorCount?.call(errorCount);
      errorCountItem ++;
      if(errorCountItem >= errorCountItemMax){
        selectWordData = resp;
        showAnswerAnalysis();
        /// 把正确答案设置为绿色
        for(int i = 0; i < optionList.length; i++){
          if(optionList[i].option == resp.correctAnswer){
            optionList[i].isGreen = true;
            break;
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

  /// 查找本行以下是否有未完成的句子，如果有，设置show为true，直到遇见没有完成的
  /// 只有当当前行的所有填空都完成后，才会显示下一行
  void setShowNextSentence(){
    try {
      for(int i = 0; i < paragraphList.length; i++){
        List<ClozeTestDataSentenceModel> sentenceList = paragraphList[i].sentences;
        for(int j = 0; j < sentenceList.length; j++){
          List<ClozeTestDataWordModel> words = sentenceList[j].words;

          for (int t = 0; t < words.length; t++) {
            if(!words[t].word.isCloze) {
              sentenceList[j].show = true;
              if(mounted) setState(() {});
              continue;
            }
            if(!words[t].isComplete) {
              sentenceList[j].show = true;
              if(mounted) setState(() {});
              scrollToSentence(i, j);
              return;
            }
          }
        }
      }
    } catch (_) {}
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
      if(i != currentParagraph) continue;
      List<ClozeTestDataSentenceModel> sentenceList = paragraphList[i].sentences;

      for(int j = 0; j < sentenceList.length; j++){
        if(j != currentRow) continue;
        List<ClozeTestDataWordModel> words = sentenceList[j].words;
        for (int t = 0; t < words.length; t++) {
          if(t != currentIndex) continue;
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


  /// 点击某一行
  Future<void> onTapSentence(ClozeTestDataSentenceModel model) async{
    cleanAssColor();
    if(getNotComplete()) return;
    if(quizModelConfig.stemIsVideo) return;
    model.isReadSelect = true;
    if(mounted) setState(() {});
    try {
      await audioPlayerEx.seek(Duration(milliseconds: model.startTime??0));
      await audioPlayerEx.resume();
    } catch (_) {}
    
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
      child: Column(
        children: [
          Expanded(
            child: Row(
              children: [
                _buildStemWidget(),
                Container(width: 2.wMin, color: quizPlayStyle.cBorderSecondary),
                _buildOptionsWidget()
              ],
            ),
          ),
          if(!getNotComplete())
          _buildBottomPlayerController(),
        ],
      ),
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
                margin: EdgeInsets.symmetric(horizontal: 24.wMin),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Visibility(
                      visible: getNotComplete() && quizModelConfig.isChoice,
                      child: Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "第 ${(currentBlankNumber)}/${optionAllList.length} 小题",
                              style: TextStyle(
                                fontSize: 38.wMin,
                                color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            SizedBox(height: 16.wMin),
                            Expanded(
                              child: Row(
                                spacing: 10.wMin,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    margin: EdgeInsets.only(left: 10.wMin),
                                    width: 52.wMin,
                                    height: 52.wMin,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: quizPlayStyle.cSurfaceTertiary,
                                      border: Border.all(
                                        color: quizPlayStyle.cBorderSecondary,
                                        width: 2.wMin,
                                      ),
                                    ),
                                    child: Text(
                                      "$currentBlankNumber",
                                      style: TextStyle(
                                        fontSize: 30.wMin,
                                        color: quizPlayStyle.cTextPrimary,
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: SingleChildScrollView(
                                      clipBehavior: Clip.none,
                                      key: ValueKey(currentBlankNumber),
                                      child: Container(
                                        alignment: Alignment.topLeft,
                                        width: double.infinity,
                                        child: Column(
                                          spacing: 32.wMin,
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          mainAxisAlignment: MainAxisAlignment.start,
                                          children: List.generate(optionList.length, (index){
                                            return optionItemWidget(optionList[index]);
                                          }),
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
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;

    Color borderColor = quizPlayStyle.cBorderSecondary;
    if(data.isGreen){
      borderColor = quizPlayStyle.cFeedbackSuccessBorder;
    }
    if(data.isMove){
      borderColor = quizPlayStyle.cFeedbackInfoBorder;
    }

    return TestBoxWidget(
      id: '${widget.data?.type ?? 'unknown'}_option_drag_item_${data.position}',
      label: data.option,
      child: GestureDetector(
        key: data.key,
        onPanStart: data.isFill ? null : (details) => _onPanStart(details, data),
        onPanUpdate: data.isFill ? null : (details) => _onPanUpdate(details, data),
        onPanEnd: (details) => _onPanEnd(data),

        onTap: OptimizeUtils.noneThrottle(() {
          if(quizModelConfig.optionIsVideo){
            unawaited(_playOptionVideo(data));
          }
          if(currentParagraph == 999 || currentRow == 999) return;
          if(paragraphList[currentParagraph].sentences[currentRow].words[currentIndex].fillStr != null) return;
          paragraphList[currentParagraph].sentences[currentRow].words[currentIndex].fillStr = data.option;
          checkBlank(currentParagraph, currentRow, currentIndex, data, trigger: QuizLogTrigger.click);
        }, 500),
        child: Transform.translate(
          offset: data.offset,
          child: Opacity(
            opacity: data.isFill ? 0 : 1,
            child: Container(
            padding: EdgeInsets.symmetric(horizontal: 12.wMin, vertical: 10.wMin),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12.wMin),
              color: quizPlayStyle.cSurfaceTertiary,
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
                      posterPath: (stemData?.imageUrl?.trim().isNotEmpty ?? false)
                          ? stemData!.imageUrl!.trim()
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
                : Text(
                    data.option, 
                    style: TextStyle(
                      fontSize: 46.wMin * quizPlayStyle.fontSizeMultiple,
                      color: data.isGreen ? quizPlayStyle.cFeedbackSuccessText : quizPlayStyle.cTextPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
            ),
          ),
        ),
      ),
    );
  }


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
        duration: const Duration(milliseconds: 100),
        opacity: sentence.show ? 1 : 0.65,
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
                alignment: Alignment.center,
                // height: 80.wMin,
                duration: const Duration(milliseconds: 0),
                decoration: BoxDecoration(
                  color: model.word.isRead ? quizPlayStyle.cTextBrand.withValues(alpha: 0.8) : null,
                ),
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

    if(word.paragraphIndex == currentParagraph && word.sentenceIndex == currentRow && currentIndex == word.wordIndex){
      borderColor = quizPlayStyle.cBorderBrand;
    }

    if(word.answerStatus == 0){
      borderColor = quizPlayStyle.cSurfaceError;
      textColor = quizPlayStyle.cSurfaceError;
    }else if(word.answerStatus == 1){
      borderColor = quizPlayStyle.cSurfaceSuccess;
      textColor = quizPlayStyle.cSurfaceSuccess;
    }

    if(word.isWillAccept){
      borderColor = quizPlayStyle.cBorderBrand;
    }

    TextStyle textStyle = TextStyle(
      fontSize: 48.wMin * quizPlayStyle.fontSizeMultiple,
      color: textColor,
      fontWeight: FontWeight.w500,
    );

    Widget cententWidget = Container();
    if(!quizModelConfig.isTyping){
      cententWidget = Container(
        // height: 80.wMin,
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
        testId: '${widget.data?.type ?? 'unknown'}_blank_slot_${word.position ?? word.wordIndex}',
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
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(6.wMin),
                              color: quizPlayStyle.cTextBrand.withValues(alpha: word.word.isRead ? 0.8 : 0),
                            ),
                            child: Stack(
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      margin: EdgeInsets.only(left: 10.wMin),
                                      width: 52.wMin,
                                      height: 52.wMin,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: quizPlayStyle.cSurfaceTertiary,
                                        border: Border.all(
                                          color: quizPlayStyle.cBorderSecondary,
                                          width: 2.wMin,
                                        ),
                                      ),
                                      child: Text(
                                        "${word.blankNumber}",
                                        style: TextStyle(
                                          fontSize: 30.wMin,
                                          color: quizPlayStyle.cTextPrimary,
                                          fontWeight: FontWeight.w400,
                                        ),
                                      ),
                                    ),
                                    cententWidget,
                                  ],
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
  bool showScrollFlag = false;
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
  int? position;
  /// 填空序号
  int blankNumber;

  ClozeTestDataWordModel({
    required this.word,
    required this.wordIndex,
    required this.sentenceIndex,
    required this.paragraphIndex,
    required this.blankNumber,
    this.position,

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
  QuizModelVideo? video;
  TipsVideoWidgetController? videoController;
  bool isPlaying = false;
  bool isMove = false;
  bool isComplete = false;
  bool isFill = false;
  Offset offset = Offset.zero;
  Offset initOffset = Offset.zero;
  GlobalKey? key;

  bool isTap = false;
    /// 是否标记绿色 
  bool isGreen = false;
  
  ClozeTestOptionModel({
    required this.option,
    required this.position,
    this.audio,
    this.audioFile,
    this.video,
    this.videoController,
    this.key,
  });

}
