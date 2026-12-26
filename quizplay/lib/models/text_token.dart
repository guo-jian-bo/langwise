class TextToken {
  final String content; // 单词内容
  final bool isPlaceholder; // 是否是替换占位符的结果
  final bool isCorrect; // 是否✅
  TextToken({required this.content, this.isPlaceholder = false, this.isCorrect = false});

  @override
  int get hashCode => content.hashCode;

  @override
  bool operator ==(Object other) => other is TextToken && content == other.content;
}
