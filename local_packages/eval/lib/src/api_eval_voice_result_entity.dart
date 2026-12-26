import 'dart:convert';

class ApiEvalVoiceResultEntity {
  String? intonation;
  String? refText;
  num? pronunciation;
  num? start;
  List<ApiEvalVoiceResultWords>? words;
  num? fluency;
  String? errorCode;
  String? version;
  num? speed;
  num? integrity;
  num? emotion;
  String? service;
  String? requestId;
  num? overall;
  num? end;

  ApiEvalVoiceResultEntity();

  factory ApiEvalVoiceResultEntity.fromJson(Map<String, dynamic> json) {
    final ApiEvalVoiceResultEntity apiEvalVoiceResultEntity = ApiEvalVoiceResultEntity();
    apiEvalVoiceResultEntity.intonation = json['intonation'];
    apiEvalVoiceResultEntity.refText = json['refText'];
    apiEvalVoiceResultEntity.pronunciation = json['pronunciation'];
    apiEvalVoiceResultEntity.start = json['start'];
    apiEvalVoiceResultEntity.words = json['words'] == null
        ? null
        : (json['words'] as List<dynamic>).map((e) => ApiEvalVoiceResultWords.fromJson(e)).toList();
    apiEvalVoiceResultEntity.fluency = json['fluency'];
    apiEvalVoiceResultEntity.errorCode = json['errorCode'];
    apiEvalVoiceResultEntity.version = json['version'];
    apiEvalVoiceResultEntity.speed = json['speed'];
    apiEvalVoiceResultEntity.integrity = json['integrity'];
    apiEvalVoiceResultEntity.emotion = json['emotion'];
    apiEvalVoiceResultEntity.service = json['service'];
    apiEvalVoiceResultEntity.requestId = json['requestId'];
    apiEvalVoiceResultEntity.overall = json['overall'];
    apiEvalVoiceResultEntity.end = json['end'];
    return apiEvalVoiceResultEntity;
  }

  Map<String, dynamic> toJson() => {
        'intonation': intonation,
        'refText': refText,
        'pronunciation': pronunciation,
        'start': start,
        'words': words?.map((v) => v.toJson()).toList(),
        'fluency': fluency,
        'errorCode': errorCode,
        'version': version,
        'speed': speed,
        'integrity': integrity,
        'emotion': emotion,
        'service': service,
        'requestId': requestId,
        'overall': overall,
        'end': end
      };

  @override
  String toString() {
    return jsonEncode(this);
  }
}

class ApiEvalVoiceResultWords {
  List<dynamic>? phonics;
  num? pronunciation;
  num? start;
  num? end;
  String? iPA;
  String? word;
  List<ApiEvalVoiceResultWords>? phonemes;

  ApiEvalVoiceResultWords();

  factory ApiEvalVoiceResultWords.fromJson(Map<String, dynamic> json) {
    final ApiEvalVoiceResultWords apiEvalVoiceResultWords = ApiEvalVoiceResultWords();
    apiEvalVoiceResultWords.phonics =
        json['phonics'] == null ? null : (json['phonics'] as List<dynamic>).map((e) => (e)).toList();
    apiEvalVoiceResultWords.pronunciation = json['pronunciation'];
    apiEvalVoiceResultWords.start = json['start'];
    apiEvalVoiceResultWords.end = json['end'];
    apiEvalVoiceResultWords.iPA = json['IPA'];
    apiEvalVoiceResultWords.word = json['word'];
    apiEvalVoiceResultWords.phonemes = json['phonemes'] == null
        ? null
        : (json['phonemes'] as List<dynamic>).map((e) => ApiEvalVoiceResultWords.fromJson(e)).toList();
    return apiEvalVoiceResultWords;
  }

  Map<String, dynamic> toJson() => {
        'phonics': phonics,
        'pronunciation': pronunciation,
        'start': start,
        'end': end,
        'IPA': iPA,
        'word': word,
        'phonemes': phonemes?.map((v) => v.toJson()).toList()
      };

  @override
  String toString() {
    return jsonEncode(this);
  }
}

class ApiEvalVoiceResultWordsPhonemes {
  bool? stressRef;
  num? pronunciation;
  bool? stressDetect;
  String? phoneme;
  num? start;
  num? end;
  bool? judge;
  String? calibration;
  String? calibrationDiphone;
  num? prominence;

  ApiEvalVoiceResultWordsPhonemes();

  factory ApiEvalVoiceResultWordsPhonemes.fromJson(Map<String, dynamic> json) {
    final ApiEvalVoiceResultWordsPhonemes apiEvalVoiceResultWordsPhonemes = ApiEvalVoiceResultWordsPhonemes();
    apiEvalVoiceResultWordsPhonemes.stressRef = json['stress_ref'];
    apiEvalVoiceResultWordsPhonemes.pronunciation = json['pronunciation'];
    apiEvalVoiceResultWordsPhonemes.stressDetect = json['stress_detect'];
    apiEvalVoiceResultWordsPhonemes.phoneme = json['phoneme'];
    apiEvalVoiceResultWordsPhonemes.start = json['start'];
    apiEvalVoiceResultWordsPhonemes.end = json['end'];
    apiEvalVoiceResultWordsPhonemes.judge = json['judge'];
    apiEvalVoiceResultWordsPhonemes.calibration = json['calibration'];
    apiEvalVoiceResultWordsPhonemes.calibrationDiphone = json['calibration-diphone'];
    apiEvalVoiceResultWordsPhonemes.prominence = json['prominence'];
    return apiEvalVoiceResultWordsPhonemes;
  }

  final Map<String, dynamic> data = <String, dynamic>{};

  Map<String, dynamic> toJson() => {
        'stress_ref': stressRef,
        'pronunciation': pronunciation,
        'stress_detect': stressDetect,
        'phoneme': phoneme,
        'start': start,
        'end': end,
        'judge': judge,
        'calibration': calibration,
        'calibration-diphone': calibrationDiphone,
        'prominence': prominence
      };

  @override
  String toString() {
    return jsonEncode(this);
  }
}
