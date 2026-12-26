# 听音找词题型视频支持优化说明

## 背景

`LISTEN_FIND_WORD`（`lib/vt_select_core_words/vt_select_core_words.dart`）接口已经支持返回 `stemDisplay: VIDEO` 与 `stems[].video` 数据，但页面实际没有展示视频组件。

本次改造目标是：

- 让听音找词题型正确支持 `stemDisplay: VIDEO`
- 保持原有听提示音、播目标词音频、再播放题干媒体的答题流程不变
- 不破坏原有选词判题、错误反馈、字幕高亮、暂停恢复等逻辑
- 复用现有 `TipsVideoWidget`，但针对该题型优化布局与交互时序

## 问题根因

### 1. 视频分支存在，但没有进入页面布局

原实现里，`imageWidget()` 虽然已经写了 `stemIsVideo` 分支，也实例化了 `TipsVideoWidget`，但 `bodyWidget()` 只有在 `isImageText == true` 时才会把顶部媒体区渲染出来。

这导致：

- `stemDisplay: IMAGE_TEXT` 时，顶部图片会显示
- `stemDisplay: VIDEO` 时，页面只显示下方文本区
- 视频组件代码实际没有被放进最终布局

所以用户看到的结果就是：接口有视频，UI 没有视频。

### 2. 视频播放链路偏薄

原实现虽然拿到了：

- `QuizModelStems.video`
- `QuizModelConfig.stemIsVideo`
- `TipsVideoWidgetController`

但缺少这个题型所需的完整链路：

- 页面初始化预加载视频
- 音频与视频互斥停止
- `pauseAll` 时统一停止视频并回到首帧
- 视频模式下的顶部媒体布局与点击播放引导

## 本次改造内容

## 一、修复顶部媒体区域布局

新增 `_showStemMedia` 判断：

- `IMAGE_TEXT` 继续显示顶部媒体区
- `VIDEO` 也显示顶部媒体区

调整后，`bodyWidget()` 在以下两种场景都会渲染顶部媒体：

- `config.stemDisplay == IMAGE_TEXT`
- `config.stemDisplay == VIDEO`

这样 `TipsVideoWidget` 才能真正进入页面。

## 二、补齐听音找词题型的视频媒体控制

新增并统一了以下能力：

### `_preloadStemVideo()`

用途：

- 页面初始化后预加载 stem 视频
- 提前解码首帧，减少点击后黑屏或延迟感

策略：

- 仅在 `stemIsVideo == true` 且存在 `videoUrl` 时触发
- 只预加载一次，避免重复开销

### `_stopStemMedia()`

用途：

- 停止当前题型的题干媒体
- 统一处理音频和视频互斥

行为：

- 停止 `audioPlayerEx`
- 调用 `stemVideoController.stopAndReset()`
- 重置 `stemIsPlaying`

这个方法被用于：

- 开始新一轮题干媒体播放前
- `pauseAll` 时
- 视频播放前的媒体清理

## 三、保留原题型答题流程，但让视频接入其中

听音找词题型原有的媒体流程是：

- 播放题型提示音
- 播放目标词音频
- 再播放题干音频
- 根据题干播放过程进行字幕高亮与找词

这次改造保持这个主流程不变，只把最后一步从“播放题干音频”扩展为“播放题干媒体”：

- 如果是音频题干，继续走原音频逻辑
- 如果是视频题干，改为播放 stem video

即：

- 题型提示音不变
- 目标词音频不变
- 判题逻辑不变
- 视频仅替代题干的展示与回放方式

## 四、优化视频交互方式

### 1. 顶部视频仍然保持外层统一点击语义

为了不破坏该题型已有的“点击题干媒体重新播题”的交互习惯，视频卡片继续由外层 `GestureDetector` 统一接管点击。

因此设置：

- `enableInternalTapToPlay: false`

这样做的好处是：

- 用户点击顶部视频区域，仍然走题型原有的完整播放流程
- 不会因为 `TipsVideoWidget` 内部自己抢点击而绕过“提示音 -> 单词音频 -> 题干媒体”的流程
- 与现有图片点击行为保持一致

### 2. 保留视频组件自身的可视化能力

在不抢主点击语义的前提下，保留：

