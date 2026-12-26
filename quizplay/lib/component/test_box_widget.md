# TestBoxWidget 接入提示词

## 目标

后续在 `/Users/langwise/Desktop/ns/project/quiz_play/lib` 内补 `TestBoxWidget` 时，统一按当前组件实现接入：

- `TestBoxWidget` 使用 `Semantics(identifier: id, label: label, child: ...)`
- 不再使用 `Testable`
- 不再使用 `TestKey`
- 不再使用 `TestBoxIdUtils`

本文件是后续批量改造时的唯一规则源，先定义 `id` 与 `label`，暂不在这里修改业务代码。

## 强制规则

1. `id` 必须由调用方直接传入可读的固定字面量前缀，禁止再把业务文本、答案文本、题干文本拼进 `id`。
2. `id` 统一格式：`$type_{semantic}`。
3. 同一页面、同一语义、同屏出现多个相同节点时，才在末尾补位置下标：
   - 一维列表：`$type_{semantic}_{index}`
   - 二维结构：`$type_{semantic}_{rowIndex}_{colIndex}`
4. `label` 必须传当前节点所在位置的业务值，不能留空字符串占位。
5. 填空位 / 输入框：
   - 优先 `correctAnswer`
   - 次选当前 blank 对应的标准答案文本
   - 再次选当前占位词文本
6. 选项类节点：
   - 优先 `option.text`
   - 如果该题型字段不是 `text`，则取当前选项的实际展示文案字段，例如 `option.optionText`、`option.displayText`、`option.originTxt`
7. 播放按钮：
   - `label` 取该按钮对应的播放内容文本
   - 如果没有明确文本，再退化为固定文案：`播放音频`
8. 关闭、下一题、遮罩、录音、提示灯泡等静态按钮必须使用固定 `id`，`label` 用固定中文语义即可。
9. 通用组件不能内置默认 `id` / `label`，必须由业务调用方显式传入。

## 前缀规则

- 页面组件前缀统一使用当前题目的 `QuizModel.type`，也就是 `$type`。
- 这里的 `$type` 指运行时题型值，不是文件名，不是页面名，也不是组件名。
- 同一个页面里即使存在多个布局分支，只要属于同一道题，也统一使用同一个 `$type` 前缀。
- 通用组件不单独发明前缀，只负责透传调用方传入的最终 `id` 与 `label`。

## 统一语义名

- `next_button`
- `close_button`
- `overlay_mask`
- `record_button`
- `play_audio_button`
- `play_video_button`
- `play_icon_button`
- `play_image_button`
- `play_text_button`
- `light_bulb_button`
- `common_action_button`
- `page_type_button`
- `like_button`
- `option`
- `option_drag_item`
- `blank_slot`
- `blank_input`
- `answer_pinput`
- `word_chip`
- `sentence_card`
- `sentence_card_drag`
- `sound_block`
- `sound_block_blank`
- `sound_block_drag`
- `image_item`
- `image_item_drag`
- `match_item`
- `match_option`
- `match_option_drag`
- `chain_item`
- `chain_item_drag`
- `pair_item`
- `pair_target`
- `word_option`
- `word_morph_drag`
- `contrast_item_drag`
- `learning_card`
- `swipe_area`
- `draw_canvas`
- `handwriting_action_button`
- `dial_up_button`
- `dial_down_button`
- `gloss_button`
- `dialog_action_button`

## label 取值优先级

### 静态控件

- `next_button` -> `下一题`
- `close_button` -> `关闭`
- `overlay_mask` -> `遮罩`
- `record_button` -> `录音` / `重录`
- `light_bulb_button` -> `提示`
- `swipe_area` -> `滑动区域`
- `draw_canvas` -> `书写区域`
- `handwriting_action_button` -> 当前按钮文案
- `dialog_action_button` -> 当前按钮文案

### 业务值控件

