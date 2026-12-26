
import '../models/models.dart';
import 'exercise_subtype.dart';

class DeformationDataUtils{

  static const String breakdownSyllable = "SYLLABLE";
  static const String breakdownSyllableName = "音节";

  static const String breakdownPhoneme = "PHONEME";
  static const String breakdownPhonemeName = "音素";

  static const String breakdownAuto = "AUTO";
  static const String breakdownAutoName = "自动";

  static const String inputModelChoice = "CHOICE";
  static const String inputModelChoiceName = "选择";

  static const String inputModelTyping = "TYPING";
  static const String inputModelTypingName = "输入";

  static const String displayText = "TEXT";
  static const String displayTextName = "文字";

  static const String displayImage = "IMAGE";
  static const String displayImageName = "图片";

  static const String displayAudio = "AUDIO";
  static const String displayudioName = "音频";

  static const String displayImageText = "IMAGE_TEXT";
  static const String displayVideoText = "VIDEO_TEXT";
  static const String displayImageTextName = "图片+文字";
  static const String displayVideoTextName = "视频+文字";

  static const Map<String, String> breakdownNameMap = {
    breakdownSyllable: breakdownSyllableName,
    breakdownPhoneme: breakdownPhonemeName,
    breakdownAuto: breakdownAutoName,
  };

  static const Map<String, String> inputNameMap = {
    inputModelChoice: inputModelChoiceName,
    inputModelTyping: inputModelTypingName,
  };

  static const Map<String, String> displayNameMap = {
    displayText: displayTextName,
    displayImage: displayImageName,
    displayAudio: displayudioName,
    displayImageText: displayImageTextName,
    displayVideoText: displayVideoTextName,
  };


