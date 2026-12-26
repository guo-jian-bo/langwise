# Alphabet Words 视频优化说明

---

description: Alphabet Words 题型视频体验优化说明

---

## 目标

1. 在 `stemDisplay: VIDEO` 的情况下完备自动播放流程，并保持 IMAGE/TEXT 模式的既有行为。
2. 借助 `TipsVideoWidgetController` 实现 stem 视频的预加载、生效时机控制以及手动播放兜底，避免首帧/按钮闪动。
3. 与音频/选项播放保持互斥，进入全局暂停时及时停掉 stem 音视频。

## 核心改动

- 在切换题目或首次渲染完成后，先等待一帧（`WidgetsBinding.instance.endOfFrame`），再调用 `_preloadStemVideo()`，确保 `TipsVideoWidget` 组件已经 attach，避免 controller 没有绑定就触发播放。
- 在 `TipsVideoWidget` 视频区域去掉 `IgnorePointer`、加上稳定 `ValueKey` 并保留默认的 tap-to-play，避免自动播放失败后用户无法手动重播。
- `playStemAudio()` 中优先判断 `quizModelConfig.stemIsVideo`，视频分支不会再被 `stemAudio` 开关拦截；音频播放分支仍走 `stemAudio`、`stemAudioPermitted` 的控制。
- `stateListener()` 中的全局暂停、`dispose()` 中的控制器释放保持不变，视频与音频互斥前提下先停 stem 再播选项。

## 验证

1. `dart analyze`（通过，仅剩 `unnecessary_import` / `sized_box_for_whitespace` 等 info）。
2. `stemDisplay: VIDEO` 下题干自动 preload + 播放：
   - 进入即调用 controller 自动播放一次，播放前不会显示中间播放按钮（`hideCenterPlayButtonUntilFirstPlay: true`），但仍可手动点击播放。
   - 失败或未播放完成时，组件依然可交互、不会被 `IgnorePointer` 锁死。
3. 触发选项/全局暂停时 stem 视频会被 `_stopStemMedia()` 停掉，音频和视频互斥。
