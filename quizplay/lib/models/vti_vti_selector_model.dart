class VtiVtiSelectorOneData{
  String? stemText;
  String? stemTextAudio;
  String? stemAudio;
  String? stemImage;
  int? answerNumber;
  VtiVtiSelectorOneData({
    this.stemText,
    this.stemTextAudio,
    this.stemAudio,
    this.stemImage,
    this.answerNumber,
  });
}

class VtiVtiSelectorOneOptionData{
  String? optionText;
  String? optionAudio;
  String? optionImage;
  int number;
  VtiVtiSelectorOneOptionData({
    required this.optionText,
    required this.optionAudio,
    required this.optionImage,
    required this.number,
  });
}