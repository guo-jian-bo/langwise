import 'models.dart';

class QuizModel {
/*
{
  "uid": 1016,
  "type": "WORD_SPELLING_SHAPE_MATCH",
  "purpose": "LEARN",
  "reason": "",
  "stems": [
    {
      "text": "apple",
      "audioUrl": "http://track.timelywise.cn/knowledge/en/pron/1CQ64hvvUSLFgORJUCcUjrY5d7L5jM6Ryxt2HEFFVAkYLkyc.mp3?auth_key=1738825017-krf3zwtdz229-0-14d36f5465bd3f29feda1b37462f6070",
      "imageUrl": "http://img.timelywise.cn/knowledge/en/definition/Whvs5VU7SmAd8fX4rKVwye45OtCo0EnDpYNEYAkMQ6KwbSlp.jpg?auth_key=1738825017-02phgbcwmy53-0-78c38256f3455a816b0906fceec8a3a2",
      "position": [
        0
      ],
      "direction": "ACROSS",
      "category": "vegetable"
    }
  ],
  "options": [
    {
      "text": "pr",
      "positions": [
        1
      ],
      "boxs": [
        1
      ],
      "audioUrl": "http://track.timelywise.cn/knowledge/en/pron/UIlTR9KZ4aeATSDO1STeDlL8UQCPTHhBarDMDWEpiXgsqR4g.mp3?auth_key=1738825017-v5gvv5hufp3l-0-329a758abbdebb996feba89a7dff35f6",
      "imageUrl": "http://img.timelywise.cn/knowledge/en/definition/bE6r71FfPeWL1j86ahbOuCvqXaRr54hqYAJEiUvN21oqgBa5.jpg?auth_key=1738825017-m33cb6wad310-0-960a5aed9479610b4efe28cf1c11bb03",
      "isAnswer": false
    }
  ],
  "config": {
    "stemDisplay": "TEXT",
    "optionDisplay": "TEXT",
    "preTeaching": false,
    "stemAudio": true,
    "optionAudio": false,
    "followSentence": false,
    "inputMode": "TYPING",
    "optionCount": 1,
  },
  "estimatedTime": 20000
} 
*/

  int? uid;
  String? testType;
  String? type;
  String? purpose;
  String? reason;
  String? contrastTypeNid;
  List<QuizModelContentList?>? contentList;
  List<QuizModelStems?>? stems;
  List<QuizModelOptions?>? options;
  List<QuizModelQuestions?>? questions;
  List<QuizModelGloss?>? guide;
  QuizModelConfig? config;
  int? estimatedTime;
  String? status;
  String? access;
  bool? correct;

  /// correct=正确 fail=失败 skipping=跳过
  String? result;
  QuizModelContext? context;
  int? missionIndex;
  int? score;

  /// 此题目用的时长 秒
  double? duration;

  /// 是否可以编辑题目
  bool? editable;

  /// 是否可以重新生成
  bool? regenerable;

  /// 优秀
  bool get isExcellent => result == 'excellent';

  /// 良好
  bool get isGood => result == 'good';

  /// 较差
  bool get isPoor => result == 'poor';

  /// 已经学习
  bool get isLearned => status == 'LEARNED';

  /// 正在学习
  bool get isLearning => status == 'LEARNING';

  /// 未学习
  bool get isUnlearned => status == 'UNLEARNED';

  /// 是否上架
  bool get accessNormal => access == "NORMAL";

  /// 是否下架
  bool get accessInternal => access == "INTERNAL";

  /// 是否删除
  bool get accessDelete => access == "DELETE";

  /// 上下架状态
  String get accessStr {
    if (access == "NORMAL") {
      return "上架";
    } else if (access == "INTERNAL") {
      return "下架";
    } else if (access == "DELETE") {
      return "删除";
    } else {
      return "";
    }
  }

  QuizModel({
    this.uid,
    this.type,
    this.purpose,
    this.reason,
    this.contrastTypeNid,
    this.contentList,
    this.stems,
    this.options,
    this.questions,
    this.guide,
    this.config,
    this.status,
    this.access,
    this.correct,
    this.result,
    this.estimatedTime,
    this.context,
    this.missionIndex,
    this.score,
    this.duration,
    this.editable,
    this.regenerable,
  });

