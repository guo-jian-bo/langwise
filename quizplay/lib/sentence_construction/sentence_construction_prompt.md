# `sentence_construction.dart` 实现提示词

本文档用于描述 `lib/sentence_construction/sentence_construction.dart` 当前已经落地的真实实现逻辑，并补充已经确认、但尚未落地的新一轮扩展约束。后续如果继续修改这个题型，必须先对齐本文档，再决定是复用现有状态流，还是在此基础上扩展。

## 一、目标定位

当前题型是一个“句型拨盘”页面，核心能力不是静态渲染句子，而是：

1. 从多条合法 `stems` 归并出一个主骨架
2. 基于 `options.positions` 推导每个视觉空槽的候选项
3. 在用户拨动后判断：
   - 当前是否精确命中某条合法句
   - 当前哪些空槽冲突
   - 当前上方该展示哪条合法句的媒资
4. 收集所有已成功拼出的合法句
5. 驱动底部结果区、播放按钮、ASS 高亮、成功飞入动画、错误抖动反馈

## 二、核心数据来源

只依赖以下真实数据：

1. `widget.data.stems`
2. `widget.data.options`
3. `widget.data.config`

明确约束：

1. 不依赖顶层 `contentList`
2. 不依赖 `stem.content`
3. 合法组合集合直接来自 `stems`
4. 每条合法句的媒资、音频、gloss 直接绑定在对应 `stem`

## 三、当前运行时模型

### 1. `_ContentData`

表示题面骨架中的一个 token。

字段职责：

1. `contentIndex`
   当前 token 在骨架中的视觉顺序下标
2. `ass`
   当前 token 对应的 ASS 解析结果
3. `text`
   当前 token 文本
4. `isBlank`
   是否为空槽
5. `selectedIndex`
   当前拨盘选中的本地下标，`-1` 表示待拨
6. `optionList`
   当前空槽候选项
7. `controller`
   对应的 `FixedExtentScrollController`
8. `dialBodyKey`
   拨盘主体稳定 key，用于错误抖动时保留滚轮子树状态
9. `hasPendingPlaceholder`
   当前拨盘是否仍保留初始“待拨”占位；首次稳定选中后要切到 `false`

计算属性：

1. `selectedOption`
   根据 `selectedIndex` 取当前选中的 `_OptionData`

### 2. `_OptionData`

表示一个候选 option。

字段职责：

1. `text`
   展示文本
2. `index`
   该 option 在原始 `options` 数组中的全局下标

### 3. `_ResultData`

表示一条合法句。

字段职责：

1. `id`
   本地唯一 id，格式为 `stemIndex_text`
2. `stem`
   对应原始 `QuizModelStems`
3. `text`
   占位符替换完成后的完整句子文本
4. `assList`
   该合法句的 ASS token 列表
5. `answerOptionIndexMap`
   `视觉空槽下标 -> option 全局下标`
6. `isMatched`
   是否已被用户成功拼出
7. `isPlaying`
   当前整句媒资是否正在播放
8. `videoController`
   视频场景使用的 `TipsVideoWidgetController`

### 4. `_ResultFlyAnimationData`

表示成功句从题面飞入到底部结果区时的动画状态。

字段职责：

1. `resultId`
2. `result`
3. `startRect`
4. `endRect`
5. `isAnimatingToTarget`
6. `isCurrentDisplay`

## 四、页面级状态变量

以下状态共同构成当前题型的运行时状态：

1. `contentList`
   当前主骨架 token 列表
2. `resultList`
   当前主骨架下的所有合法句
3. `matchedResultIdSet`
   已成功拼出的合法句 id 集合
4. `matchedResultOrderIdList`
   按用户首次答对先后顺序记录的合法句 id 列表
5. `conflictContentIndexSet`
   当前冲突空槽集合
6. `currentMatchedResult`
   当前这一刻是否正好命中的合法句
7. `currentDisplayResult`
   当前上方媒资区展示的合法句
8. `lastChangedContentIndex`
   最近一次被用户主动修改的空槽
9. `isSyncingSelection`
   是否处于程序化联动阶段
10. `successFeedbackVersion`
   成功反馈串行保护版本号
11. `sentenceVideoPlayToken`
    句子视频播放串行保护版本号
12. `_animatingResultIdSet`
    当前正在等待飞入完成的结果 id 集合
13. `_successHighlightResultId`
    当前仅用于题面槽位边框绿色反馈的合法句 id；只在成功反馈动画期间短暂生效
14. `_resultSlotKeyMap`
    底部完成顺序槽位的稳定 key 映射；飞入动画和滚动定位都必须对齐槽位，而不是结果 id
15. `_currentFlyAnimationData`
    当前飞入动画数据
16. `_shakingConflictContentIndexSet`
    当前需要错误抖动的拨盘集合
17. `_isImageScaling`
    当前图片区是否处于轻微放大态
18. `_dialScrollingContentIndexSet`
    当前仍在滚动中的拨盘集合；非空时音频播放按钮必须禁用

## 五、初始化构建流程

入口方法：`initData()`

初始化顺序如下：

