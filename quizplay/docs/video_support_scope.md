# 题型视频支持范围说明

## 概述

本文档用于说明 `quiz_play` 当前这一轮题型视频支持改造的设计、覆盖范围与特殊处理方式。

这一轮改造的目标是：

- 为已有明确媒体展示位的题型补齐视频支持
- 保持原有答题流程、手势和布局语义不变
- 继续复用独立视频组件 `TipsVideoWidget` 与 `TipsVideoWidgetController`
- 处理音频与视频互斥、`pauseAll`、页面销毁等生命周期问题
- 对特殊题型采用保守接入策略，避免为了支持视频而破坏原有交互

## 模型层改动

### 更新文件

- `lib/models/quiz_model.dart`

### 新增能力

- `QuizModelQuestions.video`
- `QuizModelQuestionsOptions.video`

这意味着基于 `questions` 的题型已经具备视频数据链路，即使某些页面在更早阶段还没有补 UI，也不会再受模型缺失限制。

## 已完成 UI 接入的题型

以下题型在本轮中已经完成视频能力接入。

### 早期已支持的题型

- `lib/pronunciation_breakdown/pronunciation_breakdown.dart`
- `lib/sentence_evaluation/sentence_evaluation.dart`
- `lib/sound_blocks/sound_blocks_self.dart`
- `lib/sound_blocks/sound_blocks_syllable.dart`
- `lib/alphabet_words/alphabet_words.dart`
- `lib/vt_spell_random_words/vt_spell_random_words.dart`
- `lib/vt_select_core_words/vt_select_core_words.dart`
- `lib/image_text_matching/image_text_matching.dart`
- `lib/vt_img_selector_one/vt_img_selector_one.dart`
- `lib/particle_drag_spelling_words/particle_drag_spelling_words.dart`
- `lib/vt_img_drag_one/vt_img_drag_one.dart`
- `lib/sentence_completion/sentence_completion.dart`
- `lib/situational_dialogue/situational_dialogue.dart`

### 本轮新增接入的题型

- `lib/context_choice_a/context_choice_a.dart`
- `lib/context_choice_b/context_choice_b.dart`
- `lib/cloze_test_a/cloze_test_a.dart`
- `lib/cloze_test_b/cloze_test_b.dart`
- `lib/spelling_error_word/spelling_error_word.dart`
- `lib/v_fill_words_one/v_fill_words.dart`
- `lib/handwritten_letters/handwritten_letters.dart`
- `lib/at_group_words_one/at_group_words_one.dart`

## 通用接入模式

本轮所有新增题型都遵循同一套视频接入模式。

### 统一控制器策略

- 当 `quizModelConfig.stemIsVideo` 为 `true` 时才创建 stem 的 `TipsVideoWidgetController`
- 当 `quizModelConfig.optionIsVideo` 为 `true` 时才为 option 创建 `TipsVideoWidgetController`
- 页面销毁时统一 `release()`

### 统一生命周期处理

- `QuizStateType.pauseAllState` 时暂停音频
- `QuizStateType.pauseAllState` 时对当前题型持有的视频执行 `stopAndReset()`
- 进入答案解析、切题、完成页面等会打断当前媒体的场景时，主动停止视频

### 音视频互斥策略

- 播放 stem video 前先停掉当前音频
- 播放 option video 前先停掉 stem audio / stem video / 其它 option video
- 音频回放前，也会先清理当前页面中已播放的视频状态，避免双媒体并发

### UI 组件策略

- 统一使用 `TipsVideoWidget`
- `startSeconds`、`endSeconds`、`lines` 直接透传 `QuizModelVideo`
- 通过 `onWillPlay` 处理媒体互斥准备逻辑
- 通过 `onPlayingChanged` 同步页面上的 `isPlaying` 状态

## 特殊题型说明

### `context_choice_a / context_choice_b`

这两个题型的核心风险点是：

- 选项卡本身承担“点击即作答”职责
- 如果让视频组件内部自己抢占点击手势，容易破坏原有作答行为

因此本轮采用的处理方式是：

- option video 继续放在原有选项卡区域内
- 设置 `enableInternalTapToPlay: false`
- 视频播放由原有选项点击/拖拽逻辑外部触发
- 保证“点击选项即作答”的语义不被打断

### `cloze_test_a / cloze_test_b`

这两个题型的重点不在新增媒体位，而在于：

- stem 区域本身是段落/句子阅读区域
- option 区域同时存在拖拽、点击填空、音频提示等逻辑

因此处理方式为：

- stem video 放在原有题干滚动区顶部
- option video 放在原有选项卡内部
- 视频播放时停止题干音频朗读与其它视频
- stem 为视频模式时，不再触发整段音频播放和句子点读逻辑

### `v_fill_words`

这是一个“当前词条切换频繁”的特殊题型。

处理方式为：

- 不改动原有拼词主交互和输入逻辑
- 每个 stem 词条各自持有视频数据与 controller
- 当前词切换时，播放入口从音频切换为当前 stem video
- 仍保留词条文本显示，不强行改变主布局结构

### `handwritten_letters`

这是一个“书写流程驱动”的特殊题型，题干媒体更多承担“示范/回放”作用。

处理方式为：

- 将 stem video 接入到顶部题干区域
- 初始化进入当前字母时，沿用原有“自动播放题干”的时机
- 全部字母完成后的总回放，也复用同一套 stem 媒体播放入口
- 不改动书写引导、笔画判定、引导动画等核心逻辑

### `at_group_words_one`

这是一个词条列表 + 找词网格联动的题型。

处理方式为：

- 每个左侧词条项持有自己的视频数据与 controller
- 词条播放入口统一走 `playItemText`
- 在视频模式下，词条卡片中的原音频波形区域切换为视频卡
- 仍保持点击词条切换题目、网格找词、结果反馈等逻辑不变

## 当前边界与保守策略

### 不强行新增媒体位

如果某个题型原本没有稳定、独立的媒体展示位，而页面又高度依赖文本布局或点击/拖拽手势，本轮不会为了视频支持而强行插入一个新的大媒体区域。

### option video 只在安全位置接入

option video 的接入必须满足至少一个条件：

- 选项本身就有明确媒体卡片区域
- 可以通过外部逻辑触发播放，而不抢占作答手势

否则优先保持题型稳定，不强上视频。

## 验证结果

本轮对关键改动文件执行了定点 `flutter analyze`。

当前结果：

- 新增改动未引入新的 analyzer error
- 仍存在少量历史 `lint/info`
- 这些提示主要是已有 `print`、样式或异步上下文类提示，不影响本轮视频功能落地

## 后续建议

### 如果继续扩展 option video

建议优先继续处理这些特征明显的页面：

- 选项卡存在独立媒体展示块
- 播放行为与作答行为可以分离
- 不会因内部点击手势导致误答

### 如果继续补充中文设计文档

建议下一步再单独增加一份更偏实现细节的说明，重点写清：

- 各题型对应的 stem / option controller 持有方式
- 音频与视频互斥的统一调用约定
- `pauseAll`、`dispose`、答案解析、切题等场景下的停止规则