  /// * 获取变形后的题数据
  /// * data: 原来的题型数据
  /// * displayIndex: 选择的题干选项变形数组的下标
  /// * optionNumberIndex: 选择的选项数量数组的下标
  /// * inputModelIndex: 选择的inputModel数组的下标
  /// * deformationData: 变形后的数据
  /// * 如果音频开关不合理 比如：stemDisplay=AUDIO 则 deformationData.stemSwitcherReasonable=false 此时应该把切换按钮置灰
  static QuizDeformationModel? getQuizData(QuizDeformationModel data){
    if(data.data == null) {
      data.deformationData = data.data;
      return data;
    }
    
    QuizModel copyData = QuizModel.fromJson(data.data!.toJson());
    if(data.deformation == null) {
      QuizDeformationConfigModel? config = getQuizDeformationData(data.data);
      if(config == null) {
        data.deformationData = data.data;
        return data;
      }
      QuizDeformationModel initData = initConfig(
        data.data!, 
        config.dislays, 
        config.optionNumbers, 
        config.stemNumbers, 
        config.inputModes,
        config.breakdownLevels,
      );
      data.deformation = initData.deformation;
      data.displayIndex = initData.displayIndex;
      data.inputModelIndex = initData.inputModelIndex;
      data.optionNumberIndex = initData.optionNumberIndex;
      data.stemNumberIndex = initData.stemNumberIndex;
      data.breakdownLevelIndex = initData.breakdownLevelIndex;

      
    }

    if(data.deformation!.dislays.isNotEmpty){
      if(data.displayIndex > data.deformation!.dislays.length - 1) return null;
    }
    if(data.deformation!.showOptionNumber){
      if(data.optionNumberIndex > data.deformation!.optionNumbers.length - 1) return null;
    }
    if(data.deformation!.showStemNumber && (data.deformation!.stemNumbers??[]).isNotEmpty){
      if(data.stemNumberIndex > data.deformation!.stemNumbers!.length - 1) return null;
    }
    if(data.deformation!.showInputMode){
      if(data.inputModelIndex > data.deformation!.inputModes.length - 1) return null;
    }
    if((data.deformation!.breakdownLevels??[]).isNotEmpty){
      if(data.breakdownLevelIndex > data.deformation!.breakdownLevels!.length - 1) return null;
    }

    
    if(data.deformation!.showOptionNumber){
      int optionNumber = data.deformation!.optionNumbers[data.optionNumberIndex];
      if(data.data?.type == ExerciseType.IMMERSIVE_CHAIN || data.data?.type == ExerciseType.PAIR_MATCHING){
        copyData.stems = copyData.stems?.sublist(0, optionNumber);
      }else{
        if(copyData.options!= null){
          for(int i = 0; i < copyData.options!.length; i++){
            if(copyData.options![i] == null) continue;
            if(copyData.options!.length <= optionNumber) continue;
            if(data.data?.type == ExerciseType.WORD_COMPLETION){
              if((copyData.options![i]!.positions??[]).isNotEmpty) continue;
              copyData.options!.removeAt(i);
            }else{
              if(copyData.options![i]!.isAnswer??false) continue;
              copyData.options!.removeAt(i);
            }
          }

        }
      }
    }

    if(data.deformation!.showStemNumber && (data.deformation!.stemNumbers??[]).isNotEmpty){
      int stemNumber = data.deformation!.stemNumbers![data.stemNumberIndex];
      if(copyData.stems!= null){
        copyData.stems = copyData.stems?.sublist(0, stemNumber);
      }
    }

    if(data.deformation!.showInputMode){
      copyData.config?.inputMode = data.deformation!.inputModes[data.inputModelIndex].inputMode;
    }
    if(data.deformation!.breakdownLevels != null && data.deformation!.breakdownLevels!.isNotEmpty){
      copyData.config?.breakdownLevel = data.deformation!.breakdownLevels![data.breakdownLevelIndex].breakdownLevel;
    }

    if(data.deformation!.dislays.isNotEmpty){
      QuizDeformationDisplayModel dislay = data.deformation!.dislays[data.displayIndex];
      if(dislay.stemDisplay == displayAudio){// 如果题干是音频 则开关不合理
        data.deformation!.stemSwitcherReasonable = false;
        data.deformation!.stemAudio = true;
      }else{
        data.deformation!.stemSwitcherReasonable = true;
      }

      if(dislay.optionDisplay == displayAudio){// 如果选项是音频 则开关不合理
        data.deformation!.optionSwitcherReasonable = false;
        data.deformation!.optionAudio = true;
      }else{
        data.deformation!.optionSwitcherReasonable = true;
      }
      copyData.config?.stemDisplay = dislay.stemDisplay;
      copyData.config?.optionDisplay = dislay.optionDisplay;
    }
    
    copyData.config?.stemAudio = data.deformation!.stemAudio;
    copyData.config?.optionAudio = data.deformation!.optionAudio;
    copyData.config?.followSentence = data.deformation!.followSentence;
    copyData.config?.preTeaching = data.deformation!.preTeaching;
    copyData.config?.questionAudio = data.deformation!.questionAudio;
    copyData.config?.highlight = data.deformation!.highlight;

    data.deformationData = copyData;


    return data;
  }