1. 重置所有运行时状态
2. 从 `stems` 中找主骨架 `stem`
3. 通过 `_normalizeStemPattern()` 对多条 `stem.text` 归并
4. 仅保留同主骨架的合法 `stems`
5. 通过 `_buildResultData()` 构建 `resultList`
6. 通过 `_buildBlankOptionMap()` 汇总每个视觉空槽的候选项
7. 通过 `_buildStemAssList(stem)` 构建当前主骨架的 token 列表
8. 遍历 token：
   - 固定词直接生成 `_ContentData`
   - 空槽生成 `_ContentData + FixedExtentScrollController`
9. 调用 `_refreshSelectionState()`
10. 首次 `setState`

## 六、骨架与合法句推导逻辑

### 1. `_normalizeStemPattern(String? text)`

规则：

1. 直接在整句字符串上把所有 `{{数字}}` 占位符统一替换成 `{{}}`
2. 必须兼容占位符后面紧跟标点的场景，例如 `{{3}}?`
3. 用于判断多条 `stem` 是否属于同一个视觉骨架

例如：

1. `The {{1}} {{2}} eating.` -> `The {{}} {{}} eating.`
2. `The {{3}} {{4}} eating.` -> `The {{}} {{}} eating.`
3. `{{1}} {{2}} like {{3}}?` -> `{{}} {{}} like {{}}?`

### 2. `_getPrimaryStem(List<QuizModelStems?> stems)`

规则：

1. 统计每个归一化骨架出现次数
2. 取出现次数最多的骨架作为主骨架
3. 若无有效骨架，则退回第一条非空 `stem`

### 3. `_buildStemAssList(QuizModelStems? stemData)`

规则：

1. 使用 `KaraokeSubtitlesUtils.parseKaraokeSubtitles(...)` 解析 `textAss`
2. 使用 `KaraokeSubtitlesUtils.convertAssToModel(...)` 转成 `AssBlankSubtitle`
3. 传入 `_buildTextOptionModels()` 生成的 `TextOptionModel`，确保 blank token 与时间轴正确映射

### 4. `_buildResultData(QuizModelStems stemData, int stemIndex)`

规则：

1. 解析当前合法句的 ASS token 列表
2. 顺序扫描 token
3. 如果 token 是固定词，直接拼接
4. 如果 token 是空槽：
   - 从 token 文本中解析 position
   - 调用 `getOptionList(position)`
   - 取第一个匹配 option 作为该合法句在这个视觉槽上的答案
   - 记录到 `answerOptionIndexMap`
5. 最终生成完整句子文本 `text`
6. 如果配置允许视频，则同步挂 `videoController`

### 5. `_buildBlankOptionMap(...)`

规则：

1. 只统计同主骨架下的合法句
2. 顺序扫描每条合法句的 ASS token
3. 对每个视觉空槽，根据该 token 的 position 找到对应 option
4. 对同一个视觉空槽做去重并集

结果：

1. 第一个视觉空槽有自己所有合法候选项
2. 第二个视觉空槽有自己所有合法候选项
3. 不做笛卡尔积扩展

## 七、当前作答与判定逻辑

### 1. 拨盘选中入口

入口方法：

1. `_handleDialScrollEnd(...)`
2. `wheelControllerOnChanged(...)`
3. `_stepDial(...)`
4. `_handleDialScrollNotification(...)`

规则：

1. 拨盘真正停稳后才提交选中结果
2. `selectedIndex = -1` 表示未选择
3. 用户手动修改时记录 `lastChangedContentIndex`
4. 若 `config.autoAlign == true`，则触发 `_autoAlignSelection(...)`
5. 每次变更后统一调用 `_refreshSelectionState()`
6. 拨盘开始滚动后，必须把对应下标加入 `_dialScrollingContentIndexSet`
7. 拨盘滚动结束前，题面和媒体区的音频播放按钮都必须禁用
8. 拨盘停稳后，先移出 `_dialScrollingContentIndexSet`，再提交最终选中结果

### 2. `_findCurrentMatchedResult()`

规则：

1. 先取全部空槽
2. 任一空槽仍未选择，则返回 `null`
3. 遍历 `resultList`
4. 对每条合法句逐个比较：
   - 当前空槽选中的 option 全局 index
   - 合法句 `answerOptionIndexMap` 里记录的正确 option 全局 index
5. 只有全部完全一致，才算命中该合法句

### 3. `_refreshSelectionState()`

这是整个题型最核心的状态收口方法。

执行顺序：

1. 重新计算 `currentMatchedResult`
2. 如果当前命中合法句：
   - 判断当前是否是一次新的“命中切换”
   - 判断当前展示句是否需要切换
   - 若展示句切换，则先停当前音频
   - 若该合法句此前从未成功拼出：
     - 先把该合法句加入 `matchedResultIdSet`
     - 再把它的 id 追加到 `matchedResultOrderIdList` 末尾
   - 若该合法句此前已成功拼出，则保持它在 `matchedResultOrderIdList` 里的原有顺序不变
   - 同步 `currentDisplayResult`
   - 同步成功槽位临时高亮目标 `_successHighlightResultId`
   - 只要本次是一次新的命中切换，就触发成功反馈链
   - 成功反馈链必须基于“该合法句在 `matchedResultOrderIdList` 中的顺序槽位”执行，不能再直接使用 `resultList` 原始顺序作为落点
3. 如果从“已命中”切回“未命中”，则停止当前句子音频
4. 遍历 `resultList` 同步 `isMatched`
5. 重新计算冲突槽
6. 对新出现的冲突槽触发错误抖动和错误音