  QuizModel.fromJson(Map<String, dynamic> json) {
    uid = json['uid']?.toInt();
    testType = json['testType']?.toString();
    type = json['type']?.toString();
    purpose = json['purpose']?.toString();
    reason = json['reason']?.toString();
    contrastTypeNid = json['contrastTypeNid']?.toString();
    status = json['status']?.toString();
    access = json['access']?.toString();
    correct = json['correct'];
    result = json['result']?.toString();
    if (json['contentList'] != null) {
      final v = json['contentList'];
      final arr0 = <QuizModelContentList>[];
      v.forEach((v) {
        arr0.add(QuizModelContentList.fromJson(v));
      });
      contentList = arr0;
    }

    if (json['stems'] != null) {
      final v = json['stems'];
      final arr0 = <QuizModelStems>[];
      v.forEach((v) {
        arr0.add(QuizModelStems.fromJson(v));
      });
      stems = arr0;
    }
    if (json['options'] != null) {
      final v = json['options'];
      final arr0 = <QuizModelOptions>[];
      v.forEach((v) {
        arr0.add(QuizModelOptions.fromJson(v));
      });
      options = arr0;
    }
    if (json['questions'] != null) {
      final v = json['questions'];
      final arr0 = <QuizModelQuestions>[];
      v.forEach((v) {
        arr0.add(QuizModelQuestions.fromJson(v));
      });
      questions = arr0;
    }
    if (json['guide'] != null) {
      final v = json['guide'];
      final arr0 = <QuizModelGloss>[];
      v.forEach((v) {
        arr0.add(QuizModelGloss.fromJson(v));
      });
      guide = arr0;
    }

    config = (json['config'] != null)
        ? QuizModelConfig.fromJson(json['config'])
        : null;
    estimatedTime = json['estimatedTime']?.toInt();
    context = (json['context'] != null)
        ? QuizModelContext.fromJson(json['context'])
        : null;
    missionIndex = json['missionIndex']?.toInt();
    score = json['score']?.toInt();
    duration = json['duration']?.toDouble();
    editable = json['editable'];
    regenerable = json['regenerable'];
    _normalizeVideoDisplayConfig();
  }

  bool get _hasStemVideoData {
    return stems?.any((stem) => stem?.video?.hasPlayableSource == true) ??
        false;
  }

  bool get _hasOptionVideoData {
    if (type == 'IMMERSIVE_CHAIN' || type == 'PAIR_MATCHING') {
      return stems?.any((stem) => stem?.video?.hasPlayableSource == true) ??
          false;
    }
    return options?.any((option) => option?.video?.hasPlayableSource == true) ??
        false;
  }

  void _normalizeVideoDisplayConfig() {
    if (config == null) return;
    if (_hasStemVideoData) {
      if (config!.stemDisplay == 'IMAGE') {
        config!.stemDisplay = 'VIDEO';
      } else if (config!.stemDisplay == 'IMAGE_TEXT') {
        config!.stemDisplay = 'VIDEO_TEXT';
      }
    }
    if (_hasOptionVideoData) {
      if (config!.optionDisplay == 'IMAGE') {
        config!.optionDisplay = 'VIDEO';
      } else if (config!.optionDisplay == 'IMAGE_TEXT') {
        config!.optionDisplay = 'VIDEO_TEXT';
      }
    }
    _normalizeVideoToImageForAudioMismatch();
  }

  void _normalizeVideoToImageForAudioMismatch() {
    if (config == null) return;
    if (type != 'CLASSIFY_CHALLENGE' && type != 'PAIR_MATCHING') return;
    final stemDisplay = config!.stemDisplay;
    final optionDisplay = config!.optionDisplay;
    if (stemDisplay == 'VIDEO' && optionDisplay == 'AUDIO') {
      config!.stemDisplay = 'IMAGE';
      return;
    }
    if (stemDisplay == 'AUDIO' && optionDisplay == 'VIDEO') {
      config!.optionDisplay = 'IMAGE';
    }
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['uid'] = uid;
    data['testType'] = testType;
    data['type'] = type;
    data['purpose'] = purpose;
    data['reason'] = reason;
    data['contrastTypeNid'] = contrastTypeNid;

    if (contentList != null) {
      final v = contentList;
      final arr0 = [];
      v!.forEach((v) {
        arr0.add(v!.toJson());
      });
      data['contentList'] = arr0;
    }

    if (stems != null) {
      final v = stems;
      final arr0 = [];
      v!.forEach((v) {
        arr0.add(v!.toJson());
      });
      data['stems'] = arr0;
    }
    if (options != null) {
      final v = options;
      final arr0 = [];
      v!.forEach((v) {
        arr0.add(v!.toJson());
      });
      data['options'] = arr0;
    }
    if (questions != null) {
      final v = questions;
      final arr0 = [];
      v!.forEach((v) {
        arr0.add(v!.toJson());
      });
      data['questions'] = arr0;
    }
    if (guide != null) {
      final v = guide;
      final arr0 = [];
      v!.forEach((v) {
        arr0.add(v!.toJson());
      });
      data['guide'] = arr0;
    }

    if (config != null) {
      data['config'] = config!.toJson();
    }
    data['status'] = status;
    data['access'] = access;
    data['correct'] = correct;
    data['result'] = result;
    data['estimatedTime'] = estimatedTime;
    if (context != null) {
      data['context'] = context!.toJson();
    }
    data['missionIndex'] = missionIndex;
    data['score'] = score;
    data['duration'] = duration;
    data['editable'] = editable;
    data['regenerable'] = regenerable;
    return data;
  }
}

