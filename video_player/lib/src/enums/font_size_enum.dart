

enum FontSizeEnum{
  /// 超小
  extraSmall("超小", "extraSmall"),
  /// 偏小
  small("偏小", "small"),
  /// 标准字号
  standard("标准", "standard"),
  /// 偏大
  large("偏大", "large"),
  /// 很大
  extraLarge("很大", "extraLarge"),
  /// 超大
  extraExtraLarge("超大", "extraExtraLarge");

  final String name;
  final String value;

  const FontSizeEnum(this.name, this.value);

  factory FontSizeEnum.fromRawValue(String rawValue) {
    return FontSizeEnum.values.firstWhere(
      (element) => element.value == rawValue,
      orElse: () => FontSizeEnum.standard,
    );
  }

}