### 4. `_buildConflictContentIndexSet()`

规则：

1. 只有 0 或 1 个空槽已选时，不标冲突
2. 如果当前所有已选槽位仍能匹配到某些合法句子集，则无冲突
3. 如果没有任何合法句能同时满足当前多槽组合，则进入冲突态
4. 若存在 `lastChangedContentIndex`：
   - 优先保留最后一次改动的槽
   - 标出其他与它不兼容的已选槽
5. 若没有 `lastChangedContentIndex`，则把当前所有已选槽都视为冲突

### 5. `_triggerConflictShake(...)`

规则：

1. 只对“新出现”的冲突槽触发一次
2. 立即播放 `AssetAudioUtils.playErr(isPlay: !isDemo)`
3. 立即把这些槽加入 `_shakingConflictContentIndexSet`
4. 320ms 后移出抖动集合

## 八、autoAlign 逻辑

### 1. `_autoAlignSelection(_ContentData contentData)`

规则：

1. 找到当前被用户修改的这个槽位所选中的 option 全局 index
2. 先筛出所有“该槽位值匹配”的合法句候选
3. 优先选择与当前其余已选槽位最兼容的候选：
   - 其他已选槽位与候选句答案一致的数量越多，优先级越高
   - 若分数相同，则优先保留当前 `currentDisplayResult`
   - 若仍相同，则保留 `resultList` 内原有顺序
4. 将其他空槽同步拨到目标合法句要求的答案
5. 这样可以避免同一个槽位值对应多条合法句时，autoAlign 总是抢到第一条，导致把用户当前上下文对齐错

### 2. `_beginSelectionSync()`

规则：

1. 在 260ms 的短窗口内把 `isSyncingSelection = true`
2. 避免程序化联动再次触发 autoAlign

### 3. `_setContentSelectionByOptionIndex(...)`

规则：

1. 把目标 option 全局 index 映射到当前空槽的本地下标
2. 再调用 `_animateControllerToLocalIndex(...)`

### 4. `_animateControllerToLocalIndex(...)`

规则：

1. 拨盘真实 item 结构取决于 `hasPendingPlaceholder`
2. 当 `hasPendingPlaceholder == true` 时，整条虚拟长列表里只能保留一个全局唯一的初始化占位项，位于中段；其余位置全部是循环重复的 option，`pickerIndex = 0` 仅表示这一个空态占位，`1/2/...` 才映射到本地下标 `0/1/...`
3. 当 `hasPendingPlaceholder == false` 时，结构直接是 `option 列表`，`pickerIndex` 与本地下标一一对应
4. 因此程序化联动前，必须先把本地下标通过 `_dialLocalIndexToPickerIndex(...)` 转成 picker item 下标
5. 实际调用 `controller.animateToItem(targetPickerIndex, ...)`
6. 这样可以避免 UI 仍停在空白位、但内部已判成选中的错位问题

### 5. `_buildDialWidget(...)`

当前拨盘 UI 约束：

1. 组件必须使用 `CupertinoPicker.builder`
2. 中间选中框继续由自定义 `selectionOverlay` 渲染，但错误态不再把红色打到中间选中框，只保留默认/槽色/成功态
3. 未选中项不能再使用 `wheel_choice` 那套额外形变表现
4. 文字大小必须跟随滚动中的 `controller.offset` 连续插值：
   - 选中态字号为 `48.wMin`
   - 非选中态字号收缩到 `28.wMin`
   - 过渡过程必须随滚动位置平滑变化，而不是只在滚动结束后跳变
5. 当前 SDK 下虽然 `CupertinoPicker.builder` 不支持原生 `looping` 参数，但仍必须通过“虚拟重复 childCount + 中段初始化 + 滚动结束归位”的方式实现循环滚动
6. 拨盘判题必须在 `onSelectedItemChanged` 的值变化回调里做防抖，而不是对按钮滚动动作本身做防抖
7. 上下按钮应保持即时触发真实滚动；防抖只负责合并短时间内的多次“值变化判题”，最终只对最后一次稳定值执行 `wheelControllerOnChanged(...)`
8. 如果用户多次最终停稳在同一组错误结果上，错误音效与抖动反馈仍必须按每次最终提交重复触发，不能因为冲突集合未变化而吞掉后续错误判定
9. 拨盘首次稳定停在真实 option 后，必须移除初始“待拨”占位，但只能在停稳提交后切换，不能打断正在进行的滚动动画
10. 删除初始占位后为了维持循环体系允许执行一次内部 `jumpToItem` 重排，但这次内部重排不能再次触发判题、防抖或错误反馈
11. 任何循环归位到中段的内部 `jumpToItem` 也不能再次触发判题、防抖或错误反馈；只有用户真实拨动停稳后的那次结果才允许提交

## 九、音频与播放高亮逻辑

### 1. 句子播放开关

状态 getter：

1. `canPlayCurrentSentence`

规则：

1. 必须已有 `currentMatchedResult`
2. 必须已有 `currentDisplayResult`
3. 当前展示句必须就是当前命中的成功句
4. `config.isStemAudioPermitted != false`
5. `_dialScrollingContentIndexSet` 必须为空，任何拨盘仍在滚动时都不允许点击播放