class QuizModelGloss {
  String? text;
  String? lang;

  QuizModelGloss({
    this.text,
    this.lang,
  });

  QuizModelGloss.fromJson(Map<String, dynamic> json) {
    text = json['text']?.toString();
    lang = json['lang']?.toString();
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['text'] = text;
    data['lang'] = lang;
    return data;
  }
}

class QuizModelOptionsExplanation {
  String? text;
  String? lang;

  QuizModelOptionsExplanation({
    this.text,
    this.lang,
  });

  QuizModelOptionsExplanation.fromJson(Map<String, dynamic> json) {
    text = json['text']?.toString();
    lang = json['lang']?.toString();
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['text'] = text;
    data['lang'] = lang;
    return data;
  }
}

class QuizModelContentList {
  // {
  //   "type": "EN_WORD",
  //   "uid": 117367,
  //   "semanticId": 692454
  // }

  String? type;
  int? uid;
  int? semanticId;

  QuizModelContentList({
    this.type,
    this.uid,
    this.semanticId,
  });

  QuizModelContentList.fromJson(Map<String, dynamic> json) {
    type = json['type']?.toString();
    uid = json['uid']?.toInt();
    semanticId = json['semanticId']?.toInt();
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['type'] = type;
    data['uid'] = uid;
    data['semanticId'] = semanticId;
    return data;
  }
}

class QuizModelContext {
  int? courseId;
  int? levelId;
  int? moduleId;
  int? unitId;
  int? lessonId;
  int? examId;
  int? missionId;
  int? assessmentId;
  int? testId;
  String? planDate;
  String? groupType;

  QuizModelContext({
    this.courseId,
    this.levelId,
    this.moduleId,
    this.unitId,
    this.lessonId,
    this.examId,
    this.missionId,
    this.assessmentId,
    this.testId,
    this.planDate,
    this.groupType,
  });

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['courseId'] = courseId;
    data['levelId'] = levelId;
    data['moduleId'] = moduleId;
    data['unitId'] = unitId;
    data['lessonId'] = lessonId;
    data['examId'] = examId;
    data['missionId'] = missionId;
    data['assessmentId'] = assessmentId;
    data['testId'] = testId;
    data['planDate'] = planDate;
    data['groupType'] = groupType;
    return data;
  }

  QuizModelContext.fromJson(Map<String, dynamic> json) {
    courseId = json['courseId']?.toInt();
    levelId = json['levelId']?.toInt();
    moduleId = json['moduleId']?.toInt();
    unitId = json['unitId']?.toInt();
    lessonId = json['lessonId']?.toInt();
    examId = json['examId']?.toInt();
    missionId = json['missionId']?.toInt();
    assessmentId = json['assessmentId']?.toInt();
    testId = json['testId']?.toInt();
    planDate = json['planDate']?.toString();
    groupType = json['groupType']?.toString();
  }
}

class QuizModelConfigBreakdownLevelEnum {
  /// 音素
  static const String phoneme = "PHONEME";

  /// 音节
  static const String syllable = "SYLLABLE";
}

class QuizModelConfig {
/*
{
  "stemDisplay": "TEXT",
  "optionDisplay": "TEXT",
  "preTeaching": false,
  "stemAudio": true,
  "optionAudio": false,
  "followSentence": false,
  "inputMode": "TYPING",
  "breakdownLevel": "AUTO",
  "optionCount": 1,
  "questionAudio": false,
  "highlight": false
} 
*/

  String? stemDisplay;
  String? optionDisplay;
  bool? preTeaching;
  bool? stemAudio;
  bool? optionAudio;
  bool? questionAudio;
  bool? followSentence;
  bool? highlight;
  String? inputMode;
  String? breakdownLevel;
  int? optionCount;
  int? uid;
  bool? autoAlign;

  QuizModelConfig({
    this.stemDisplay,
    this.optionDisplay,
    this.preTeaching,
    this.stemAudio,
    this.optionAudio,
    this.followSentence,
    this.highlight,
    this.inputMode,
    this.breakdownLevel,
    this.optionCount,
    this.uid,
    this.autoAlign,
  });

