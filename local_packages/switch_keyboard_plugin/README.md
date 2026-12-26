# switch_keyboard_plugin

一个“尽力而为”的跨平台键盘/输入法切换插件，用于在适配平台上尽量切换到英文/ASCII 输入体验，降低智能替换/自动纠错对输入的干扰。

- 提供的 API：
  - `SwitchKeyboardPlugin.switchKeyboard(KeyboardLanguage.english)`

当前仅支持切到英文（`KeyboardLanguage.english`），各平台行为有差异（见下文）。

---

## 功能与行为

- 核心能力：尝试切换键盘/输入法为英文（ASCII）。
- 平台差异：
  - iOS 12+：为当前“第一响应者”（`UITextField`/`UITextView`）设置 `UIKeyboardType.asciiCapable`，返回是否成功。需要控件处于可编辑且为第一响应者。
  - macOS 10.11+：选择系统中“ASCII Capable”的输入源，优先 US 布局（`com.apple.keylayout.US`），返回是否成功。
  - Windows 10/11：调用 `LoadKeyboardLayout` 激活 `00000409`（English US 布局），返回是否成功。
  - Android：已实现。对当前获得焦点的原生 `TextView` 应用：
    - `EditorInfo.IME_FLAG_FORCE_ASCII`
    - `InputType.TYPE_TEXT_VARIATION_VISIBLE_PASSWORD`
    - `InputType.TYPE_TEXT_FLAG_NO_SUGGESTIONS`
    - 然后唤起软键盘；若当前焦点为 `TextView` 返回 `true`，否则返回 `false`。
    - 局限：依赖焦点和 OEM/第三方键盘支持，有些键盘可能不完全遵守上述标志。
- 重要说明：
  - 本插件是“尽力而为”，不能阻止用户后续手动切换输入法。
  - 第三方键盘、系统策略、焦点状态等可能影响结果。
  - 仅支持 `english`；其他语言暂不支持。

---

## 环境与版本要求

- Flutter：`>= 3.3.0`
- Dart SDK：`^3.6.1`
- iOS：`>= 12.0`
- macOS：`>= 10.11`
- Windows：建议 Windows 10/11

来源：`pubspec.yaml` 与各平台 `podspec`/CMake 配置。

---

## 安装

发布后建议在你的应用 `pubspec.yaml` 中添加依赖并锁版本号：

```yaml
dependencies:
  switch_keyboard_plugin: ^0.0.1
```

本地开发（使用本仓库）可用 path 依赖（示例工程已采用）：

```yaml
dependencies:
  switch_keyboard_plugin:
    path: ../
```

安装依赖：

```bash
flutter pub get
```

---

## 快速上手

导入并调用：

```dart
import 'package:switch_keyboard_plugin/switch_keyboard_plugin.dart';
import 'package:switch_keyboard_plugin/keyboard_language.dart';

Future<void> forceAsciiIfPossible() async {
  final ok = await SwitchKeyboardPlugin.switchKeyboard(KeyboardLanguage.english);
  // ok 表示是否“尽力”切换成功（平台相关）
}
```

建议调用时机：
- macOS/Windows：在输入框聚焦前（例如 `onTap` 前）或组件初始化阶段调用。不能阻止用户后续切换。
- iOS：需要有有效的第一响应者（文本输入控件处于可编辑并已成为第一响应者），否则可能返回失败。
- Android：确保当前页面有获得焦点的输入控件（映射到原生 `TextView`），这样返回 `true` 的概率更高；否则可能返回 `false`。

---

## 移动端推荐配置（iOS/Android）

即便不调用插件，也建议在文本输入框上关闭“智能替换/联想”等行为，结合 `visiblePassword` 获得更稳定的英文/ASCII 输入体验。

```dart
TextField(
  keyboardType: TextInputType.visiblePassword, // iOS 映射为 asciiCapable
  autocorrect: false,
  enableSuggestions: false,
  textCapitalization: TextCapitalization.none,
  smartDashesType: SmartDashesType.disabled,  // iOS：禁用智能破折号
  smartQuotesType: SmartQuotesType.disabled,  // iOS：禁用智能引号
)
```

- 说明与平台差异：
  - `autocorrect: false`：关闭自动纠错与替换（iOS/Android 都生效，但第三方键盘可能不完全遵守）。
  - `enableSuggestions: false`：关闭联想/预测词提示栏，减少“智能输入”干预（Android 常见键盘会隐藏建议栏；iOS 也会降低建议干预）。
  - `textCapitalization: TextCapitalization.none`：不自动大写首字母，保持原始字符。
  - `smartDashesType` / `smartQuotesType`：
    - iOS：有效，避免将 `--` 或 `' "` 替换为非 ASCII 字符。
    - Android：无实际作用；主要依赖 `visiblePassword + 关闭建议` 获得 ASCII 体验。
- 提示：Android 调用本插件时会对当前焦点 `TextView` 应用 `FORCE_ASCII/NO_SUGGESTIONS` 等标志，但为保证所有输入场景的一致性，仍建议配置上述 `TextField` 参数。

---

## 示例

按钮触发切换（macOS/Windows 效果明显；iOS 需有第一响应者；Android 未实现）：

```dart
ElevatedButton(
  onPressed: () async {
    try {
      final ok = await SwitchKeyboardPlugin.switchKeyboard(KeyboardLanguage.english);
      debugPrint('switchKeyboard english: $ok');
    } catch (e) {
      debugPrint('switchKeyboard failed: $e'); // Android 未实现可能报错
    }
  },
  child: const Text('Switch to English'),
)
```

---

## 支持平台与注册信息

来源：`pubspec.yaml -> flutter.plugin.platforms`
- Android：`package com.timelywise.switch_keyboard_plugin`；`pluginClass: SwitchKeyboardPlugin`（Kotlin 实现）
- iOS：`SwitchKeyboardPlugin`（Swift）
- macOS：`SwitchKeyboardPlugin`（Swift）
- Windows：`SwitchKeyboardPluginCApi`（C++）

---

## 常见问题

- 是否为“强制切换”？
  - 不是。系统限制以及用户行为会影响输入法，插件只能尽力切换。
- iOS 为什么有时返回 `false`？
  - 需要当前存在可编辑的 `UITextField`/`UITextView` 且成为第一响应者；否则不可应用。
- Android 是否支持、为什么可能返回 `false`？
  - 已支持；需要当前焦点为原生 `TextView` 才能应用标志。一些 OEM/第三方键盘可能不完全遵守 `FORCE_ASCII` 等标志。
- 能否支持更多语言？
  - 目前仅支持 `english`，后续版本可考虑扩展。

---

## 许可

请参阅仓库内的 `LICENSE` 文件。