### 2. 成功反馈

入口方法：`_playFirstMatchFeedback(_ResultData result)`

规则：

1. 先播放 `AssetAudioUtils.playBingo(isPlay: !isDemo)`
2. 使用 `successFeedbackVersion` 丢弃过期异步链
3. 记录日志 step
4. 若所有合法句均已收集，则补 midway report
5. 仅当 `stemIsVideo == true` 或 `stemIsVideoText == true` 时，才允许预加载并自动播放该合法句视频
6. 若 `config.stemDisplay == "TEXT"`，则此处只保留 bingo 与日志链路，不执行任何视频控制逻辑
7. 成功反馈不只限首次收集；只要用户从“未命中 / 命中别的句子”切回当前合法句，都必须重新执行成功动画与成功音频

### 3. `_playSentenceAudio(...)`

规则：

1. 非强制播放时必须校验 `canPlayCurrentSentence`
2. 音频地址优先取：
   - `stem.audioFileUrl`
   - `stem.audioUrl`
3. 播放前：
   - 清空旧高亮
   - 停止当前视频
   - 停止旧音频
   - 标记 `isPlaying = true`
4. 播放结束后：
   - `isPlaying = false`
   - 清空高亮

### 4. `_playSentenceVideo(...)`

规则：

1. 非强制播放时必须校验 `canPlayCurrentSentence`
2. 必须已有可播放视频源与 `videoController`
3. 仅当 `stemIsVideo == true` 或 `stemIsVideoText == true` 时，才允许进入视频播放链路
4. 使用 `sentenceVideoPlayToken` 丢弃过期异步链
5. 播放前：
   - 停止当前音频
   - 预加载当前视频
   - 停止其他结果句视频
   - 标记 `isPlaying = true`
6. 播放结束后：
   - `isPlaying = false`

### 5. `_updateSentenceHighlight(Duration duration)`

规则：

1. 只跟随 `currentDisplayResult`
2. 遍历其 `assList`
3. 若当前播放毫秒数落在 `startTime ~ endTime` 之间，则该 token 高亮
4. 其余 token 取消高亮

### 6. `_clearSentenceHighlight()`

规则：

1. 清空所有 `resultList[i].isPlaying`
2. 清空所有 `resultList[i].assList[j].isRead`

## 十、媒资展示逻辑

入口方法：`_buildImageWidget()`

规则：

1. 若当前存在 `currentDisplayResult`，则展示其 `stem` 对应媒资
2. 媒资类型判断：
   - 若 `stemIsVideo == true` 或 `stemIsVideoText == true`，优先走 `TipsVideoWidget`
   - 若 `stemIsAudio == true`，展示 `TrumpetWidget`
   - 若 `stemIsImage == true` 或 `isImageText == true`，走 `TipsImageWidget`
   - 若 `config.stemDisplay == "TEXT"`，则不展示图片也不展示视频，直接保留空态容器
   - `stemIsAudio == true` 时点击必须复用 `playCurrentSentenceAudio()`，保证只有成功拨出合法句后才允许播放
3. 视频组件必须带稳定 `key`，保证切换不同结果句时重走生命周期，避免黑屏
4. 若当前没有合法句且也没有冲突，或当前题干不允许展示媒资，则展示空态文案：
   - `待拨出合法句`
5. 若当前没有合法句但有冲突，则展示错误空态：
   - `未形成合法句`
   - 并套 `DottedBorder`

### 图片区成功动画

每次新的成功命中切换时，`_prepareResultFlyAnimation(...)` 都会额外触发 `_triggerImageScaleAnimation()`：

1. `_isImageScaling = true`
2. `AnimatedScale` 从 `1` 放大到 `1.04`
3. 200ms 后恢复到 `1`

## 十一、底部结果区与飞入落位逻辑

### 1. 底部结果区的语义

底部结果区不再表示“每条合法句在 `resultList` 中的固定位置”，而是表示“用户答对的先后顺序槽位”。

规则：

1. 结果区总槽位数量仍等于 `resultList.length`
2. 第 `0` 个槽位表示“第一个被用户拼出的合法句”
3. 第 `1` 个槽位表示“第二个被用户拼出的合法句”
4. 以此类推
5. 某条合法句一旦首次进入某个顺序槽位，后续再次命中时必须复用原槽位，禁止重新排序

### 2. 槽位内容渲染

规则：

1. 若 `matchedResultOrderIdList[index]` 存在，则该槽位渲染对应合法句的已完成卡片
2. 若不存在，则该槽位渲染编号占位卡片
3. 占位卡片的数字继续使用 `index + 1`
4. 已完成卡片的高亮仍由 `currentDisplayResult` 决定，不受首次命中顺序影响

### 3. 成功飞入动画落点

规则：

1. 成功动画的终点必须取“当前合法句在 `matchedResultOrderIdList` 中对应的顺序槽位 key”
2. 首次命中某条合法句时，先确定其顺序槽位，再执行滚动和飞入动画
3. 再次命中已完成合法句时，仍需执行成功动画与音频反馈，但飞入终点必须回到它原先的顺序槽位
4. `Scrollable.ensureVisible(...)` 也必须滚动到顺序槽位，而不是按 `result.id` 找固定结果卡片

### 4. 允许保留不变的部分

以下语义保持不变：