  QuizModelConfig.fromJson(Map<String, dynamic> json) {
    stemDisplay = json['stemDisplay']?.toString();
    optionDisplay = json['optionDisplay']?.toString();
    preTeaching = json['preTeaching'];
    stemAudio = json['stemAudio'];
    optionAudio = json['optionAudio'];
    questionAudio = json['questionAudio'];
    followSentence = json['followSentence'];
    highlight = json['highlight'];
    inputMode = json['inputMode']?.toString();
    breakdownLevel = json['breakdownLevel']?.toString();
    optionCount = json['optionCount']?.toInt();
    uid = json['uid']?.toInt();
    autoAlign = json['autoAlign'];
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['stemDisplay'] = stemDisplay;
    data['optionDisplay'] = optionDisplay;
    data['preTeaching'] = preTeaching;
    data['stemAudio'] = stemAudio;
    data['optionAudio'] = optionAudio;
    data['questionAudio'] = questionAudio;
    data['followSentence'] = followSentence;
    data['highlight'] = highlight;
    data['inputMode'] = inputMode;
    data['breakdownLevel'] = breakdownLevel;
    data['optionCount'] = optionCount;
    data['uid'] = uid;
    data['autoAlign'] = autoAlign;
    return data;
  }

  // 是否图文混排
  bool get isImageText =>
      stemDisplay == 'IMAGE_TEXT' || stemDisplay == 'VIDEO_TEXT';
  bool get stemIsVideoText => stemDisplay == 'VIDEO_TEXT';

  /// stem是否是TEXT
  bool get stemIsText => stemDisplay == "TEXT";

  /// stem是否 是IMAGE
  bool get stemIsImage => stemDisplay == "IMAGE";

  /// stem是否是音频
  bool get stemIsAudio => stemDisplay == "AUDIO";

  bool get stemIsVideo => stemDisplay == "VIDEO";

  ///option是否是TEXT
  bool get optionIsText => optionDisplay == "TEXT";

  ///option 是否是AUDIO
  bool get optionIsAudio => optionDisplay == "AUDIO";

  /// option是否是IMAGE
  bool get optionIsImage => optionDisplay == "IMAGE";

  bool get optionIsVideo => optionDisplay == "VIDEO";

  bool get isTyping => inputMode == "TYPING";

  bool get isChoice => inputMode == "CHOICE";

  QuizInputModeEnum get inputModeEnum => QuizInputModeEnum.fromValue(inputMode);

  /// 是否允许播放题干音频
  bool get isStemAudioPermitted => stemAudio != null && stemAudio!;

  /// 是否允许播放选项音频
  bool get isOptionAudioPermitted => optionAudio != null && optionAudio!;

  // 对对碰
  String get stemOptionDisplay => "${stemDisplay ?? ""}_${optionDisplay ?? ''}";
}

class QuizModelOptions {
/*
{
  "text": "pr",
  "positions": [
    1
  ],
  "boxs": [
    1
  ],
  "audioUrl": "http://track.timelywise.cn/knowledge/en/pron/UIlTR9KZ4aeATSDO1STeDlL8UQCPTHhBarDMDWEpiXgsqR4g.mp3?auth_key=1738825017-v5gvv5hufp3l-0-329a758abbdebb996feba89a7dff35f6",
  "imageUrl": "http://img.timelywise.cn/knowledge/en/definition/bE6r71FfPeWL1j86ahbOuCvqXaRr54hqYAJEiUvN21oqgBa5.jpg?auth_key=1738825017-m33cb6wad310-0-960a5aed9479610b4efe28cf1c11bb03",
  "isAnswer": false
} 
*/

  String? text;
  String? altText;
  String? textAss;
  List<int?>? positions;
  List<double?>? boxs;
  String? audioUrl;
  String? audioFileUrl;
  String? imageUrl;
  String? imageFileUrl;
  QuizModelVideo? video;
  bool? isAnswer;
  bool? autoAlign;
  List<QuizModelOptionsExplanation?>? explanation;
  QuizModelContentList? content;
  int? difficulty;

  /// 不要用这个字段 这个字段是外部临时使用
  int? position;

  QuizModelOptions({
    this.text,
    this.altText,
    this.textAss,
    this.positions,
    this.boxs,
    this.audioUrl,
    this.audioFileUrl,
    this.imageUrl,
    this.imageFileUrl,
    this.video,
    this.isAnswer,
    this.autoAlign,
    this.difficulty,
    this.position,
    this.explanation,
    this.content,
  });

