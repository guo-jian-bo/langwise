# Quizplay Quiz Type Optimization Notes

## 1. VtImageAudioTextMatchPage (Match-Match)
- 在视频模式下，当一对卡片匹配成功后，新增逻辑会再次在剩余可见的视频选项中随机选中一个，并立即自动播放，保持视频播放节奏。
- 通过 `_selectRandomRemainingVideo` 保护逻辑避免在所有卡片都已经匹配完成的情况下再次触发随机选择。

## 2. ImageClassification (Classification Challenge)
- 移除拖拽落位时无条件播放 `playTap()` 的逻辑，确保失败结果只播放一次 `playErr()`，成功结果只播放一次 `playBingo()`。
- 仅在确认匹配成功、分类资源播放完成之后再播放成功音效，避免因音效重复而干扰体验。

## 3. SituationalDialogue (Situational Dialogue)
- 引入 `_areAllFillInsFinished()` + `_finishCurrentQuiz()`，统一完成之后的收尾流程（线程等待、成功动画、调用 `onFinish`）。
- 将等待题干播放完成的逻辑调整为仅等待当前仍在播放的语音结束，防止答题交互中止播放导致永远等待下去。
- 所有完成分支均复用统一结束流程，使视频模式在做完最后一个填空后立即结束题目。