1. 判题仍基于 `resultList + answerOptionIndexMap`
2. 上方媒资区仍展示当前命中的那条合法句
3. `matchedResultIdSet` 仍用于判断某条合法句是否已被成功收集
4. 新增的“完成顺序槽位”只负责底部结果区展示顺序和飞入落点，不参与判题

## 十二、题面骨架样式逻辑

入口方法：`_buildContentWidget()`

规则：

1. 默认状态下，题面骨架背景与边框完全透明
2. 仅在成功句飞入结果区前的过渡阶段，`_isShowingContentSuccessStyle == true`
3. 此时题面骨架显示：
   - 背景：`cSurfaceSuccess.withValues(alpha: 0.12)`
   - 边框：`cSurfaceSuccess`
4. 飞入完成后自动恢复透明

## 十三、拨盘样式与交互逻辑

入口方法：`_buildDialWidget(_ContentData data)`

### 1. 三种视觉状态

1. 默认态
   - 未选中时边框：`cBorderSubtle`
   - 已选中但未冲突、也不在成功反馈时：边框改为当前 `slot.color.withValues(alpha: 0.6)`
   - 若 `slot.color` 为空或解析失败，则回退到 `cBorderSubtle`
   - 中间选中框背景：`cSurfaceLayerElevated.withValues(alpha: 0.04)`
   - 外层壳边框：`cBorderThin`
2. 错误态
   - 只让拨盘外层壳边框变红：`cSurfaceError.withValues(alpha: 0.4)`
   - 中间选中框不进入错误红色态，继续保留原本的非错误态颜色体系
3. 成功态
   - 中间选中框边框：`cSurfaceSuccess.withValues(alpha: 0.4)`
   - 中间选中框背景：`cSurfaceSuccess.withValues(alpha: 0.1)`
4. 状态优先级
   - 错误态只接管拨盘外层壳，不改写中间选中框
   - 成功态只在“当前命中合法句且成功反馈动画仍未结束”期间显示绿色
   - 成功反馈动画结束后，边框必须从绿色恢复到默认态；若当前拨盘已有选中值，则恢复到 `slot.color.withValues(alpha: 0.6)`

### 1.1 题面文字样式

1. 固定词、纯填空、拨盘选中项的主字号统一以 `48.wMin` 为基准
2. 拨盘滚动中的字号插值范围统一为 `48.wMin -> 28.wMin`
3. 文字默认色统一为 `cTextPrimary`
4. 成功绿色文字只在成功反馈动画期间短暂显示
5. 成功动画结束后，文字必须恢复为 `cTextPrimary`

### 2. 错误抖动

规则：

1. 外层包裹 `ErrShakeWidget`
2. `shake` 由 `_shakingConflictContentIndexSet.contains(data.contentIndex)` 控制
3. `shakeOffset = 5`
4. `shakeCount = 3`
5. `shakeDuration = 300ms`
6. 拨盘主体通过 `KeyedSubtree + dialBodyKey` 固定，避免抖动后滚轮被重建回初始位置

### 3. 播放高亮

规则：

1. 固定词高亮由 `_buildFixedContentWidget(...)` 处理
2. 空槽高亮由拨盘中央当前项处理
3. 只有当前展示句播放到该 token 时间段时才高亮

### 4. 槽色来源

规则：

1. `stems.slots[i].color` 为当前槽位的业务色来源
2. 槽色解析必须统一复用 `ColorUtils.parseColor(...)`
3. 当前 token 已挂载 `slot` 时，拨盘与静态填空位都应优先读取 `data.slot?.color`
4. 当前 token 若已挂到 `slot`，固定词也应优先复用 `slot.color.withValues(alpha: 0.6)`
5. 只有在拿不到 `slot.color` 时，固定词默认边框才回退到 `cBorderDefault`
6. 固定词在成功反馈期间也需要短暂变绿；飞入动画结束后再恢复到槽色或 `cBorderDefault`
7. 高亮色为 `cTextBrand.withValues(alpha: 0.6)`

## 十三、成功飞入结果区动画

入口链路：

1. `_refreshSelectionState()`
2. `_prepareResultFlyAnimation(...)`
3. `_startResultFlyAnimation(...)`
4. `_finishResultFlyAnimation(...)`

### 1. `_prepareResultFlyAnimation(...)`

规则：

1. 先结束上一次未完成动画
2. 打开题面成功态外框
3. 把目标结果加入 `_animatingResultIdSet`
4. 触发图片区轻微放大
5. 下一帧启动飞入动画

### 2. `_startResultFlyAnimation(...)`

规则：

1. 通过 `_getRectInPage(...)` 计算：
   - 题面骨架起点 rect
   - 底部结果项终点 rect
2. 构建 `_ResultFlyAnimationData`
3. 下一帧把 `isAnimatingToTarget` 从 `false` 切到 `true`
4. 启动 500ms 动画计时

### 3. `_buildFlyingResultWidget()`

规则：

1. 挂在页面级 `Stack` 上
2. 使用 `AnimatedPositioned.fromRect`
3. 在起点 rect 中居中显示成功卡片
4. 同时做 `AnimatedOpacity 0 -> 1`
5. 结束时落到结果项真实位置

### 4. 底部结果隐藏机制

规则：