  QuizModelOptions.fromJson(Map<String, dynamic> json) {
    text = json['text']?.toString();
    altText = json['altText']?.toString();
    textAss = json['textAss']?.toString();
    if (json['positions'] != null) {
      final v = json['positions'];
      final arr0 = <int?>[];
      v.forEach((v) {
        arr0.add(v?.toInt());
      });
      positions = arr0;
    }
    if (json['boxs'] != null) {
      final v = json['boxs'];
      final arr0 = <double>[];
      v.forEach((v) {
        arr0.add(v.toDouble());
      });
      boxs = arr0;
    }
    audioUrl = json['audioUrl']?.toString();
    audioFileUrl = json['audioFileUrl']?.toString();
    imageUrl = json['imageUrl']?.toString();
    imageFileUrl = json['imageFileUrl']?.toString();
    video =
        json['video'] != null ? QuizModelVideo.fromJson(json['video']) : null;
    isAnswer = json['isAnswer'];
    autoAlign = json['autoAlign'];
    difficulty = json['difficulty']?.toInt();
    position = int.tryParse(json['position']?.toString() ?? '');
    if (json['explanation'] != null) {
      final v = json['explanation'];
      final arr0 = <QuizModelOptionsExplanation?>[];
      v.forEach((v) {
        arr0.add(QuizModelOptionsExplanation.fromJson(v));
      });
      explanation = arr0;
    }
    content = json['content'] != null
        ? QuizModelContentList.fromJson(json['content'])
        : null;
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['text'] = text;
    data['altText'] = altText;
    data['textAss'] = textAss;
    if (positions != null) {
      final v = positions;
      final arr0 = [];
      v!.forEach((v) {
        arr0.add(v);
      });
      data['positions'] = arr0;
    }
    if (boxs != null) {
      final v = boxs;
      final arr0 = [];
      v!.forEach((v) {
        arr0.add(v);
      });
      data['boxs'] = arr0;
    }
    data['audioUrl'] = audioUrl;
    data['audioFileUrl'] = audioFileUrl;
    data['imageUrl'] = imageUrl;
    data['imageFileUrl'] = imageFileUrl;
    if (video != null) {
      data['video'] = video?.toJson();
    }
    data['difficulty'] = difficulty;
    data['isAnswer'] = isAnswer;
    data['autoAlign'] = autoAlign;
    data['position'] = position;
    if (explanation != null) {
      final v = explanation;
      final arr0 = [];
      v!.forEach((v) {
        arr0.add(v?.toJson());
      });
      data['explanation'] = arr0;
    }
    if (content != null) {
      data['content'] = content?.toJson();
    }
    return data;
  }
}

class QuizModelStems {
/*
{
  "text": "apple",
  "audioUrl": "http://track.timelywise.cn/knowledge/en/pron/1CQ64hvvUSLFgORJUCcUjrY5d7L5jM6Ryxt2HEFFVAkYLkyc.mp3?auth_key=1738825017-krf3zwtdz229-0-14d36f5465bd3f29feda1b37462f6070",
  "imageUrl": "http://img.timelywise.cn/knowledge/en/definition/Whvs5VU7SmAd8fX4rKVwye45OtCo0EnDpYNEYAkMQ6KwbSlp.jpg?auth_key=1738825017-02phgbcwmy53-0-78c38256f3455a816b0906fceec8a3a2",
  "position": [
    0
  ],
  "direction": "ACROSS",
  "category": "vegetable"
} 
*/

  String? text;
  String? altText;
  String? audioUrl;
  String? audioFileUrl;
  String? textAss;
  String? imageUrl;
  String? imageFileUrl;
  QuizModelVideo? video;
  List<int?>? position;
  String? direction;
  String? category;
  List<QuizModelGloss?>? gloss;
  List<QuizModelGloss?>? label;
  List<QuizModelStemSlot?>? slots;
  QuizModelContentList? content;
  int? difficulty;

  int? imageId;
  int? styleId;

  QuizModelStems({
    this.text,
    this.altText,
    this.audioUrl,
    this.audioFileUrl,
    this.textAss,
    this.imageUrl,
    this.imageFileUrl,
    this.video,
    this.position,
    this.direction,
    this.category,
    this.imageId,
    this.styleId,
    this.gloss,
    this.label,
    this.slots,
    this.content,
    this.difficulty,
  });

