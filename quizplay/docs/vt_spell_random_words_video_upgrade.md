# VT Spell Random Words 视频优化说明

---

description: WORD_SPELLING 题型 stem 视频优化说明

---

## 目标

1. 在 `stemDisplay: VIDEO` 及 `optionDisplay: TEXT` 场景下，确保题干视频先自动播放，再自然进入选项播放，避免直接跳到 option 流程。
2. 使用 `TipsVideoWidgetController` 预加载 stem 视频，去掉对 `isStemAudioPermitted` 的依赖，并保持音频/视频互斥。
3. 保持 IMAGE/TEXT/纯音频模式原有行为不变，仍可以在需要时通过按钮触发音频播放。

## 核心改动

- 初始化后 `stemIsVideo` 时先 `preload` 视频，`_handlePlayAudio()` 不再根据 `isStemAudioPermitted` 判断，只要 `stemIsVideo` 为 true 就会直接进入 `preload + playOnce`。
- `TipsVideoWidget` 上仍设置 `hideCenterPlayButtonUntilFirstPlay: true`，但手动点击仍有效，`_stopStemMedia()` 负责在选项交互/全局暂停时停止音视频。
- 视频和音频在 `_handlePlayAudio()` 中明确互斥：视频走 controller，音频走 `audioPlayerEx`，播放完成会触发 `playStateListener`，与赛题原有的选项/输入逻辑无缝衔接。

## 验证

1. `dart analyze`（通过，仅剩 repo 中惯有的 `info` 提示）。
2. `stemDisplay: VIDEO` + `optionDisplay: TEXT` 场景：
   - 进入题目先自动 `preload`、`playOnce` stem 视频。
   - 即使 `isStemAudioPermitted` 为 false，视频仍会正常播放，中间播放按钮在自动播放前保持隐藏，但可手动点击。
   - 视频结束后选项才开始播放，并且点选时会先停掉 stem 视频。
3. `stemDisplay: IMAGE/TEXT` 场景仍然沿用原有音频播放流程。