- `option` -> 当前选项展示文本
- `option_drag_item` -> 当前拖拽选项展示文本
- `blank_slot` -> 当前空位正确答案，拿不到再用当前空位文本
- `blank_input` -> 当前输入框正确答案，拿不到再用当前空位文本
- `answer_pinput` -> 当前题正确答案
- `word_chip` -> 当前单词文本
- `sentence_card` -> 当前句子文本
- `sentence_card_drag` -> 当前被拖拽句子文本
- `sound_block` -> 当前音块文本
- `sound_block_blank` -> 当前空位正确答案，拿不到再用音块文本
- `sound_block_drag` -> 当前被拖拽音块文本
- `image_item` -> 当前图片对应文本
- `image_item_drag` -> 当前被拖拽图片对应文本
- `match_item` -> 当前配对项文本
- `match_option` -> 当前配对选项文本
- `match_option_drag` -> 当前被拖拽配对选项文本
- `chain_item` -> 当前链式卡片文本
- `chain_item_drag` -> 当前被拖拽链式卡片文本
- `pair_item` -> 当前配对项文本
- `pair_target` -> 当前配对目标文本
- `word_option` -> 当前词语选项文本
- `word_morph_drag` -> 当前拖拽词块文本
- `contrast_item_drag` -> 当前对比拖拽项文本
- `learning_card` -> 当前学习卡片文本
- `dial_up_button` -> 当前档位所在文本
- `dial_down_button` -> 当前档位所在文本
- `gloss_button` -> 当前释义对应文本
- `play_audio_button` -> 当前播放内容文本
- `play_video_button` -> 当前视频标题，拿不到再用 `播放视频`
- `play_icon_button` / `play_image_button` / `play_text_button` -> 当前播放内容文本

## 通用组件规则

以下组件只负责透传，不在组件内部生成默认 `id` / `label`：

- `component/light_bulb_widget.dart`
- `component/play_icon_widget.dart`
- `component/play_image_widget.dart`
- `component/play_listen_image_widget.dart`
- `component/play_text_widget.dart`
- `component/ripple_wave_widget.dart`
- `component/tap_scale_widget.dart`
- `component/vti_vti_selector_widget.dart`
- `component/button_widgets.dart`

如果是公共组件调用 `TestBoxWidget`，调用方必须在业务页面把最终 `id` 和 `label` 算好后传入。

## 各页面固定 id / label 定义

### 完形填空

- `cloze_test_a/cloze_test_a.dart`
  - `$type_next_button` -> `下一题`
  - `$type_overlay_mask` -> `遮罩`
  - `$type_close_button` -> `关闭`
  - `$type_option_{index}` -> `option.text`
  - `$type_option_drag_item_{index}` -> `data.option`
  - `$type_blank_slot_{index}` -> `word.correctAnswer ?? word.word.text`
  - `$type_blank_input_{paragraphIndex}_{sentenceIndex}` -> `word.correctAnswer ?? word.word.text`
  - `$type_play_audio_button_{index}` -> 当前按钮关联文本

- `cloze_test_b/cloze_test_b.dart`
  - `$type_next_button` -> `下一题`
  - `$type_overlay_mask` -> `遮罩`
  - `$type_close_button` -> `关闭`
  - `$type_option_{index}` -> `option.text`
  - `$type_option_drag_item_{index}` -> `data.option`
  - `$type_blank_slot_{index}` -> `word.correctAnswer ?? word.word.text`
  - `$type_blank_input_{paragraphIndex}_{sentenceIndex}` -> `word.correctAnswer ?? word.word.text`
  - `$type_play_audio_button_{index}` -> 当前按钮关联文本

### 句子补全 / 情景对话

- `sentence_completion/sentence_completion.dart`
  - `$type_option_{index}` -> `option.text`
  - `$type_option_drag_item_{index}` -> `data.text`
  - `$type_blank_slot_{index}` -> 当前空位正确答案，拿不到再用 `data.text`
  - `$type_blank_input_{index}_{ri}` -> 当前空位正确答案，拿不到再用 `data.text`
  - `$type_play_audio_button_{index}` -> 当前按钮关联文本

- `situational_dialogue/situational_dialogue.dart`
  - `$type_option_{index}` -> `option.text`
  - `$type_option_drag_item_{index}` -> `data.text`
  - `$type_blank_slot_{index}` -> 当前空位正确答案，拿不到再用 `data.text`
  - `$type_blank_input_{index}_{ri}` -> 当前空位正确答案，拿不到再用 `data.text`
  - `$type_play_audio_button_{index}` -> 当前按钮关联文本

### 拼写 / 填词

- `spelling_error_word/spelling_error_word.dart`
  - `$type_answer_pinput` -> 当前题正确答案
  - `$type_blank_slot_{index}` -> 当前空位正确答案，拿不到再用 `subjectDataList[index].text`
  - `$type_letter_item_drag_{index}` -> 当前字母文本
  - `$type_play_audio_button` / `$type_play_audio_button_{index}` -> 当前按钮关联文本
  - `$type_image_item` -> 当前图片对应文本

