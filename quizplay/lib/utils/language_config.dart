class LanguageConfig{
  /// * 显示语言的全局设置  
  /// * "en"=学习语言，"zh=本土语言，""=双语
  /// * 在单词和短语卡片列表 不能选双语  在句子卡片列表不能选本地语言  在句子详情不能选本地语言
  final String learningLangShowSetting;

  /// 学习语言
  final String learningLang;

  /// 本地语言
  final String localLang;

  const LanguageConfig({
    this.learningLangShowSetting = "",
    this.learningLang = "en",
    this.localLang = "zh",
  });

}