  static QuizDeformationModel initConfig(
    QuizModel data, 
    List<QuizDeformationDisplayModel> displayModel, 
    List<int> optionNumbers, 
    List<int>? stemNumbers, 
    List<QuizDeformationInputModel> inputModes, 
    List<QuizDeformationBreakdownModel>? breakdownLevels,
  ){
    QuizDeformationModel deformation = QuizDeformationModel();

    QuizDeformationConfigModel config = QuizDeformationConfigModel(
      dislays: displayModel.toList(),
      optionNumbers: optionNumbers.toList(),
      showOptionNumber: optionNumbers.isNotEmpty,
      stemNumbers: stemNumbers?.toList(),
      showStemNumber: stemNumbers?.isNotEmpty??false,
      inputModes: inputModes.toList(),
      showInputMode: inputModes.isNotEmpty,
      breakdownLevels: breakdownLevels?.toList(),
    );

    config.followSentence = data.config?.followSentence??false;
    config.stemAudio = data.config?.stemAudio??false;
    config.optionAudio = data.config?.optionAudio??false;
    config.questionAudio = data.config?.questionAudio??false;
    config.preTeaching = data.config?.preTeaching??false;
    config.highlight = data.config?.highlight??false;
    

    int optionMax = data.options?.length??0;
    if(data.type == ExerciseType.IMMERSIVE_CHAIN || data.type == ExerciseType.PAIR_MATCHING){
      optionMax = data.stems?.length??0;
    }
    for(int i = 0; i < config.optionNumbers.length; i++){
      if(config.optionNumbers[i] == optionMax){
        deformation.optionNumberIndex = i;
        break;
      }
    }

    int stemMax = data.stems?.length??0;
    if(config.stemNumbers!= null){
      for(int i = 0; i < config.stemNumbers!.length; i++){
        if(config.stemNumbers![i] == stemMax){
          deformation.stemNumberIndex = i;
          break;
        }
      }
    }

    for(int i = 0; i < config.inputModes.length; i++){
      if(config.inputModes[i].inputMode == data.config?.inputMode){
        deformation.inputModelIndex = i;
        break;
      }
    }
    if(config.inputModes.isNotEmpty) config.showInputMode = true;

    if((config.breakdownLevels??[]).isNotEmpty){
      if((data.config?.breakdownLevel??"").isNotEmpty){
        for(int i = 0; i < config.breakdownLevels!.length; i++){
          if(config.breakdownLevels![i].breakdownLevel == data.config?.breakdownLevel){
            deformation.breakdownLevelIndex = i;
            break;
          }
        }
      }
    }
    

    for(int i = 0; i < config.dislays.length; i++){
      if(config.dislays[i].stemDisplay == data.config?.stemDisplay && config.dislays[i].optionDisplay == data.config?.optionDisplay){
        deformation.displayIndex = i;
        break;
      }
    }

    deformation.deformation = config;

    return deformation;
  }



  /// 获取变形数据
  static QuizDeformationConfigModel? getQuizDeformationData(QuizModel? data){
    if(data == null) return null;
    if(data.type == null) return null;
    switch (data.type) {
      case ExerciseType.PRONUNCIATION_ASSESSMENT:
        return _PRONUNCIATION_ASSESSMENT();
      case ExerciseType.PRONUNCIATION_BREAKDOWN:
        return _PRONUNCIATION_BREAKDOWN();
      case ExerciseType.IMMERSIVE_CHAIN:
        return _IMMERSIVE_CHAIN();
      case ExerciseType.SINGLE_CHOICE:
        return _SINGLE_CHOICE();
      case ExerciseType.GRID_CONNECTION:
        return _GRID_CONNECTION();
      case ExerciseType.CLASSIFY_CHALLENGE:
        return _CLASSIFY_CHALLENGE();
      case ExerciseType.SENTENCE_CLOZE:
        return _SENTENCE_CLOZE();
      case ExerciseType.CONTRAST_CLOZE:
        return _CONTRAST_CLOZE();
      case ExerciseType.CLOZE_TEST:
        return _CLOZE_TEST();
      case ExerciseType.WORD_SEARCH:
        return _WORD_SEARCH();
      case ExerciseType.CROSS_WORD:
        return _CROSS_WORD();
      case ExerciseType.IMAGE_TEXT_MATCHING:
        return _IMAGE_TEXT_MATCHING();
      case ExerciseType.WORD_BUILDER:
        return _WORD_BUILDER();
      case ExerciseType.WORD_SPELLING:
        return _WORD_SPELLING();
      case ExerciseType.WORD_COMPLETION:
        return _WORD_COMPLETION();
      case ExerciseType.SOUND_BLOCKS:
        return _SOUND_BLOCKS();
      case ExerciseType.LETTER_TRACING:
        return _LETTER_TRACING();
      case ExerciseType.LISTEN_FIND_WORD:
        return _LISTEN_FIND_WORD();
      case ExerciseType.LABEL_PICTURE:
        return _LABEL_PICTURE();
      case ExerciseType.PAIR_MATCHING:
        return _PAIR_MATCHING();
      case ExerciseType.CONTEXT_CHOICE:
        return _CONTEXT_CHOICE();
    }
    return null;
  }

  /// 发音评测
  static QuizDeformationConfigModel? _PRONUNCIATION_ASSESSMENT(){
    List<QuizDeformationDisplayModel> dislays = [
      _getDisplayModel(displayText, displayText),
      _getDisplayModel(displayImageText, displayText),
      _getDisplayModel(displayImage, displayText),
    ];
    return QuizDeformationConfigModel(
      optionNumbers: [],
      inputModes: [],
      dislays: dislays,
      showOptionAudioSwitcher: false,
      optionAudio: false,
    );
  }

