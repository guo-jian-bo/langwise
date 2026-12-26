# Sentence Pair Fork 提示词

## 目标

请维护 `sentence_pair_fork` 题型的展示与交互逻辑，并严格遵守以下规则。除本文明确提到的内容外，不要改动无关 UI。

## 媒资展示规则

1. 媒资区是否展示，必须以 `widget.data?.config?.stemDisplay` 为准。
2. 若 `config.stemDisplay == "TEXT"`，则题干区不展示图片，也不展示视频。
3. `TEXT` 模式下，横屏 `Row` 与竖屏 `Column` 都不能保留媒资区占位或额外间距。
4. 若 `config.stemDisplay == "VIDEO"` 或 `config.stemDisplay == "VIDEO_TEXT"`，则媒资区展示 `TipsVideoWidget`。
5. 其他可视媒资模式沿用当前图片展示逻辑。

## 音视频互斥规则

1. 视频开始播放前，必须先停止题干音频。
2. 题干音频开始播放前，必须先停止视频。
3. `TEXT` 模式下不要为了兜底去额外创建图片/视频容器。

## 实现原则

1. 优先在布局层决定是否插入媒资组件，避免空白占位残留。
2. 所有新增或修改的方法、变量、状态字段都要带明确注释。
