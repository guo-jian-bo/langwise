class QuizLettersModel{

  String? letter;
  String? imageUrl;
  String? audioUrl;
  String? audioFileUrl;

  QuizLettersModel({
    this.letter,
    this.imageUrl,
    this.audioUrl,
    this.audioFileUrl,
  });

  QuizLettersModel.fromJson(Map<String, dynamic> json) {
    letter = json['letter']?.toString();
    imageUrl = json['imageUrl']?.toString();
    audioUrl = json['audioUrl']?.toString();
    audioFileUrl = json['audioFileUrl']?.toString();
  }
  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['letter'] = letter;
    data['imageUrl'] = imageUrl;
    data['audioUrl'] = audioUrl;
    data['audioFileUrl'] = audioFileUrl;
    return data;
  }
}