  /// 拼读拆解
  static QuizDeformationConfigModel? _PRONUNCIATION_BREAKDOWN(){
    List<QuizDeformationDisplayModel> dislays = [
      _getDisplayModel(displayText, displayText),
      _getDisplayModel(displayImageText, displayText),
    ];
    return QuizDeformationConfigModel(
      optionNumbers: [],
      inputModes: [],
      breakdownLevels: [
        QuizDeformationBreakdownModel(name: breakdownAutoName, breakdownLevel: breakdownAuto),
        QuizDeformationBreakdownModel(name: breakdownSyllableName, breakdownLevel: breakdownSyllable),
        QuizDeformationBreakdownModel(name: breakdownPhonemeName, breakdownLevel: breakdownPhoneme),
      ],
      dislays: dislays,
    );
  }

  /// 链式沉浸学习
  static QuizDeformationConfigModel? _IMMERSIVE_CHAIN(){
    List<QuizDeformationDisplayModel> dislays = [
      _getDisplayModel(displayText, displayImage),
      _getDisplayModel(displayImage, displayText),
      _getDisplayModel(displayText, displayAudio),
      _getDisplayModel(displayAudio, displayText),
      _getDisplayModel(displayAudio, displayImage),
      _getDisplayModel(displayImage, displayAudio),

    ];
    return QuizDeformationConfigModel(
      optionNumbers: [2, 3, 4],
      inputModes: [],
      dislays: dislays,
      showPreTeachingSwitcher: true,
      preTeaching: true,
      showOptionNumber: true,
    );
  }

  /// 单项选择
  static QuizDeformationConfigModel? _SINGLE_CHOICE(){
    List<QuizDeformationDisplayModel> dislays = [
      _getDisplayModel(displayText, displayImage),
      _getDisplayModel(displayText, displayAudio),
      _getDisplayModel(displayAudio, displayText),
      _getDisplayModel(displayAudio, displayImage),
      _getDisplayModel(displayText, displayText),
      _getDisplayModel(displayImage, displayText),
    ];
    return QuizDeformationConfigModel(
      optionNumbers: [2, 3, 4],
      inputModes: [],
      dislays: dislays,
    );
  }

  /// 宫格连线
  static QuizDeformationConfigModel? _GRID_CONNECTION(){
    List<QuizDeformationDisplayModel> dislays = [
      _getDisplayModel(displayText, displayText),
      _getDisplayModel(displayImageText, displayText),
      _getDisplayModel(displayImage, displayText),
    ];
    return QuizDeformationConfigModel(
      optionNumbers: [],
      inputModes: [],
      dislays: dislays,
    );
  }

  /// 分类挑战
  static QuizDeformationConfigModel? _CLASSIFY_CHALLENGE(){
    List<QuizDeformationDisplayModel> dislays = [
      _getDisplayModel(displayText, displayText),
      _getDisplayModel(displayImage, displayText),
      _getDisplayModel(displayText, displayImage),
      _getDisplayModel(displayAudio, displayText),
    ];
    return QuizDeformationConfigModel(
      optionNumbers: [2, 3, 4],
      showOptionNumber: true,
      stemNumbers: [2, 3, 4, 5, 6, 7, 8, 9, 10],
      showStemNumber: true,
      inputModes: [],
      dislays: dislays,
    );
  }

  /// 句子填空
  static QuizDeformationConfigModel? _SENTENCE_CLOZE(){
    List<QuizDeformationDisplayModel> dislays = [
      _getDisplayModel(displayText, displayText),
      _getDisplayModel(displayImageText, displayText),
    ];
    return QuizDeformationConfigModel(
      optionNumbers: [2, 3, 4],
      showInputMode: true,
      inputModes: [
        QuizDeformationInputModel(name: inputModelChoiceName, inputMode: inputModelChoice),
        QuizDeformationInputModel(name: inputModelTypingName, inputMode: inputModelTyping),
      ],
      dislays: dislays,
      optionAudio: false,
      showOptionAudioSwitcher: false,
    );
  }

