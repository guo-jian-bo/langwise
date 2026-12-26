# Spelling Error Word 视频优化说明

---
description: 拼写纠错题型视频升级说明
---

## 目标

1. 按照 Particle Drag Spelling Words 的视频方案，恢复 `stemDisplay: VIDEO` 的自动播放，保持 IMAGE_TEXT/TEXT 原有行为。
2. Stem/Option 视频统一支持基于 `TipsVideoWidgetController` 的预加载/播放控制，避免进出题时重复加载。
3. 保持音频与视频互斥，进入题目时优先自动播放 stem，如果出现选项交互再切换到选项视频。

## 核心改动

- 与其它题型对齐，每个 stem/option 视频都拥有 `QuizModelVideo` 与独立 `TipsVideoWidgetController`，生命周期由题型自己管理，`dispose()` 时统一释放。
- `playStemAudio()` 中增加判断：当 stem 是视频时，先停止所有 option 视频和 stem 音频，再依赖 controller 的 `preload()` + `playOnce()` 完成自动播放。
- Options 数据结构扩展 `image`/`video`/`videoController` 字段，并在拖拽/点击流程调用统一方法 `_playOptionVideo`，调用前先停掉其它 option/stem 播放，防止媒体叠加。
- 题干和选项视频共享新的 `TipsVideoWidget` 参数 `hideCenterPlayButtonUntilFirstPlay`（对自动播放的题型使用），让进入页面时先只渲染 poster，再等自动播放真正开始后才显示中心播放按钮。
- `stateListener()` 统一响应 `QuizStateType.pauseAllState`，停止 stem/option 所有媒体，避免自动播放/拖拽与全局暂停冲突。

## 验证点

1. `dart analyze`（通过，仅剩 repo 中惯有的 info 级 lint）。
2. 通过 Particle Drag Spelling Words/Spelling Error Word/sound_blocks/alphabet_words 等题型验证自动播放：
   - `stemDisplay: VIDEO` 进入时能自动 preload 并播放 stem，进入前不会闪出中心播放按钮。
   - 拖拽或点击选项时 stem 视频会立即停止，并切换到对应 option 视频。
   - 所有 pause/全局暂停事件均能停止 stem/option/video 音频。
   - IMAGE_TEXT/TEXT 模式保持原先行为，只有音频播放逻辑。
