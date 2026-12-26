enum KeyboardLanguage { 

  /// * 请求切换键盘语言为英文（尽力而为）
  /// * 在ios和android上返回false
  /// * ios建议使用：TextInputType.visiblePassword对应ios的UIKeyboardType.asciiCapable
  /// 
  /// * 建议ios和安卓设置如下
  /// * 属性说明
  /// - autocorrect: false
  ///   - 关闭自动纠错与替换，避免键盘把你输入的英文/ASCII改成其他词或符号。
  ///   - iOS/Android 都生效，但第三方键盘可能不完全遵守。
  /// - enableSuggestions: false
  ///   - 关闭联想/预测词提示栏，减少“智能输入”干预。
  ///   - Android 常见键盘会隐藏建议栏；iOS 也会降低建议干预。
  /// - textCapitalization: TextCapitalization.none
  ///   - 不自动把句首或专有名词首字母大写。
  ///   - 保持你输入的字符原样，利于纯 ASCII 场景。
  /// - smartDashesType: SmartDashesType.disabled
  ///   - iOS 专有：禁用“智能破折号”，避免将 -- 自动替换成长破折号（非 ASCII）。
  ///   - Android 上无实际作用（不支持智能破折号）。
  /// - smartQuotesType: SmartQuotesType.disabled
  ///   - iOS 专有：禁用“智能引号”，避免直引号 ' " 自动变成弯引号（非 ASCII）。
  ///   - Android 上无实际作用（不支持智能引号）。
  /// 为什么这样设置
  /// - 这些选项的目标是“减少键盘/系统对输入的自动处理”，确保输入尽可能保持原始的英文/ASCII 字符，不被替换成非 ASCII（如弯引号、破折号）或大小写改变。
  /// - 配合 keyboardType: TextInputType.visiblePassword （在 iOS 映射为 asciiCapable ），可以显著提升英文/ASCII 输入的一致性。
  /// 平台差异
  /// - iOS： smartDashesType / smartQuotesType 有效果，能防止字符被自动替换。
  /// - Android：这两个“smart*”选项无效；主要依赖 visiblePassword 和关闭建议来获得 ASCII 体验。
  english 
}