  /// 对比填空
  static QuizDeformationConfigModel? _CONTRAST_CLOZE(){
    List<QuizDeformationDisplayModel> dislays = [
      _getDisplayModel(displayImageText, displayText),
      _getDisplayModel(displayText, displayText),
    ];
    return QuizDeformationConfigModel(
      optionNumbers: [2, 3, 4],
      showInputMode: true,
      inputModes: [
        QuizDeformationInputModel(name: inputModelChoiceName, inputMode: inputModelChoice),
        QuizDeformationInputModel(name: inputModelTypingName, inputMode: inputModelTyping),
      ],
      dislays: dislays,
    );
  }

  /// 完形填空
  static QuizDeformationConfigModel? _CLOZE_TEST(){
    List<QuizDeformationDisplayModel> dislays = [
      _getDisplayModel(displayText, displayText),
    ];
    return QuizDeformationConfigModel(
      optionNumbers: List.generate(19, (index) => index+2),
      followSentence: false,
      showFollowSentenceSwitcher: true,
      optionAudio: false,
      showOptionAudioSwitcher: false,
      showInputMode: true,
      inputModes: [
        QuizDeformationInputModel(name: inputModelChoiceName, inputMode: inputModelChoice),
        QuizDeformationInputModel(name: inputModelTypingName, inputMode: inputModelTyping),
      ],
      dislays: dislays,
    );
  }

  /// 单词搜索
  static QuizDeformationConfigModel? _WORD_SEARCH(){
    List<QuizDeformationDisplayModel> dislays = [
      _getDisplayModel(displayText, displayText),
      _getDisplayModel(displayAudio, displayText),
    ];
    return QuizDeformationConfigModel(
      optionNumbers: [6, 7, 8, 9, 10, 11, 12],
      inputModes: [],
      dislays: dislays,
    );
  
  }

  /// 纵横字谜
  static QuizDeformationConfigModel? _CROSS_WORD(){
    List<QuizDeformationDisplayModel> dislays = [
      _getDisplayModel(displayText, displayText),
    ];
    return QuizDeformationConfigModel(
      optionNumbers: [2, 3, 4],
      showInputMode: true,
      // showHighlightSwitcher: true,
      inputModes: [
        QuizDeformationInputModel(name: inputModelChoiceName, inputMode: inputModelChoice),
        QuizDeformationInputModel(name: inputModelTypingName, inputMode: inputModelTyping),
      ],
      dislays: dislays,
    );
  }

  /// 是非判断
  static QuizDeformationConfigModel? _IMAGE_TEXT_MATCHING(){
    List<QuizDeformationDisplayModel> dislays = [
      _getDisplayModel(displayImage, displayText),
      _getDisplayModel(displayImage, displayAudio),
      _getDisplayModel(displayText, displayAudio),
    ];
    return QuizDeformationConfigModel(
      optionNumbers: [2, 3, 4],
      inputModes: [],
      dislays: dislays,
    );
  }

  /// 单词拼装
  static QuizDeformationConfigModel? _WORD_BUILDER(){
    List<QuizDeformationDisplayModel> dislays = [
      _getDisplayModel(displayText, displayText),
      _getDisplayModel(displayImageText, displayText),
    ];
    return QuizDeformationConfigModel(
      optionNumbers: [],
      inputModes: [],
      dislays: dislays,
    );
  }

  /// 单词拼写
  static QuizDeformationConfigModel? _WORD_SPELLING(){
    List<QuizDeformationDisplayModel> dislays = [
      _getDisplayModel(displayImage, displayText),
      _getDisplayModel(displayImageText, displayText),

    ];
    return QuizDeformationConfigModel(
      optionNumbers: [],
      showInputMode: true,
      inputModes: [
        QuizDeformationInputModel(name: inputModelChoiceName, inputMode: inputModelChoice),
        QuizDeformationInputModel(name: inputModelTypingName, inputMode: inputModelTyping),
      ],
      dislays: dislays,
    );
  }

