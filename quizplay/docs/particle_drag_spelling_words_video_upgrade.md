# Particle Drag Spelling Words 视频升级说明

---
description: 单词拼装题型视频升级说明
---

## 目标

1. 在保持 `IMAGE_TEXT` 行为的前提下，支持新的 `stemDisplay: VIDEO` 场景。
2. 避免重复加载：每个题干只预加载一次视频，并复用同一个 `TipsVideoWidgetController`。
3. 保持自动播放节奏与旧逻辑一致：等待视频控件挂载完成（即首帧后）再自动播放视频。

## 核心修改点

- `TipsVideoWidgetController` 增加挂载等待机制（`_attachCompleter`），保证 `preload()`/`playOnce()` 可以在 widget 还未 build 完时被调用且会等待绑定成功，避免首轮播放抢了资源却因此无效。
- `particle_drag_spelling_words.dart` 增加专门处理视频的状态：
  - 题干数据现在包含 `QuizModelVideo`，每个题干创建/释放一个新的 `TipsVideoWidgetController`。
  - 通过 `_stemMediaSession` 跟踪当前题干，确保正在执行的异步预加载/播放不会跑到下一题。
  - 视频组件和原有图片卡片共存，先让 widget 挂到树上、再在后续帧预加载并自动播放，保持和音频一样的行为节奏。
  - 所有播放入口都会先暂停/重置正在运行的音频或视频，保证不会有多个媒体同时冲突。
- `IMAGE_TEXT`/`TEXT` 分支保持原有逻辑，只在新分支中增加视频控件，不影响其他模式。

## 验证步骤

1. `dart analyze`（通过，仅剩原有的 info 级 lint）。
2. 手工验证：
   - 加载 `stemDisplay: IMAGE_TEXT`，仍旧自动播放音频、点击喇叭可重复触发。
   - 加载 `stemDisplay: VIDEO`，页面加载完成后视频自动预加载并播放，播放器可回应拖拽或选项触发。
   - 播放过程中拖拽字母/点击选项，确保视频自动停止且不会因为重复调用 `preload()` 而重新加载资源。