- `v_fill_words_one/v_fill_words.dart`
  - `$type_word_chip_{index}` -> 当前字母 / 词块文本
  - `$type_option_drag_item_{index}` -> 当前拖拽选项文本
  - `$type_blank_input_{index}` -> 当前空位正确答案，拿不到再用当前空位文本
  - `$type_play_audio_button` -> 当前播放内容文本
  - `$type_light_bulb_button` -> `提示`

- `vt_spell_random_words/vt_spell_random_words.dart`
  - `$type_answer_pinput` -> 当前题正确答案
  - `$type_option_{index}` -> 当前选项文本
  - `$type_play_audio_button_{index}` -> 当前播放内容文本

- `particle_drag_spelling_words/particle_drag_spelling_words.dart`
  - `$type_letter_item_drag_{index}` -> 当前字母文本
  - `$type_play_audio_button_{index}` -> 当前播放内容文本

- `t_spell_ball_drag/t_spell_ball_drag.dart`
  - `$type_letter_item_drag_{index}` -> 当前字母文本
  - `$type_image_item` -> 当前图片对应文本
  - `$type_play_audio_button` -> 当前播放内容文本

- `spelling_speak/spelling_speak.dart`
  - `$type_record_button` -> `录音` / `重录`
  - `$type_play_audio_button` -> 当前播放内容文本

### 句卡 / 词块 / 音块

- `sentence_pyramid/sentence_pyramid.dart`
  - `$type_next_button` -> `下一题`
  - `$type_sentence_card_{index}` -> 当前句子文本
  - `$type_sentence_card_drag_{index}` -> 当前被拖拽句子文本
  - `$type_blank_slot_{index}` -> 当前空位正确答案，拿不到再用空位文本
  - `$type_play_audio_button_{index}` -> 当前播放内容文本

- `word_morph_assemble/word_morph_assemble.dart`
  - `$type_next_button` -> `下一题`
  - `$type_sentence_card_{index}` -> 当前句子文本
  - `$type_word_morph_drag_{index}` -> 当前拖拽词块文本
  - `$type_blank_slot_{index}` -> 当前空位正确答案，拿不到再用 `word.text`
  - `$type_play_audio_button_{index}` -> 当前播放内容文本

- `sound_blocks/sound_blocks_self.dart`
  - `$type_sound_block_{index}` -> 当前音块文本
  - `$type_sound_block_drag_{index}` -> 当前被拖拽音块文本
  - `$type_sound_block_blank_{index}` -> 当前空位正确答案，拿不到再用音块文本
  - `$type_play_audio_button_{index}` -> 当前播放内容文本

- `sound_blocks/sound_blocks_syllable.dart`
  - `$type_sound_block_{index}` -> 当前音块文本
  - `$type_sound_block_drag_{index}` -> 当前被拖拽音块文本
  - `$type_sound_block_blank_{index}` -> 当前空位正确答案，拿不到再用音块文本
  - `$type_play_audio_button_{index}` -> 当前播放内容文本

### 对比 / 构句 / 配对

- `sentence_contrast/sentence_contrast_gradual.dart`
  - `$type_blank_slot_{index}` -> 当前空位正确答案，拿不到再用空位文本
  - `$type_contrast_item_drag_{index}` -> 当前对比项文本
  - `$type_play_audio_button_{index}` -> 当前播放内容文本

- `sentence_contrast/sentence_contrast_oppose.dart`
  - `$type_blank_slot_{index}` -> 当前空位正确答案，拿不到再用空位文本
  - `$type_contrast_item_drag_{index}` -> 当前对比项文本
  - `$type_play_audio_button_{index}` -> 当前播放内容文本

- `sentence_contrast/sentence_contrast_synonym.dart`
  - `$type_next_button` -> `下一题`
  - `$type_blank_slot_{index}` -> 当前空位正确答案，拿不到再用空位文本
  - `$type_contrast_item_drag_{index}` -> 当前对比项文本
  - `$type_play_audio_button_{index}` -> 当前播放内容文本

- `sentence_construction/sentence_construction.dart`
  - `$type_next_button` -> `下一题`
  - `$type_play_audio_button` / `$type_play_audio_button_{index}` -> 当前播放内容文本
  - `$type_gloss_button` / `$type_gloss_button_{index}` -> 当前释义对应文本
  - `$type_close_button` / `$type_close_button_{index}` -> `关闭`
  - `$type_dial_up_button_{index}` -> 当前档位所在文本
  - `$type_dial_down_button_{index}` -> 当前档位所在文本

