class KnowledgeResponseEntity<T> {
  final List<T>? list;

  KnowledgeResponseEntity({this.list});

  factory KnowledgeResponseEntity.fromJson(Map<String, dynamic> json, {Function? fromJson}) {
    List<T>? list = [];
    if (json['list'] != null && json['list'].isNotEmpty) {
      if (fromJson != null) {
        list = json['list'].map((e) => fromJson(e)).cast<T>().toList();
      } else {
        list = json['list'] as List<T>?;
      }
    }
    return KnowledgeResponseEntity(list: list);
  }

  Map<String, dynamic> toJson() => {"list": list};
}

class ExercisesResponseEntity<T, U, V> {
  final int? uid;
  final String? type;
  final String? subtype;
  final String? purpose;
  final List<T>? stems;
  final List<U>? options;
  final V? config;

  ExercisesResponseEntity({this.uid, this.type, this.subtype, this.purpose, this.stems, this.options, this.config});

  factory ExercisesResponseEntity.fromJson(Map<String, dynamic> json,
      {Function? fromJsonStems, Function? fromJsonOptions, Function? fromJsonConfig}) {
    return ExercisesResponseEntity(
        uid: json["uid"],
        type: json["type"],
        subtype: json["subtype"],
        purpose: json["purpose"],
        stems: json['stems'] == null
            ? null
            : (fromJsonStems == null
                ? json['stems']
                : (json['stems']).map((e) => fromJsonStems(e)).cast<T>().toList()),
        options: json['options'] == null
            ? null
            : (fromJsonOptions == null
                ? json['options']
                : (json['options']).map((e) => fromJsonOptions(e)).cast<U>().toList()),
        config: json['config'] == null
            ? null
            : (fromJsonConfig == null ? json['config'] : fromJsonConfig(json['config'])));
  }

  Map<String, dynamic> toJson() =>
      {"uid": uid, "type": type, "subtype": subtype, "purpose": purpose, 'stems': stems, "options": options};
}

class StemsResponseEntity {
  final String? text;
  final String? audioUrl;
  final String? imageUrl;
  final String? direction;
  final String? category;
  final List? position;

  StemsResponseEntity({this.text, this.audioUrl, this.imageUrl, this.direction, this.category, this.position});

  factory StemsResponseEntity.fromJson(Map<String, dynamic> json, {Function? fromJson}) => StemsResponseEntity(
      text: json["text"],
      audioUrl: json["audioUrl"],
      imageUrl: json["imageUrl"],
      direction: json["direction"],
      category: json["category"],
      position: json["position"]);

  Map<String, dynamic> toJson() => {
        "text": text,
        "audioUrl": audioUrl,
        "imageUrl": imageUrl,
        "direction": direction,
        "category": category,
        "position": position
      };
}

class OptionsResponseEntity {
  final String? text;
  final String? audioUrl;
  final String? imageUrl;
  final bool? isAnswer;
  final List? positions;
  final List? boxs;

  OptionsResponseEntity({this.text, this.audioUrl, this.imageUrl, this.isAnswer, this.positions, this.boxs});

  factory OptionsResponseEntity.fromJson(Map<String, dynamic> json, {Function? fromJson}) => OptionsResponseEntity(
      text: json["text"],
      audioUrl: json["audioUrl"],
      imageUrl: json["imageUrl"],
      isAnswer: json["isAnswer"],
      positions: json["positions"],
      boxs: json["boxs"]);

  Map<String, dynamic> toJson() => {
        "text": text,
        "audioUrl": audioUrl,
        "imageUrl": imageUrl,
        "isAnswer": isAnswer,
        "positions": positions,
        "boxs": boxs
      };
}

class ConfigResponseEntity {
  final String? stemDisplay;
  final String? optionDisplay;
  final bool? preTeaching;
  final bool? stemAudio;
  final bool? optionAudio;

  ConfigResponseEntity({this.stemDisplay, this.optionDisplay, this.preTeaching, this.stemAudio, this.optionAudio});

  factory ConfigResponseEntity.fromJson(Map<String, dynamic> json, {Function? fromJson}) => ConfigResponseEntity(
      stemDisplay: json["stemDisplay"],
      optionDisplay: json["optionDisplay"],
      preTeaching: json["preTeaching"],
      stemAudio: json["stemAudio"],
      optionAudio: json["optionAudio"]);

  Map<String, dynamic> toJson() => {
        "stemDisplay": stemDisplay,
        "optionDisplay": optionDisplay,
        "preTeaching": preTeaching,
        "stemAudio": stemAudio,
        "optionAudio": optionAudio
      };
}
