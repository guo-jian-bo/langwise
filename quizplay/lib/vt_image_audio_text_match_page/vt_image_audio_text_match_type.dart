
enum VtImageAudioTextMatchType {
  imageToText("IMAGE_TEXT"),
  imageToText1("TEXT_IMAGE"),

  soundToImage("IMAGE_AUDIO"),
  soundToImage1("AUDIO_IMAGE"),

  soundToText("TEXT_AUDIO"),
  soundToText1("AUDIO_TEXT");

  final String title;

  const VtImageAudioTextMatchType(this.title);

  // 工厂方法
  factory VtImageAudioTextMatchType.fromTitle(String title) {
    return VtImageAudioTextMatchType.values.firstWhere(
      (type) => type.title == title,
      // 默认值
      orElse: () => VtImageAudioTextMatchType.imageToText,
    );
  }
}

extension VtImageAudioTextMatchTypeExtension on VtImageAudioTextMatchType {
  bool get isImageToText => this == VtImageAudioTextMatchType.imageToText || this == VtImageAudioTextMatchType.imageToText1;

  bool get isSoundToImage => this == VtImageAudioTextMatchType.soundToImage || this == VtImageAudioTextMatchType.soundToImage1;

  bool get isSoundToText => this == VtImageAudioTextMatchType.soundToText || this == VtImageAudioTextMatchType.soundToText1;
}
