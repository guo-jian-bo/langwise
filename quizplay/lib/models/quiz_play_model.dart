
class QuizPlayModel {
/*
{
  "uid": 1001,
  "type": "LOOK_IMAGE_SPEAKING",
  "subtype": "IMAGE_DESCRIPTION_BASIC",
  "purpose": "LEARN",
  "stems": [
    {
      "stemIndex": 0,
      "example": false,
      "content": "apple",
      "contentMediaType": "image",
      "contentMediaUrl": "http://img.timelywise.cn/knowledge/en/definition/Whvs5VU7SmAd8fX4rKVwye45OtCo0EnDpYNEYAkMQ6KwbSlp.jpg?auth_key=1736137365-kxr1nlxqfgyv-0-6d4efaad6e9b70e812fb5e6b240f5530",
      "contentAudioUrl": "http://track.timelywise.cn/knowledge/en/pron/1CQ64hvvUSLFgORJUCcUjrY5d7L5jM6Ryxt2HEFFVAkYLkyc.mp3?auth_key=1736137365-b7f7bpka4v4x-0-5c2de7e991287422874e427e21283b79",
      "auxiliaryText": "Sam felt his cheeks get hot when his brother took his snack without asking. It was like a balloon was inflating in his tummy, ready to burst. Sam crossed his arms ",
      "auxiliaryAudioUrl": ""
    }
  ],
  "options": [
    {
      "imageUrl": "http://img.timelywise.cn/knowledge/en/definition/eAuqBb9DuF24GsxI2FfGdD0NB5zUvwIDAFLwBDvQqV0l9wCd.jpg?auth_key=1736139760-lwnqn2w2mbrn-0-8725dcfecc47d47171ab618799b2fd24",
      "audioUrl": "",
      "text": "apple",
      "isCorrect": true,
      "steamIndex": 0,
      "answerIndex": 0
    }
  ]
} 
*/

  /// 题目id
  int? uid;
  ///题目类型
  String? type;
  ///子类型
  String? subtype;
  ///目的
  String? purpose;
  ///题干
  List<QuizPlayModelStems?>? stems;
  List<QuizPlayModelOptions?>? options;

  QuizPlayModel({
    this.uid,
    this.type,
    this.subtype,
    this.purpose,
    this.stems,
    this.options,
  });
  QuizPlayModel.fromJson(Map<String, dynamic> json) {
    uid = int.tryParse(json['uid']?.toString() ?? '');
    type = json['type']?.toString();
    subtype = json['subtype']?.toString();
    purpose = json['purpose']?.toString();
  if (json['stems'] != null && (json['stems'] is List)) {
  final v = json['stems'];
  final arr0 = <QuizPlayModelStems>[];
  v.forEach((v) {
  arr0.add(QuizPlayModelStems.fromJson(v));
  });
    stems = arr0;
    }
  if (json['options'] != null && (json['options'] is List)) {
  final v = json['options'];
  final arr0 = <QuizPlayModelOptions>[];
  v.forEach((v) {
  arr0.add(QuizPlayModelOptions.fromJson(v));
  });
    options = arr0;
    }
  }
  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['uid'] = uid;
    data['type'] = type;
    data['subtype'] = subtype;
    data['purpose'] = purpose;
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
    return data;
  }
}

class QuizPlayModelOptions {
/*
{
  "imageUrl": "http://img.timelywise.cn/knowledge/en/definition/eAuqBb9DuF24GsxI2FfGdD0NB5zUvwIDAFLwBDvQqV0l9wCd.jpg?auth_key=1736139760-lwnqn2w2mbrn-0-8725dcfecc47d47171ab618799b2fd24",
  "audioUrl": "",
  "text": "apple",
  "isCorrect": true,
  "steamIndex": 0,
  "answerIndex": 0
} 
*/

  String? imageUrl;
  String? imageFileUrl;
  String? audioUrl;
  String? audioFileUrl;
  String? text;
  ///是否是正确答案
  bool? isCorrect;
  ///题目序号
  int? steamIndex;
  int? answerIndex;