1. 飞入期间，目标结果虽然已算 matched，但仍通过 `Visibility(visible: !isAnimating)` 隐藏真实内容
2. 同时保留尺寸占位，避免布局跳动
3. 飞入结束后再显示真实完成卡片

## 十四、底部结果区逻辑

入口方法：

1. `_buildResultWidget()`
2. `_buildResultItemWidget(...)`

规则：

1. 标题实时显示：
   - `已拼出 x / n`
2. 未完成项：
   - 显示序号圆点 + 骨架占位条
3. 已完成项：
   - 显示绿色成功卡片
   - 当前展示中的合法句边框更亮，`borderAlpha = 0.6`
   - 其余已完成句边框较淡，`borderAlpha = 0.2`
4. `matchedResultIdSet.length >= resultList.length` 时，下一题按钮可点击

## 十五、日志逻辑

### 1. 页面初始化

`initData()` 中：

1. `logModel.startTime = DateTime.now()`
2. 立刻触发一次 `listener?.onStep`

### 2. 成功形成新合法句

`_playFirstMatchFeedback(...)` 中：

1. `logStep.trigger = QuizLogTrigger.swipe`
2. `logStep.details.target = result.text`
3. `logStep.details.match = result.text`
4. 写入 `logModel.steps`
5. 重新开启下一次 step 计时

### 3. 全部完成

当 `isAllMatched == true`：

1. 补 `logModel.endTime`
2. 调用 `listener?.onLogMidwayReport`
3. 点击下一题时再调用 `listener?.onFinish`

## 十六、后续修改时必须遵守的约束

1. 不要把合法句判定退化成简单字符串比较
2. 不要依赖 option 文本唯一性，判定必须基于 option 全局 index

## 十六-A、`slots` 槽名展示扩展约束

本节用于约束后续为 `sentence_construction.dart` 追加“在每个空槽上方展示槽名”的实现方式。

### 1. 总体目标

当当前主骨架 `stem` 提供了 `slots` 数据时，需要在题面中的空槽上方展示该空槽对应的槽名。

明确边界：

1. 槽名只服务于空槽，不服务于固定词
2. `slots == null` 时，不展示任何槽名
3. `slots.isEmpty` 时，不展示任何槽名
4. 即使存在 `slots`，若当前视觉空槽未成功匹配到具体 `slot`，也不展示槽名

### 2. 运行时数据承载要求

后续实现时，`_ContentData` 需要补充当前视觉空槽所匹配到的 `QuizModelStemSlot` 引用。

要求：

1. 固定词对应的 `_ContentData.slot` 必须为 `null`
2. 空槽若成功匹配到 `slot`，则稳定挂到对应的 `_ContentData`
3. 槽名渲染阶段不得再临时遍历整份 `stem.slots` 反查，避免 UI 层重复推断业务映射

### 3. 空槽与 `slot` 的匹配原则

`sentence_construction` 的视觉结构与 `sentence_pyramid` 不同，不按多词分组展示，而是按 token 逐个展示。因此这里不直接复用 `sentence_pyramid` 的分组结果，而是复用其“文本匹配口径”。

匹配要求：

1. 只对当前主骨架 `stem` 做匹配
2. 只对视觉空槽 token 做匹配，固定词 token 不参与
3. 空槽先通过 `{{N}}` 解析出 `position`
4. 再基于该 `position` 对应的正确文本，与 `stem.slots` 中的 `slot.text` 做匹配
5. 匹配时必须参考 `sentence_pyramid` 的文本规范化规则：
   - 忽略大小写
   - 去掉词首词尾标点
   - 忽略无意义多空格
6. 匹配目标是“当前视觉空槽对应的完整短语”，不是单个单词碎片
7. 同一个视觉空槽只允许挂一个最终 `slot`

### 4. 槽名文案解析规则

槽名文案解析口径必须参考 `sentence_pyramid.dart`。

规则如下：

1. 若当前空槽仍未选中（包括拨盘初始空态），则标题直接显示 `待拨`
2. 其余情况统一通过 `LanguageTextUtils.getLearningLangText(context, slot.languages)` 获取学习语种文案
3. `controlled == true` 也不能再写死显示 `受控`，必须与普通槽位一样走 `slot.languages`
4. 过滤空字符串
5. 若过滤后有值，则展示这些标题文本
6. 若当前 `slot` 存在，但 `languages` 解析后无任何可展示文本，则回退显示 `固定`

注意：

1. `待拨` 只用于“当前空槽尚未拨出任何值”的空态提示
2. 这里的 `固定` 仅用于“当前空槽已匹配到某个 `slot`，但该 `slot` 没有可展示语言文案”的兜底
3. 不能因为 `slots` 缺失或匹配失败，就把所有空槽标题误显示为 `固定`

### 5. UI 展示范围约束

标题展示范围必须严格受限于空槽。

具体要求：

1. `_buildFixedContentWidget(...)` 保持现状，不追加槽名标题
2. `_buildDialWidget(...)` 与 `_buildAutoFillBlankWidget(...)` 对应的空槽，才允许在上方展示槽名
3. 若当前空槽不满足标题展示条件，则布局上不应额外保留标题占位空白

### 6. 布局方式约束

后续实现时，槽名与空槽主体需要组合为同一个垂直容器，但不能破坏当前题面骨架的整体对齐。

要求：

