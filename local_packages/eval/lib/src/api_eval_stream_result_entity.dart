import 'dart:convert';

class ApiEvalStreamResultEntity {
  ApiEvalStreamResultResultEntity? result;
  String? requestId;
  String? errorCode;
  String? action;

  ApiEvalStreamResultEntity();

  factory ApiEvalStreamResultEntity.fromJson(Map<String, dynamic> json) {
    final ApiEvalStreamResultEntity apiEvalVoiceResultEntity = ApiEvalStreamResultEntity();
    apiEvalVoiceResultEntity.result =
        json['result'] == null ? null : (json['result']).map((e) => ApiEvalStreamResultResultEntity.fromJson(e));
    apiEvalVoiceResultEntity.requestId = json['requestId'];
    apiEvalVoiceResultEntity.errorCode = json['errorCode'];
    apiEvalVoiceResultEntity.action = json['action'];
    return apiEvalVoiceResultEntity;
  }

  Map<String, dynamic> toJson() =>
      {'intonation': result?.toJson(), 'requestId': requestId, 'errorCode': errorCode, 'action': action};

  @override
  String toString() {
    return jsonEncode(this);
  }
}

class ApiEvalStreamResultResultEntity {
  String? refText;
  num? pronunciation;
  num? start;
  List<ApiEvalStreamResultResultWords>? words;
  num? fluency;
  num? speed;
  num? integrity;
  String? service;
  num? overall;
  num? end;
  bool? isFinal;
  String? status;

  ApiEvalStreamResultResultEntity();

  factory ApiEvalStreamResultResultEntity.fromJson(Map<String, dynamic> json) {
    final ApiEvalStreamResultResultEntity apiEvalVoiceResultEntity = ApiEvalStreamResultResultEntity();
    apiEvalVoiceResultEntity.refText = json['refText'];
    apiEvalVoiceResultEntity.pronunciation = json['pronunciation'];
    apiEvalVoiceResultEntity.start = json['start'];
    apiEvalVoiceResultEntity.words = json['words'] == null
        ? null
        : (json['words'] as List<dynamic>).map((e) => ApiEvalStreamResultResultWords.fromJson(e)).toList();
    apiEvalVoiceResultEntity.fluency = json['fluency'];
    apiEvalVoiceResultEntity.speed = json['speed'];
    apiEvalVoiceResultEntity.integrity = json['integrity'];
    apiEvalVoiceResultEntity.service = json['service'];
    apiEvalVoiceResultEntity.overall = json['overall'];
    apiEvalVoiceResultEntity.end = json['end'];
    apiEvalVoiceResultEntity.isFinal = json['isFinal'];
    apiEvalVoiceResultEntity.status = json['status'];
    return apiEvalVoiceResultEntity;
  }

  Map<String, dynamic> toJson() => {
        'refText': refText,
        'pronunciation': pronunciation,
        'start': start,
        'words': words?.map((v) => v.toJson()).toList(),
        'fluency': fluency,
        'speed': speed,
        'integrity': integrity,
        'service': service,
        'overall': overall,
        'end': end,
        'isFinal': isFinal,
        'status': status,
      };

  @override
  String toString() {
    return jsonEncode(this);
  }
}

class ApiEvalStreamResultResultWords {
  num? pronunciation;
  num? start;
  num? index;
  num? end;
  String? word;
  List<ApiEvalResultResultWordsPhonemes>? phonemes;

  ApiEvalStreamResultResultWords();

  factory ApiEvalStreamResultResultWords.fromJson(Map<String, dynamic> json) {
    final ApiEvalStreamResultResultWords apiEvalVoiceResultWords = ApiEvalStreamResultResultWords();
    apiEvalVoiceResultWords.pronunciation = json['pronunciation'];
    apiEvalVoiceResultWords.start = json['start'];
    apiEvalVoiceResultWords.end = json['end'];
    apiEvalVoiceResultWords.word = json['word'];
    apiEvalVoiceResultWords.phonemes = json['phonemes'] == null
        ? null
        : (json['phonemes'] as List<dynamic>).map((e) => ApiEvalResultResultWordsPhonemes.fromJson(e)).toList();
    return apiEvalVoiceResultWords;
  }

  Map<String, dynamic> toJson() => {
        'pronunciation': pronunciation,
        'start': start,
        'end': end,
        'word': word,
        'phonemes': phonemes?.map((v) => v.toJson()).toList()
      };

  @override
  String toString() {
    return jsonEncode(this);
  }
}

class ApiEvalResultResultWordsPhonemes {
  bool? stressDetect;
  num? pronunciation;
  String? phoneme;
  num? start;
  num? end;
  bool? judge;
  String? calibration;
  num? prominence;
  bool? stressRef;

  ApiEvalResultResultWordsPhonemes();

  factory ApiEvalResultResultWordsPhonemes.fromJson(Map<String, dynamic> json) {
    final ApiEvalResultResultWordsPhonemes apiEvalVoiceResultWords = ApiEvalResultResultWordsPhonemes();
    apiEvalVoiceResultWords.stressDetect = json['stressDetect'];
    apiEvalVoiceResultWords.pronunciation = json['pronunciation'];
    apiEvalVoiceResultWords.start = json['start'];
    apiEvalVoiceResultWords.end = json['end'];
    apiEvalVoiceResultWords.judge = json['judge'];
    apiEvalVoiceResultWords.calibration = json['calibration'];
    apiEvalVoiceResultWords.prominence = json['prominence'];
    apiEvalVoiceResultWords.stressRef = json['stressRef'];
    return apiEvalVoiceResultWords;
  }

  Map<String, dynamic> toJson() => {
        'stressDetect': stressDetect,
        'pronunciation': pronunciation,
        'phoneme': phoneme,
        'start': start,
        'end': end,
        'judge': judge,
        'calibration': calibration,
        'prominence': prominence,
        'stressRef': stressRef
      };

  @override
  String toString() {
    return jsonEncode(this);
  }
}
