class QuizPlayShowConfig {
  /// 是否显示gloss
  final bool showGloss;

  /// 题干音频控制栏是否使用 PlayerControllerWidget（否则使用 AudioControlWidget）
  final bool usePlayerControllerForStemAudioControls;

  const QuizPlayShowConfig({
    this.showGloss = false,
    this.usePlayerControllerForStemAudioControls = false,
  });
}