  /// 单词补全
  static QuizDeformationConfigModel? _WORD_COMPLETION(){
    List<QuizDeformationDisplayModel> dislays = [
      _getDisplayModel(displayImage, displayText),
      _getDisplayModel(displayImageText, displayText),
    ];
    return QuizDeformationConfigModel(
      optionNumbers: [2, 3, 4],
      showOptionNumber: true,
      showInputMode: true,
      showHighlightSwitcher: true,
      inputModes: [
        QuizDeformationInputModel(name: inputModelChoiceName, inputMode: inputModelChoice),
        QuizDeformationInputModel(name: inputModelTypingName, inputMode: inputModelTyping),
      ],
      dislays: dislays,
    );
  }

  /// 拼读积木
  static QuizDeformationConfigModel? _SOUND_BLOCKS(){
    List<QuizDeformationDisplayModel> dislays = [
      _getDisplayModel(displayImage, displayText),
      _getDisplayModel(displayImageText, displayText),
      _getDisplayModel(displayAudio, displayText),
      _getDisplayModel(displayText, displayAudio),
    ];
    return QuizDeformationConfigModel(
      optionNumbers: [],
      inputModes: [],
      breakdownLevels: [
        QuizDeformationBreakdownModel(name: breakdownAutoName, breakdownLevel: breakdownAuto),
        QuizDeformationBreakdownModel(name: breakdownSyllableName, breakdownLevel: breakdownSyllable),
        QuizDeformationBreakdownModel(name: breakdownPhonemeName, breakdownLevel: breakdownPhoneme),
      ],
      dislays: dislays,
    );
  }

  /// 单词书写
  static QuizDeformationConfigModel? _LETTER_TRACING(){
    List<QuizDeformationDisplayModel> dislays = [
      _getDisplayModel(displayText, displayText),
    ];
    return QuizDeformationConfigModel(
      optionNumbers: [],
      inputModes: [],
      dislays: dislays,
    );
  }

  /// 听音找词
  static QuizDeformationConfigModel? _LISTEN_FIND_WORD(){
    List<QuizDeformationDisplayModel> dislays = [
      _getDisplayModel(displayText, displayText),
      _getDisplayModel(displayImageText, displayText),
    ];
    return QuizDeformationConfigModel(
      optionNumbers: [],
      inputModes: [],
      dislays: dislays,
      showStemAudioSwitcher: false,
      stemAudio: true,
    );
  }

  /// 标注图片
  static QuizDeformationConfigModel? _LABEL_PICTURE(){
    List<QuizDeformationDisplayModel> dislays = [
      _getDisplayModel(displayImage, displayText),
    ];
    return QuizDeformationConfigModel(
      optionNumbers: [2, 3, 4],
      inputModes: [],
      dislays: dislays,
    );
  }

  /// 对对碰
  static QuizDeformationConfigModel? _PAIR_MATCHING(){
    List<QuizDeformationDisplayModel> dislays = [
      _getDisplayModel(displayText, displayImage),
      
      _getDisplayModel(displayText, displayAudio),
      
      _getDisplayModel(displayImage, displayAudio),
    ];
    return QuizDeformationConfigModel(// 没有加音频
      optionNumbers: [2, 3, 4],
      inputModes: [],
      dislays: dislays,
    );
  }

  /// 情境选择
  static QuizDeformationConfigModel? _CONTEXT_CHOICE(){
    List<QuizDeformationDisplayModel> dislays = [
      _getDisplayModel(displayText, displayText),
      _getDisplayModel(displayAudio, displayText),
      _getDisplayModel(displayAudio, displayAudio),
      _getDisplayModel(displayText, displayAudio),
    ];
    return QuizDeformationConfigModel(
      optionNumbers: [],
      inputModes: [],
      dislays: dislays,
      questionAudio: true,
      showQuestionAudioSwitcher: true,
    );
  }

  


  /// 获取 QuizDeformationDisplayModel
  static QuizDeformationDisplayModel _getDisplayModel(String stemDisplay, String optionDisplay){
    return QuizDeformationDisplayModel(
      stemName: displayNameMap[stemDisplay]??"", 
      stemDisplay: stemDisplay, 
      optionName: displayNameMap[optionDisplay]??"", 
      optionDisplay: optionDisplay,
    );
  }

}