- `sentence_pair/sentence_pair.dart`
  - `$type_pair_item_{index}` -> 当前配对文本
  - `$type_play_audio_button_{index}` -> 当前播放内容文本

- `sentence_pair_fork/sentence_pair_fork.dart`
  - `$type_next_button` -> `下一题`
  - `$type_sentence_card_{index}` -> 当前句子文本
  - `$type_option_{index}` -> 当前选项文本
  - `$type_play_audio_button_{index}` -> 当前播放内容文本

- `t_v_mutual_drag/t_v_mutual_drag.dart`
  - `$type_pair_target_{index}` -> 当前配对目标文本
  - `$type_pair_item_{index}` -> 当前配对项文本
  - `$type_play_audio_button_{index}` -> 当前播放内容文本

### 图片 / 配图 / 首次学习

- `image_classification/image_classification.dart`
  - `$type_image_item_{index}` -> 当前图片对应文本
  - `$type_image_item_drag_{index}` -> 当前被拖拽图片对应文本

- `image_text_matching/image_text_matching.dart`
  - `$type_match_item_{index}` -> 当前配对项文本
  - `$type_play_audio_button_{index}` -> 当前播放内容文本
  - `$type_swipe_area` -> `滑动区域`

- `vt_image_audio_text_match_page/vt_image_audio_text_match_page.dart`
  - `$type_match_option_drag_{index}` -> 当前被拖拽配对项文本

- `vt_image_audio_text_match_page/vt_image_audio_text_match_widget.dart`
  - `$type_match_option_{index}` -> 当前配对选项文本

- `vt_img_drag_one/vt_img_drag_one.dart`
  - `$type_image_item_drag_{index}` -> 当前被拖拽图片对应文本

- `vt_img_selector_one/vt_img_selector_one.dart`
  - `$type_option_{index}` -> 当前选项文本
  - `$type_image_item_{index}` -> 当前图片对应文本
  - `$type_play_audio_button_{index}` -> 当前播放内容文本

- `vt_select_core_words/vt_select_core_words.dart`
  - `$type_word_chip_{index}` -> 当前单词文本
  - `$type_image_item_{index}` -> 当前图片对应文本
  - `$type_play_audio_button_{index}` -> 当前播放内容文本

- `first_time_learning/first_time_learning.dart`
  - `$type_learning_card_{index}` -> 当前学习卡片文本
  - `$type_swipe_area` -> `滑动区域`

### 字母 / 手写 / 链式题

- `alphabet_words/alphabet_words.dart`
  - `$type_draw_canvas` -> `书写区域`
  - `$type_play_audio_button_{index}` -> 当前播放内容文本

- `handwritten_letters/handwritten_letters.dart`
  - `$type_draw_canvas_0`
  - `$type_draw_canvas_1`
  - 以上两个 `label` 都为 `书写区域`
  - `$type_handwriting_action_button_{index}` -> 当前按钮文案

- `immersive_chain/immersive_chain.dart`
  - `$type_chain_item_{index}` -> 当前链式卡片文本
  - `$type_chain_item_drag_{index}` -> 当前被拖拽链式卡片文本

### 选项选择题

- `context_choice_a/context_choice_a.dart`
  - `$type_option_{index}` -> 当前选项文本
  - `$type_play_audio_button_{index}` -> 当前播放内容文本
  - `$type_overlay_mask` -> `遮罩`
  - `$type_close_button` -> `关闭`

- `context_choice_b/context_choice_b.dart`
  - `$type_option_{index}` -> 当前选项文本
  - `$type_play_audio_button_{index}` -> 当前播放内容文本
  - `$type_overlay_mask` -> `遮罩`
  - `$type_close_button` -> `关闭`

- `component/vti_vti_selector_widget.dart`
  - 调用方统一传入 `$type_option_{index}`
  - `label` 统一传 `data.optionText`

- `at_group_words_one/at_group_words_one.dart`
  - `$type_word_option_{index}` -> `data.originTxt` / `curAnswer.originTxt`
  - `$type_play_audio_button_{index}` -> 当前播放内容文本
  - `$type_light_bulb_button_{index}` -> `提示`

### 发音评测