- 首帧 / 海报展示
- 播放态高亮
- 全屏按钮

这样既兼顾题型一致性，也让视频模式具备清晰的媒体反馈。

## 五、海报图回退策略

针对该题型做了更稳妥的海报回退：

优先级如下：

- `stems.imageUrl`
- `stems.imageFileUrl`
- `video.firstImageUrl`

这样即使后端只给了部分封面字段，也更容易显示出稳定首帧占位。

## 六、生命周期兼容处理

### `pauseAllState`

当外部触发全局暂停时：

- 停止题干音频
- 停止并重置视频到首帧
- 清掉字幕高亮态

避免出现：

- 页面暂停但视频仍在动
- 恢复时媒体状态错乱

### `dispose`

页面销毁时继续释放：

- `stemVideoController`
- `audioPlayerEx`
- 订阅监听

保证该题型不会引入额外媒体泄漏。

## 保持不变的能力

本次改造明确保持以下行为不变：

- 选词判题逻辑不变
- 正误反馈音效不变
- 正确答案统计与完成回调不变
- `ASS` 字幕切词与高亮逻辑不变
- `optionAudio` 点击后播放逻辑不变
- `pauseAll / resumeAll` 的整体时序不变
- 非视频模式下的原图片 / 文字表现不变

## 改造后的题型体验

当接口返回：

- `type = LISTEN_FIND_WORD`
- `config.stemDisplay = VIDEO`
- `stems[0].video.videoUrl` 有值

页面行为变为：

- 顶部显示视频卡片
- 初始化时预加载视频首帧
- 点击顶部媒体区时，仍先播题型提示音与目标词音频
- 随后播放视频片段替代原题干音频
- 视频与音频互斥，不会同时播放
- 暂停时视频会回到首帧

## 为什么没有直接复用“首次学习”的整套视频交互

`first_time_learning` 的视频交互偏向“自由预览 / 悬停 / 拖拽 / 单卡独立播放”，而 `LISTEN_FIND_WORD` 的核心是：

- 听提示
- 听目标词
- 在句子中找词

因此这个题型更适合：

- 维持统一外层点击语义
- 让视频服务于“题干回放”而不是独立自由播放
- 避免视频交互喧宾夺主，影响找词任务主线

所以本次采用的是“保守增强”方案，而不是直接照搬其它题型的自由视频交互。

## 后续可继续优化的方向

### 1. 视频模式下的题干高亮联动

当前字幕高亮主要依赖音频时间轴与 `ASS` 解析。

如果未来希望视频模式下也获得更稳定的逐词高亮，可以考虑：

- 让视频播放时同步读取视频时间轴
- 或统一改成根据 `QuizModelVideo.startSeconds/endSeconds` 与字幕片段映射驱动高亮

### 2. 更轻量的题型专属视频外观

当前依旧复用 `TipsVideoWidget` 的通用样式。

后续如果你希望更贴合听音找词，可以考虑：

- 缩小全屏入口权重
- 增加“题干视频”标签或轻提示
- 在播放完成后增加更明确的“点击重播”视觉态

### 3. 弱网场景兜底

如果线上出现视频慢加载场景，可以进一步补：

- 视频加载失败时自动回退到图片 + 音频模式
- 或显示更明确的加载中状态

## 总结

###
本次改造的核心不是简单“把视频组件塞进来”，而是让 `LISTEN_FIND_WORD` 在不改变原答题主流程的前提下，真正具备稳定的视频题干能力。

最终结果是：

- 修复了 `VIDEO` 数据到了但 UI 不显示的问题
- 保留了原题型的听词找词节奏
- 补齐了视频预加载、互斥、暂停恢复与销毁释放
- 让这个题型可以稳定承接后端返回的视频题干数据






17m
1m

@vt_select_core_words.dart 
现在,听音找词题型，
接口返回的数据为