class QuizDeformationModel{
  QuizDeformationConfigModel? deformation;
  /// 原来的题型数据
  QuizModel? data;
  /// 变形后的数据
  QuizModel? deformationData;
  /// 选择的题干选项变形数组的下标
  int displayIndex;
  /// 选择的选项数量数组的下标
  int optionNumberIndex;
  /// 选择的题干数量数组的下标
  int stemNumberIndex;
  /// 选择的inputModel数组的下标
  int inputModelIndex;
  /// 选择的拆分等级
  int breakdownLevelIndex;

  QuizDeformationModel({
    this.deformation,
    this.data,
    this.displayIndex = 0,
    this.inputModelIndex = 0,
    this.optionNumberIndex = 0,
    this.stemNumberIndex = 0,
    this.breakdownLevelIndex = 0,
    this.deformationData,
  });
}

class QuizDeformationConfigModel{
  /// 题干选项变形
  final List<QuizDeformationDisplayModel> dislays;

  /// 是否播放题干音频
  bool stemAudio;
  /// 是否显示题干音频的开关
  bool showStemAudioSwitcher;
  /// 题干音频开关是否合理 
  bool stemSwitcherReasonable;

  /// 是否播放选项音频
  bool optionAudio;
  /// 是否显示选项音频的开关
  bool showOptionAudioSwitcher;
  /// 选项音频开关是否合理 
  bool optionSwitcherReasonable;

  /// 是否播放问题音频
  bool questionAudio;
  /// 是否显示问题音频的开关
  bool showQuestionAudioSwitcher;

  /// 是否有预先学习
  bool preTeaching;
  /// 是否显示预先学习的开关
  bool showPreTeachingSwitcher;

  /// 是否高亮
  bool highlight;
  /// 是否显示高亮
  bool showHighlightSwitcher;

  /// 是否逐句显示
  bool followSentence;
  /// 是否显示逐句开关
  bool showFollowSentenceSwitcher;

  /// 是否显示选项数量的选择
  bool showOptionNumber;
  /// 选项数量的数组
  List<int> optionNumbers;

  /// 是否显示题干数量的选择
  bool showStemNumber;
  /// 题干数量的数组
  List<int>? stemNumbers;

  /// 选择/输入
  List<QuizDeformationInputModel> inputModes;
  /// 是否显示选择/输入的开关
  bool showInputMode;

  /// 拆分等级
  List<QuizDeformationBreakdownModel>? breakdownLevels;
  
  

  QuizDeformationConfigModel({
    required this.dislays,
    this.stemAudio = true,
    this.showStemAudioSwitcher = true,
    this.stemSwitcherReasonable = true,
    this.optionAudio = true,
    this.showOptionAudioSwitcher = true,
    this.optionSwitcherReasonable = true,
    this.questionAudio = false,
    this.showQuestionAudioSwitcher = false,
    this.showOptionNumber = false,
    required this.optionNumbers,
    this.showStemNumber = false,
    this.stemNumbers,
    this.preTeaching = false,
    this.showPreTeachingSwitcher = false,
    this.followSentence = false,
    this.showFollowSentenceSwitcher = false,
    required this.inputModes,
    this.showInputMode = false,
    this.highlight = false,
    this.showHighlightSwitcher = false,
    this.breakdownLevels,
  });
}

class QuizDeformationBreakdownModel{
  final String name;
  final String breakdownLevel;
  QuizDeformationBreakdownModel({
    this.name = DeformationDataUtils.breakdownAutoName,
    this.breakdownLevel = DeformationDataUtils.breakdownAuto,
  });
}

class QuizDeformationInputModel{
  final String name;
  final String inputMode;
  QuizDeformationInputModel({
    this.name = DeformationDataUtils.inputModelChoiceName,
    this.inputMode = DeformationDataUtils.inputModelChoice,
  });
}

class QuizDeformationDisplayModel{
  String stemName;
  String optionName;
  String stemDisplay;
  String optionDisplay;
  QuizDeformationDisplayModel({
    required this.stemName,
    this.optionName = DeformationDataUtils.displayText,
    required this.stemDisplay,
    this.optionDisplay = DeformationDataUtils.displayTextName,
  });
}