  QuizModelStems.fromJson(Map<String, dynamic> json) {
    text = json['text']?.toString();
    audioUrl = json['audioUrl']?.toString();
    altText = json['altText']?.toString();
    audioFileUrl = json['audioFileUrl']?.toString();
    textAss = json['textAss']?.toString();
    imageUrl = json['imageUrl']?.toString();
    imageFileUrl = json['imageFileUrl']?.toString();
    video =
        json['video'] != null ? QuizModelVideo.fromJson(json['video']) : null;
    if (json['position'] != null) {
      final v = json['position'];
      final arr0 = <int>[];
      v.forEach((v) {
        arr0.add(v.toInt());
      });
      position = arr0;
    }
    direction = json['direction']?.toString();
    category = json['category']?.toString();
    if (json['gloss'] != null) {
      final v = json['gloss'];
      final arr0 = <QuizModelGloss?>[];
      v.forEach((v) {
        arr0.add(QuizModelGloss.fromJson(v));
      });
      gloss = arr0;
    }
    if (json['label'] != null) {
      final v = json['label'];
      final arr0 = <QuizModelGloss?>[];
      v.forEach((v) {
        arr0.add(QuizModelGloss.fromJson(v));
      });
      label = arr0;
    }

    if (json['slots'] != null) {
      final v = json['slots'];
      final arr0 = <QuizModelStemSlot?>[];
      v.forEach((v) {
        arr0.add(QuizModelStemSlot.fromJson(v));
      });
      slots = arr0;
    }

    content = json['content'] != null
        ? QuizModelContentList.fromJson(json['content'])
        : null;
    difficulty = json['difficulty']?.toInt();

    imageId = int.tryParse(json['imageId']?.toString() ?? '');
    styleId = int.tryParse(json['styleId']?.toString() ?? '');
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['text'] = text;
    data['altText'] = altText;
    data['audioUrl'] = audioUrl;
    data['audioFileUrl'] = audioFileUrl;
    data['textAss'] = textAss;
    data['imageUrl'] = imageUrl;
    data['imageFileUrl'] = imageFileUrl;
    if (video != null) {
      data['video'] = video?.toJson();
    }
    if (position != null) {
      final v = position;
      final arr0 = [];
      v!.forEach((v) {
        arr0.add(v);
      });
      data['position'] = arr0;
    }
    data['direction'] = direction;
    data['category'] = category;
    if (gloss != null) {
      final v = gloss;
      final arr0 = [];
      v!.forEach((v) {
        arr0.add(v?.toJson());
      });
      data['gloss'] = arr0;
    }
    if (label != null) {
      final v = label;
      final arr0 = [];
      v!.forEach((v) {
        arr0.add(v?.toJson());
      });
      data['label'] = arr0;
    }

    if (slots != null) {
      final v = slots;
      final arr0 = [];
      v!.forEach((v) {
        arr0.add(v?.toJson());
      });
      data['slots'] = arr0;
    }

    if (content != null) {
      data['content'] = content?.toJson();
    }
    data['difficulty'] = difficulty;

    data['styleId'] = styleId;
    data['imageId'] = imageId;
    return data;
  }

  @override
  int get hashCode => text.hashCode;

  @override
  bool operator ==(Object other) =>
      other is QuizModelStems && text == other.text;
}

class QuizModelStemSlot {
  String? slotKey;
  List<QuizModelGloss?>? languages;
  List<QuizModelGloss?>? categoryName;
  String? text;
  bool? controlled;
  bool? required;
  String? category;
  String? color;

  QuizModelStemSlot({
    this.slotKey,
    this.languages,
    this.categoryName,
    this.text,
    this.controlled,
    this.required,
    this.category,
    this.color,
  });

  QuizModelStemSlot.fromJson(Map<String, dynamic> json) {
    slotKey = json['slotKey']?.toString();
    if (json['languages'] != null) {
      final v = json['languages'];
      final arr0 = <QuizModelGloss?>[];
      v.forEach((v) {
        arr0.add(QuizModelGloss.fromJson(v));
      });
      languages = arr0;
    }
    if (json['categoryName'] != null) {
      final v = json['categoryName'];
      final arr0 = <QuizModelGloss?>[];
      v.forEach((v) {
        arr0.add(QuizModelGloss.fromJson(v));
      });
      categoryName = arr0;
    }
    text = json['text']?.toString();
    controlled = _parseQuizModelStemSlotBool(json['controlled']);
    required = _parseQuizModelStemSlotBool(json['required']);
    category = json['category']?.toString();
    color = json['color']?.toString();
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['slotKey'] = slotKey;
    if (languages != null) {
      final v = languages;
      final arr0 = [];
      v!.forEach((v) {
        arr0.add(v?.toJson());
      });
      data['languages'] = arr0;
    }
    if (categoryName != null) {
      final v = categoryName;
      final arr0 = [];
      v!.forEach((v) {
        arr0.add(v?.toJson());
      });
      data['categoryName'] = arr0;
    }
    data['text'] = text;
    data['controlled'] = controlled;
    data['required'] = required;
    data['category'] = category;
    data['color'] = color;
    return data;
  }
}