1. 外层整体高度仍需与当前题面骨架保持统一
2. 槽名位于空槽上方
3. 槽名与空槽主体之间只保留轻量间距
4. 固定词与空槽在同一行时，整体视觉基线要保持稳定，不能因为加了标题导致题面上下跳动
5. 自动补全静态槽与手动拨盘槽在“标题区 + 槽体区”的布局结构上必须一致，只允许槽体内部交互不同

### 7. 与现有自动补全逻辑的协作约束

新增槽名能力不能破坏当前已经落地的“纯填空展示位”逻辑。

要求：

1. `isAutoFillBlank == true` 的纯填空展示位，若已匹配到 `slot`，同样需要显示槽名
2. 纯填空展示位的标题显隐规则，与普通拨盘空槽完全一致
3. 纯填空展示位的正确态、冲突态、音频高亮态与现有实现保持不变；新增标题只负责补充语义提示，不得改写判题或播放逻辑

### 8. 实现顺序要求

后续正式改代码时，必须按以下顺序推进：

1. 先补齐空槽到 `slot` 的运行时映射
2. 再补槽名文案解析方法
3. 再补空槽标题包装层
4. 最后微调布局与样式

禁止直接在 UI 层一边遍历一边临时猜测标题来源，否则容易导致空槽、固定词、自动补全槽三套逻辑再次分叉。
3. 不要把冲突判断散在 build 中，必须统一收口在 `_buildConflictContentIndexSet()`
4. 不要打破 `currentMatchedResult` 和 `currentDisplayResult` 的职责分离
5. 不要在错误抖动里重建拨盘子树，否则滚轮会回到初始化位置
6. 不要在成功飞入期间直接显示底部真实结果，否则会出现“提前露出”
7. 不要在未成功前开放播放按钮
8. 不要让媒资区默认展示第一条合法句，只有命中成功句后才展示真实媒资

## 十七、一句话总结

当前 `sentence_construction.dart` 已经不是半成品，而是一套完整的运行时实现：

它会从多条合法 `stems` 归并出句型骨架，驱动拨盘选择、合法判定、冲突高亮、错误抖动、错误音、成功收集、ASS 播放高亮、图片轻微放大、成功结果飞入动画，以及底部结果区进度展示。

## 十八、本次确认的新扩展约束（当前已落地，后续修改仍必须遵守）

以下内容描述的是纯填空坑位这轮扩展的最终规则。后续若继续修改该能力，必须以本节为准，不能退回到“拨一个就提前补最后填空”那种较松的触发方式。

### 1. 新增能力目标

当前题型原本所有空槽都渲染为拨盘。

本次新增能力后，需要支持一类“纯填空展示位”：

1. 该空槽在题面上仍然占据原本的视觉坑位
2. 但不再渲染上下箭头和 `CupertinoPicker`
3. 用户不能手动拨动它
4. 它的值必须跟随其他可操作拨盘的联动结果自动补全
5. 自动补全后，仍然必须参与整句合法判定、成功态展示、播放高亮和结果收集

### 2. 核心判定口径：按“视觉坑位”判断，不按单个 `position` 判断

必须先明确两个概念：

1. `position`
   指 `stem.text` 里的 `{{n}}` 编号
2. 视觉坑位
   指主骨架解析后 `_ContentData.contentIndex` 对应的位置

同一个视觉坑位，在不同合法 `stem` 中可能对应不同 `position`。

例如：

1. `{{1}} {{2}} eating {{3}}.`
2. `{{4}} {{5}} eating {{6}}.`

这两条句子的第 3 个视觉坑位，分别对应 `position = 3` 和 `position = 6`。

因此本次是否改成“纯填空展示位”，必须基于“这个视觉坑位关联到的全部 position 集合”统一判断，不能只看当前主骨架里某一个 `{{n}}`。

### 3. 纯填空展示位的判定规则

对同主骨架下的每一个视觉坑位，必须执行以下判断：

1. 收集这个视觉坑位在所有合法 `stem` 中对应到的全部 `position`
2. 再去 `widget.data.options` 中查找这些 `position` 对应的全部 option
3. 只要其中任意一个 option 的 `autoAlign == true`
4. 则这个视觉坑位整体改为“纯填空展示位”

这是“只要有一个为 true 就整体命中”的并集规则，不是“全部都为 true 才命中”。

### 4. 示例口径

若数据中：

1. 第一条合法句末尾是 `{{3}}`
2. 第二条合法句末尾是 `{{6}}`
3. `position = 3` 对应的 option 为 `an apple`，且 `autoAlign == true`
4. `position = 6` 对应的 option 为 `oranges`，且 `autoAlign == true`

则这两个 `position` 所在的同一个视觉坑位，整体都不能显示拨盘，只能显示一个自动补全的填空位。

### 5. 自动补全行为约束

纯填空展示位不能手动输入，也不能在条件未满足时提前暴露答案。

它的补全逻辑必须遵守以下规则：

1. 只有当所有“手动拨盘”都已经有选中值，且这些手动拨盘的组合已经精确命中某条合法句时，纯填空展示位才允许自动补全
2. 自动补全来源必须直接复用合法句的 `answerOptionIndexMap`
3. 不允许额外维护第二套“文本答案”或“position -> text”判定体系
4. 自动补全后的值必须同步写回当前视觉坑位的选择状态，保证：
   - `currentMatchedResult` 计算正确
   - `conflictContentIndexSet` 计算正确
   - `currentDisplayResult` 切换正确
   - 首次成功匹配的收集链路不被破坏
