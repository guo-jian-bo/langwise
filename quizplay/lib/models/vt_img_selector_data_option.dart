class VTImgSelectorDataOption {
  final int? id;
  final String? text;
  final String? img;
  final String? audioLink;
  late bool isSelected;

  VTImgSelectorDataOption(
      {required this.id, required this.text, required this.img, this.audioLink, this.isSelected = false});

  VTImgSelectorDataOption copyWith({
    int? id,
    String? text,
    String? img,
    String? audioLink,
    bool? isSelected,
  }) {
    return VTImgSelectorDataOption(
        id: id ?? this.id,
        text: text ?? this.text,
        img: img ?? this.img,
        audioLink: audioLink ?? this.audioLink,
        isSelected: isSelected ?? this.isSelected);
  }

  @override
  int get hashCode => Object.hash(id, text);

  @override
  bool operator ==(Object other) =>
      other.runtimeType == runtimeType && other is VTImgSelectorDataOption && other.id == id && other.text == text;

  @override
  String toString() {
    return '{id:$id, text;$text, img:$img}';
  }
}