  QuizPlayModelOptions({
    this.imageUrl,
    this.imageFileUrl,
    this.audioUrl,
    this.audioFileUrl,
    this.text,
    this.isCorrect,
    this.steamIndex,
    this.answerIndex,
  });
  QuizPlayModelOptions.fromJson(Map<String, dynamic> json) {
    imageUrl = json['imageUrl']?.toString();
    imageFileUrl = json['imageFileUrl']?.toString();
    audioUrl = json['audioUrl']?.toString();
    audioFileUrl = json['audioFileUrl']?.toString();
    text = json['text']?.toString();
    isCorrect = json['isCorrect'];
    steamIndex = int.tryParse(json['steamIndex']?.toString() ?? '');
    answerIndex = int.tryParse(json['answerIndex']?.toString() ?? '');
  }
  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['imageUrl'] = imageUrl;
    data['imageFileUrl'] = imageFileUrl;
    data['audioUrl'] = audioUrl;
    data['audioFileUrl'] = audioFileUrl;
    data['text'] = text;
    data['isCorrect'] = isCorrect;
    data['steamIndex'] = steamIndex;
    data['answerIndex'] = answerIndex;
    return data;
  }
}

class QuizPlayModelStems {
/*
{
  "stemIndex": 0,
  "example": false,
  "content": "apple",
  "contentMediaType": "image",
  "contentMediaUrl": "http://img.timelywise.cn/knowledge/en/definition/Whvs5VU7SmAd8fX4rKVwye45OtCo0EnDpYNEYAkMQ6KwbSlp.jpg?auth_key=1736137365-kxr1nlxqfgyv-0-6d4efaad6e9b70e812fb5e6b240f5530",
  "contentAudioUrl": "http://track.timelywise.cn/knowledge/en/pron/1CQ64hvvUSLFgORJUCcUjrY5d7L5jM6Ryxt2HEFFVAkYLkyc.mp3?auth_key=1736137365-b7f7bpka4v4x-0-5c2de7e991287422874e427e21283b79",
  "auxiliaryText": "Sam felt his cheeks get hot when his brother took his snack without asking. It was like a balloon was inflating in his tummy, ready to burst. Sam crossed his arms ",
  "auxiliaryAudioUrl": ""
} 
*/

  ///题干序号
  int? stemIndex;
  bool? example;
  ///题干内容
  String? content;
  String? contentMediaType;
  ///图片路径
  String? contentMediaUrl;
  String? contentMediaFileUrl;
  String? contentAudioUrl;
  String? contentAudioFileUrl;
  String? auxiliaryText;
  String? auxiliaryAudioUrl;
  String? auxiliaryAudioFileUrl;

  QuizPlayModelStems({
    this.stemIndex,
    this.example,
    this.content,
    this.contentMediaType,
    this.contentMediaUrl,
    this.contentMediaFileUrl,
    this.contentAudioUrl,
    this.contentAudioFileUrl,
    this.auxiliaryText,
    this.auxiliaryAudioUrl,
    this.auxiliaryAudioFileUrl,
  });
  QuizPlayModelStems.fromJson(Map<String, dynamic> json) {
    stemIndex = int.tryParse(json['stemIndex']?.toString() ?? '');
    example = json['example'];
    content = json['content']?.toString();
    contentMediaType = json['contentMediaType']?.toString();
    contentMediaFileUrl = json['contentMediaFileUrl']?.toString();
    contentMediaUrl = json['contentMediaUrl']?.toString();
    contentAudioUrl = json['contentAudioUrl']?.toString();
    contentAudioFileUrl = json['contentAudioFileUrl']?.toString();
    auxiliaryText = json['auxiliaryText']?.toString();
    auxiliaryAudioUrl = json['auxiliaryAudioUrl']?.toString();
    auxiliaryAudioFileUrl = json['auxiliaryAudioFileUrl']?.toString();
  }
  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['stemIndex'] = stemIndex;
    data['example'] = example;
    data['content'] = content;
    data['contentMediaType'] = contentMediaType;
    data['contentMediaUrl'] = contentMediaUrl;
    data['contentMediaFileUrl'] = contentMediaFileUrl;
    data['contentAudioUrl'] = contentAudioUrl;
    data['contentAudioFileUrl'] = contentAudioFileUrl;
    data['auxiliaryText'] = auxiliaryText;
    data['auxiliaryAudioUrl'] = auxiliaryAudioUrl;
    data['auxiliaryAudioFileUrl'] = auxiliaryAudioFileUrl;
    return data;
  }
}