{
  "uid": 132861,
  "testType": null,
  "type": "LISTEN_FIND_WORD",
  "purpose": "LEARN",
  "reason": null,
  "stems": [
    {
      "text": "Yes, I do.",
      "altText": null,
      "audioUrl": "https://track.timelywise.cn/knowledge/speech/5726EA6A4E4AA06C83AB0EE2AFA530C1.mp3?auth_key=1773501761-rdt58jv80u7z-0-9de11a3229c5389e3a3322c1baa6392b",
      "audioFileUrl": null,
      "textAss": "Dialogue:null,0:00:0.00,0:00:0.74,Default,,0,0,0,,{\\k74}Yes,\nDialogue:null,0:00:0.74,0:00:1.33,Default,,0,0,0,,{\\k37}I {\\k27}do.",
      "imageUrl": "https://img.timelywise.cn/knowledge/semantic/39BD876E96BB1578E2010830D9A1767B.webp?auth_key=1773501761-gjbrml34b4yy-0-0c3a53792d006e5c7032385207ff88d9",
      "imageFileUrl": null,
      "video": {
        "videoUrl": "https://video.timelywise.cn/video/generated/F64AF905008259F9E010673ACAABB981.mp4?auth_key=1773501761-fp2lncj8vtfm-0-667bcc756f6e7aac09d1469df78c520b",
        "videoKey": "video/generated/F64AF905008259F9E010673ACAABB981.mp4",
        "duration": 3.88,
        "startSeconds": 0.0,
        "endSeconds": 3.88,
        "firstImageUrl": null
      },
      "direction": null,
      "category": null,
      "gloss": [
        {
          "text": "Yes, I do.",
          "lang": "en"
        },
        {
          "text": "是的，我做/有/是（根据上下文确定具体含义）。",
          "lang": "zh"
        }
      ],
      "difficulty": null,
      "styleId": null,
      "imageId": null
    }
  ],
  "options": [
    {
      "text": "Yes",
      "altText": null,
      "audioUrl": "https://track.timelywise.cn/knowledge/speech/02216E9D2D84081B68E0F5430088CA85.mp3?auth_key=1773501761-kzm60akty2zw-0-5a29d71f5f2e8af9a1b4c7837724f134",
      "audioFileUrl": null,
      "imageUrl": null,
      "imageFileUrl": null,
      "difficulty": null,
      "isAnswer": false,
      "position": null
    },
    {
      "text": "I",
      "altText": null,
      "audioUrl": "https://track.timelywise.cn/img/KCQn0egr8WjXg3mHrbGObwvwh54CtxRYqRYibjPxQIQk7jHI.mp3?auth_key=1773501761-d8upzxtb5dnt-0-68c6e432140ff438eb31f98aa4d1d2c3",
      "audioFileUrl": null,
      "imageUrl": null,
      "imageFileUrl": null,
      "difficulty": null,
      "isAnswer": false,
      "position": null
    },
    {
      "text": "do",
      "altText": null,
      "audioUrl": "https://track.timelywise.cn/knowledge/speech/A41EA161F025DDA2C98D5DF33298F094.mp3?auth_key=1773501761-1c3wbypwl3ey-0-8b328e64b9e8f5ac27e00e0e40c0857f",
      "audioFileUrl": null,
      "imageUrl": null,
      "imageFileUrl": null,
      "difficulty": null,
      "isAnswer": true,
      "position": null
    }
  ],
  "guide": [
    {
      "text": "Listen to the word, then find and tap the matching word in the sentence.",
      "lang": "en"
    },
    {
      "text": "听单词发音，然后在句子中找到并点击对应的单词。",
      "lang": "zh"
    }
  ],
  "config": {
    "stemDisplay": "VIDEO",
    "optionDisplay": "TEXT",
    "preTeaching": null,
    "stemAudio": true,
    "optionAudio": true,
    "questionAudio": null,
    "followSentence": null,
    "highlight": null,
    "inputMode": null,
    "breakdownLevel": null,
    "optionCount": null,
    "uid": 1225
  },
  "status": null,
  "access": "NORMAL",
  "correct": null,
  "result": null,
  "estimatedTime": null,
  "missionIndex": null,
  "score": null,
  "duration": null,
  "editable": true,
  "regenerable": null
}


但是，展示出来的UI，居然没有视频组件，
也就是说视频组件没有加载出来

你在保证 听音找词题型 其他功能不变的情况下，优化或者改造视频功能，

之前的视频组件，不一定适合，你研究一下如何改造或者优化逻辑或者交互或者ui，
反正要让这个题型支持视频功能，

给我优化好的新版本，并且整理为一个中文文档
###