bool? _parseQuizModelStemSlotBool(dynamic value) {
  if (value is bool) {
    return value;
  }
  if (value is num) {
    return value != 0;
  }
  if (value is String) {
    final String s = value.trim().toLowerCase();
    if (s.isEmpty) {
      return null;
    }
    if (s == 'true' || s == '1') {
      return true;
    }
    if (s == 'false' || s == '0') {
      return false;
    }
  }
  return null;
}

class QuizModelVideo {
  String? videoUrl;
  String? videoFileUrl;
  String? videoKey;
  double? duration;
  double? startSeconds;
  double? endSeconds;
  bool? isMute;
  List<String?>? lines;
  String? ass;
  List<QuizModelTranslateAss>? translateAss;

  QuizModelVideo({
    this.videoUrl,
    this.videoFileUrl,
    this.videoKey,
    this.duration,
    this.startSeconds,
    this.endSeconds,
    this.isMute,
    this.lines,
    this.ass,
    this.translateAss,
  });

  bool get hasPlayableSource {
    return (videoFileUrl?.trim().isNotEmpty ?? false) ||
        (videoUrl?.trim().isNotEmpty ?? false) ||
        (videoKey?.trim().isNotEmpty ?? false);
  }

  QuizModelVideo.fromJson(Map<String, dynamic> json) {
    videoUrl = json['videoUrl']?.toString();
    videoFileUrl = json['videoFileUrl']?.toString();
    videoKey = json['videoKey']?.toString();
    duration = (json['duration'] as num?)?.toDouble();
    startSeconds = (json['startSeconds'] as num?)?.toDouble();
    endSeconds = (json['endSeconds'] as num?)?.toDouble();
    final dynamic muteValue = json['isMute'];
    if (muteValue is bool) {
      isMute = muteValue;
    } else if (muteValue is num) {
      isMute = muteValue != 0;
    } else if (muteValue is String) {
      final String s = muteValue.trim().toLowerCase();
      if (s.isEmpty) {
        isMute = null;
      } else {
        isMute = s == 'true' || s == '1';
      }
    } else {
      isMute = null;
    }
    if (json['lines'] != null && json['lines'] is List) {
      final v = json['lines'];
      final arr0 = <String?>[];
      v.forEach((v) {
        arr0.add(v?.toString());
      });
      lines = arr0;
    }
    ass = json['ass']?.toString();
    if (json['translateAss'] != null && json['translateAss'] is List) {
      final v = json['translateAss'];
      final arr0 = <QuizModelTranslateAss>[];
      v.forEach((v) {
        arr0.add(QuizModelTranslateAss.fromJson(v));
      });
      translateAss = arr0;
    }
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['videoUrl'] = videoUrl;
    data['videoFileUrl'] = videoFileUrl;
    data['videoKey'] = videoKey;
    data['duration'] = duration;
    data['startSeconds'] = startSeconds;
    data['endSeconds'] = endSeconds;
    data['isMute'] = isMute;
    if (lines != null) {
      final v = lines;
      final arr0 = [];
      v!.forEach((v) {
        arr0.add(v);
      });
      data['lines'] = arr0;
    }
    data['ass'] = ass;
    if (translateAss != null) {
      final v = translateAss;
      final arr0 = [];
      v!.forEach((v) {
        arr0.add(v.toJson());
      });
      data['translateAss'] = arr0;
    }
    return data;
  }

  String? get chineseTranslateAss {
    if (translateAss == null || translateAss!.isEmpty) return null;
    for (var item in translateAss!) {
      if (item.lang == 'zh') {
        return item.text;
      }
    }
    return null;
  }
}

class QuizModelTranslateAss {
  String? lang;
  String? text;

  QuizModelTranslateAss({
    this.lang,
    this.text,
  });

  QuizModelTranslateAss.fromJson(Map<String, dynamic> json) {
    lang = json['lang']?.toString();
    text = json['text']?.toString();
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['lang'] = lang;
    data['text'] = text;
    return data;
  }
}

///
/// Code generated by jsonToDartModel https://ashamp.github.io/jsonToDartModel/
///
class QuizModelQuestionsOptions {
/*
{
  "text": "Friday",
  "audioUrl": "http://track.timelywise.cn/knowledge/en/pron/JEsZUMTBlEX1zZUaiDF0gXUJmsixn5lYCE3pKX4okU8BQFh9.mp3?auth_key=1739502283-ythab9rxgfeh-0-6eba2acdb6f364128962785e224aab45",
  "isAnswer": false
} 
*/