5. 若手动拨盘尚未拨完，或当前手动拨盘组合还不能精确命中合法句，则纯填空展示位必须保持空白，并清掉之前已经自动补出的旧答案

### 6. 与全局 `config.autoAlign` 的关系

本次“纯填空展示位”的自动补全规则，不依赖顶层 `config.autoAlign` 是否开启，但它的触发时机仍需满足“所有手动拨盘已精确命中合法句”这个前置条件。

也就是说：

1. `config.autoAlign` 仍然只控制“普通拨盘是否联动其他拨盘”
2. 当 `config.autoAlign == true` 时，普通拨盘之间仍可继续联动，但纯填空位不能在“手动拨盘尚未全部对齐”时提前补答案
3. 当 `config.autoAlign != true` 时，也仍然要在“手动拨盘全部对齐合法句”之后自动补全纯填空位

### 7. 初始化阶段新增要求

在 `initData()` 构建 `contentList` 时，除了现有的：

1. 主骨架归并
2. `resultList` 构建
3. `blankOptionMap` 汇总

还必须额外完成：

1. 统计每个视觉坑位关联到的 `position` 集合
2. 基于这些 `position` 集合计算每个视觉坑位是否属于“纯填空展示位”
3. 将该标记稳定挂到对应的 `_ContentData`

这个标记必须在初始化阶段一次性算清，不能在 `build` 里临时扫描 `options` 做重复推导。

### 8. UI 渲染约束

若某个 `_ContentData` 被判定为“纯填空展示位”，则：

1. `buildContentWidget()` 里仍然按空槽处理
2. 但不能进入 `_buildDialWidget(...)` 的拨盘 UI
3. 需要改为单独的“纯填空展示位”组件
4. 该组件只负责展示当前自动补全出的文本，不提供用户操作入口
5. 当答案出现时，文本需要在填空框内部从上方向下滑入，而不是直接生硬替换
6. 动画不需要透明度渐变，只保留位移动画

### 9. 纯填空展示位的样式要求

纯填空展示位的基础外观，必须直接对齐当前拨盘 `selectionOverlay` 的视觉规则。

要求如下：

1. 默认态：
   - 使用与拨盘中间选中框一致的圆角
   - 使用与拨盘中间选中框一致的边框和背景基色逻辑
2. 错误态：
   - 外层边框按错误态规则走
   - 内层高亮层不进入错误红色态
3. 成功态：
   - 边框色、背景色、文字色按拨盘成功态规则走
4. 播放高亮态：
   - 若当前 token 正处于音频高亮时段，仍需复用拨盘当前项的高亮色规则
5. 默认态：
   - 未自动补全前保持空白态与当前默认边框
   - 自动补全后，若未冲突且不处于成功反馈态，边框改为当前 `slot.color.withValues(alpha: 0.6)`
6. 状态优先级：
   - 冲突红色优先级最高
   - 成功绿色只在成功反馈动画期间短暂显示
   - 成功动画结束后，边框恢复为当前 `slot.color.withValues(alpha: 0.6)`
7. 文字规则：
   - 默认文字色为 `cTextPrimary`
   - 成功绿字只在成功反馈动画期间短暂显示
   - 成功动画结束后必须恢复为 `cTextPrimary`

核心要求只有一个：

补充动画约束：

1. 文本出现动画只在填空框内部发生
2. 外层填空框尺寸、边框和背景不能因为动画产生跳动
3. 正确补出答案时，文本必须“从上往下进入”
4. 清空或判错导致答案消失时，文本必须“向下移走”
5. 整个动画过程中都不需要额外透明度渐变
6. 不能把整个填空框一起带走

### 10. 判题与冲突逻辑约束

新增“纯填空展示位”后，以下逻辑不能被改坏：

1. `_findCurrentMatchedResult()` 仍然必须基于 option 全局 index 判题
2. `_buildConflictContentIndexSet()` 仍然必须基于 option 全局 index 计算兼容性
3. 纯填空展示位一旦自动补全，就等价于“该视觉坑位已有选中项”
4. 不允许为了跳过用户操作，把纯填空位从判题链路中排除

### 11. 状态建模约束

后续实现时，优先复用 `_ContentData.selectedIndex` / `selectedOption` 这套现有状态表达，不要为纯填空展示位重新发明一套平行字段。

允许新增“该坑位是否为纯填空展示位”的布尔标记，必要时也允许补充“该坑位关联的 position 集合”这类初始化产物，但必须遵守：

1. 选择状态仍统一收口在现有选中链路
2. 自动补全本质上仍是“程序化选中一个合法 option”
3. 不能让 UI 展示状态和判题状态分叉

### 12. 修改时的实现优先级

如果开始落地本次需求，优先级必须是：

1. 先补齐“视觉坑位 -> 多个 position -> 是否纯填空”的初始化映射
2. 再补齐自动补全状态写回
3. 最后再接 UI 渲染和样式

禁止先写一层临时 UI 假效果，再回头拼状态，否则非常容易把 `currentMatchedResult`、冲突判定、成功收集和播放高亮链路拆坏。
