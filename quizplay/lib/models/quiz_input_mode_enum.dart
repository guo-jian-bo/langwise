
enum QuizInputModeEnum {
  /// 手动输入
  TYPING("TYPING", "输入"),
  /// 选择输入
  CHOICE("CHOICE", "选择"),
  /// 单选
  SINGLE("SINGLE", "单选"),
  /// 多选
  MULTI("MULTI", "多选");

  final String value;
  final String label;

  const QuizInputModeEnum(this.value, this.label);


  factory QuizInputModeEnum.fromValue(String? value) {
    return QuizInputModeEnum.values.firstWhere((element) => element.value == value, orElse: () => CHOICE);
  }

}