  String? text;
  String? audioUrl;
  String? audioFileUrl;
  QuizModelVideo? video;
  bool? isAnswer;
  QuizModelContentList? content;

  QuizModelQuestionsOptions({
    this.text,
    this.audioUrl,
    this.audioFileUrl,
    this.video,
    this.isAnswer,
    this.content,
  });
  QuizModelQuestionsOptions.fromJson(Map<String, dynamic> json) {
    text = json['text']?.toString();
    audioUrl = json['audioUrl']?.toString();
    audioFileUrl = json['audioFileUrl']?.toString();
    video =
        json['video'] != null ? QuizModelVideo.fromJson(json['video']) : null;
    isAnswer = json['isAnswer'];
    content = json['content'] != null
        ? QuizModelContentList.fromJson(json['content'])
        : null;
  }
  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['text'] = text;
    data['audioUrl'] = audioUrl;
    data['audioFileUrl'] = audioFileUrl;
    if (video != null) {
      data['video'] = video?.toJson();
    }
    data['isAnswer'] = isAnswer;
    if (content != null) {
      data['content'] = content?.toJson();
    }
    return data;
  }
}

class QuizModelQuestions {
/*
{
  "question": "What day is today？",
  "audioUrl": "http://track.timelywise.cn/knowledge/en/pron/nyScthaMF15G2dmkUHQjdmrYL4VVJgbvq4ZInKzHhAYiCFIF.mp3?auth_key=1739502283-dt1dwhf21rgx-0-df84dea8894757112941dd1708f6b478",
  "audioFileUrl": "asdas",
  "imageUrl": "asdasds",
  "imageFileUrl": "asdsadsa",
  "options": [
    {
      "text": "Friday",
      "audioUrl": "http://track.timelywise.cn/knowledge/en/pron/JEsZUMTBlEX1zZUaiDF0gXUJmsixn5lYCE3pKX4okU8BQFh9.mp3?auth_key=1739502283-ythab9rxgfeh-0-6eba2acdb6f364128962785e224aab45",
      "isAnswer": false
    }
  ],
  "position": 1
} 
*/

  String? question;
  String? audioUrl;
  String? audioFileUrl;
  String? imageUrl;
  String? imageFileUrl;
  QuizModelVideo? video;
  List<QuizModelQuestionsOptions?>? options;
  int? position;
  List<QuizModelOptionsExplanation?>? explanation;

  QuizModelQuestions({
    this.question,
    this.audioUrl,
    this.audioFileUrl,
    this.imageUrl,
    this.imageFileUrl,
    this.video,
    this.options,
    this.position,
    this.explanation,
  });
  QuizModelQuestions.fromJson(Map<String, dynamic> json) {
    question = json['question']?.toString();
    audioUrl = json['audioUrl']?.toString();
    audioFileUrl = json['audioFileUrl']?.toString();
    imageUrl = json['imageUrl']?.toString();
    imageFileUrl = json['imageFileUrl']?.toString();
    video =
        json['video'] != null ? QuizModelVideo.fromJson(json['video']) : null;
    if (json['options'] != null && (json['options'] is List)) {
      final v = json['options'];
      final arr0 = <QuizModelQuestionsOptions>[];
      v.forEach((v) {
        arr0.add(QuizModelQuestionsOptions.fromJson(v));
      });
      options = arr0;
    }
    position = int.tryParse(json['position']?.toString() ?? '');
    if (json['explanation'] != null) {
      final v = json['explanation'];
      final arr0 = <QuizModelOptionsExplanation?>[];
      v.forEach((v) {
        arr0.add(QuizModelOptionsExplanation.fromJson(v));
      });
      explanation = arr0;
    }
  }
  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['question'] = question;
    data['audioUrl'] = audioUrl;
    data['audioFileUrl'] = audioFileUrl;
    data['imageUrl'] = imageUrl;
    data['imageFileUrl'] = imageFileUrl;
    if (video != null) {
      data['video'] = video?.toJson();
    }
    if (options != null) {
      final v = options;
      final arr0 = [];
      v!.forEach((v) {
        arr0.add(v!.toJson());
      });
      data['options'] = arr0;
    }
    data['position'] = position;
    if (explanation != null) {
      final v = explanation;
      final arr0 = [];
      v!.forEach((v) {
        arr0.add(v?.toJson());
      });
      data['explanation'] = arr0;
    }
    return data;
  }
}