- `pronunciation_assessment/pronunciation_assessment.dart`
  - `$type_record_button_{index}` -> `录音` / `重录`

- `sentence_evaluation/sentence_evaluation.dart`
  - `$type_next_button` -> `下一题`
  - `$type_record_button` / `$type_record_button_1` -> `录音` / `重录`
  - `$type_word_chip_{index}` -> 当前单词文本
  - `$type_play_audio_button` -> 当前播放内容文本

- `sentence_evaluation/sentence_evaluation_result_widget.dart`
  - `$type_word_chip_{index}` -> 当前单词文本
  - `$type_play_audio_button` -> 当前播放内容文本

- `pronunciation_breakdown/pronunciation_breakdown.dart`
  - `$type_next_button` -> `下一题`
  - `$type_record_button` / `$type_record_button_1` -> `录音` / `重录`
  - `$type_word_chip_{index}` -> 当前单词文本
  - `$type_play_audio_button` / `$type_play_audio_button_{index}` -> 当前播放内容文本

- `pronunciation_breakdown/pronunciation_breakdown_result_widget.dart`
  - `$type_word_chip_{index}` -> 当前单词文本
  - `$type_play_audio_button` -> 当前播放内容文本

### 通用组件落地约束

- `component/answer_analysis_widget.dart`
  - 如果跟题型强相关，统一传 `$type_overlay_mask` -> `遮罩`
  - 如果是纯通用弹层且不从属于具体题型，允许业务侧传固定语义 id，但仍禁止组件内部写死

- `component/microphone_widget.dart`
  - 调用方统一传入 `$type_record_button` 或 `$type_record_button_{index}`
  - `label` 统一传 `录音` / `重录`

- `component/play_icon_button.dart`
  - 调用方统一传入 `$type_play_icon_button` 或带索引版本
  - `label` 传当前播放内容文本

- `component/play_icon_widget.dart`
  - 调用方统一传入 `$type_play_icon_button` 或带索引版本
  - `label` 传当前播放内容文本

- `component/play_image_widget.dart`
  - 调用方统一传入 `$type_play_image_button` 或带索引版本
  - `label` 传当前播放内容文本

- `component/play_listen_image_widget.dart`
  - 调用方统一传入 `$type_play_audio_button` 或带索引版本
  - `label` 传当前播放内容文本

- `component/play_text_widget.dart`
  - 如果点击行为是播放音频：`$type_play_audio_button` 或带索引版本
  - 如果点击行为是普通文案按钮：`$type_play_text_button` 或带索引版本
  - `label` 传当前播放内容文本或当前文案文本

- `component/light_bulb_widget.dart`
  - 调用方统一传入 `$type_light_bulb_button` 或带索引版本
  - `label` 统一传 `提示`

- `component/quiz_next_button_widget.dart`
  - 调用方统一传入 `$type_next_button`
  - `label` 统一传 `下一题`

- `component/player_page_type_button.dart`
  - 调用方统一传入 `$type_page_type_button_{index}`
  - `label` 传当前 page type 文案

- `component/ripple_wave_widget.dart`
  - 调用方统一传入 `$type_like_button`
  - `label` 传 `点赞` / `取消点赞`

- `component/tap_scale_widget.dart`
  - 调用方统一传入 `$type_common_action_button` 或带索引版本
  - `label` 传当前按钮文案

- `component/button_widgets.dart`
  - 调用方统一传入 `$type_common_action_button` 或带索引版本
  - `label` 传当前按钮文案

- `component/tips_image_widget.dart`
  - 调用方统一传入 `$type_tips_image_button` / `$type_tips_image_play_button`
  - `label` 传当前图片标题或播放内容文本

- `component/tips_video_widget.dart`
  - 调用方统一传入 `$type_play_video_button`
  - `label` 传当前视频标题，拿不到再用 `播放视频`

### 暂不纳入本轮

- `component/audio_control_widget.dart` 的 `Slider`
- `component/tips_video_widget.dart` 的 `Slider`

`Slider` 先不包 `TestBoxWidget`，仅保留定位信息，不作为本轮接入目标。

## 落地时的最终判断

1. 优先包最外层真实交互节点，不重复包内部 `GestureDetector` / `Listener` / `Draggable`。
2. 对同屏唯一节点不加下标。
3. 对列表节点直接使用现成 `index`。
4. 对二维结构直接拼两级下标，不拼文本。
5. `label` 一定要可读、可定位、和当前 UI 位置一一对应。
