# `matchAssBlankSubtitle` 提示词

请完成 `lib/sentence_pyramid/sentence_pyramid_utils.dart` 中的方法与配套返回模型：

```dart
static List<SentencePyramidMatchedGroup> matchAssBlankSubtitle(List<AssBlankSubtitle> allBlanks, List<QuizModelStemSlot?> slots)
```

## 目标

把 `allBlanks` 中已经由 ASS 解析好的分段数据，按照 `slots` 的顺序进行文本匹配，并返回 `List<SentencePyramidMatchedGroup>`。

返回值中的每一个 `SentencePyramidMatchedGroup` 都表示一个“需要展示的分组”：

- `words`：当前分组对应的 ASS 片段列表
- `slot`：当前分组对应的 slot
- 大部分分组都应该带上对应的 `slot`
- 句末未被 slot 覆盖的纯标点，作为独立分组单独返回，且 `slot == null`

例如：

- `allBlanks` 可能按顺序是：`I`、`spent`、`nineteen`、`yuan`、`on`、`it`、`.`  
- `slots` 可能按顺序是：`I`、`spent`、`nineteen yuan`、`it`
- 期望返回：
  - 第 1 个 slot -> `SentencePyramidMatchedGroup(words: [I], slot: subject)`
  - 第 2 个 slot -> `SentencePyramidMatchedGroup(words: [spent], slot: spend_verb)`
  - 第 3 个 slot -> `SentencePyramidMatchedGroup(words: [nineteen, yuan], slot: price_or_quantity)`
  - 第 4 个 slot -> `SentencePyramidMatchedGroup(words: [it], slot: object)`
  - 句末标点 -> `SentencePyramidMatchedGroup(words: [.], slot: null)`

## 输入说明

### `allBlanks`

它来自：

```dart
KaraokeSubtitlesUtils.convertAssToModel(cententText, assSubtitles, options: optionTexts)
```

其中每个 `AssBlankSubtitle` 已经带有：

- `text`
- `startTime`
- `endTime`
- `isCloze`
- `leftSpace`
- `rightSpace`

注意：`allBlanks` 里的粒度可能是单词级，也可能包含标点项，例如 `.`。

### `slots`

它来自题目 JSON 的 `stems[i].slots`。

重点是 `slot.text`，例如：

- `I`
- `spent`
- `nineteen yuan`
- `for the class project`

也就是说，**一个 slot 可能对应多个连续单词**，不能假设永远只匹配一个 `AssBlankSubtitle`。

## 匹配原则

### 1. 按顺序匹配，但不要求 slots 覆盖整句

必须按 `slots` 顺序，从 `allBlanks` 头到尾顺序查找，不能回头匹配，不能跨序重排。

这意味着：

- 当前 slot 只能从“上一个 slot 匹配结束后的下一个位置”开始继续找
- 整体匹配过程类似双指针/游标推进
- `slots` 不是对整句的完整切分，允许存在未被任何 slot 覆盖的普通词，例如 `on`
- 这类普通词如果没有对应 slot，**不能跳过丢失**，必须原样作为一个 `slot == null` 的分组返回

### 2. 以文本内容匹配

匹配依据是：

- slot 的 `text`
- `allBlanks` 中每个 `AssBlankSubtitle.text`

建议只做轻量标准化，例如：

- 转小写
- `trim`
- 用空格拆词后再重新 `join(' ')`

不要在这个工具类里额外定义复杂正则做通用清洗。

但**返回结果必须保留原始 `AssBlankSubtitle` 对象内容**，不要修改原对象里的文本、时间、空格信息。

### 3. 支持多词 slot

如果 slot.text 是多个单词，例如：

- `nineteen yuan`
- `for the class project`

则需要把 `allBlanks` 中连续多个文本片段拼起来匹配。

要求：

- 只允许匹配连续片段
- 不能跳词
- 不能把不相邻的 `AssBlankSubtitle` 拼进同一个 slot

补充说明：

- 如果正文里是直接词面，例如 `nineteen yuan`，就按连续词面直接匹配
- 如果正文位置已经被题面替换成 `{{1}}` 这类单个填空占位符，而 slot.text 仍是完整短语，例如 `for the class project`
  - 由于 `allBlanks` 里拿到的是占位符，不是原短语
  - 这时不要再尝试靠额外正则去推导真实答案文本
  - 直接把**当前游标之后遇到的第一个 cloze 占位符**作为当前 slot 的展示分组
  - 也就是返回类似 `[{{1}}]`
  - 后续这个分组对应的真实答案，由页面层通过 `getCorrectAnswer({{1}})` 去拿

### 4. 标点不作为 slot 主文本的一部分，句末标点需要单独返回

`allBlanks` 中可能存在标点项，例如 `.`、`,` 等。

建议规则：

- 匹配 slot 主文本时，优先只使用“有效词项”参与文本比对
- 纯标点项不要拿来和 slot.text 直接比成单词
- 但如果标点夹在 slot 匹配区间内部或边界附近，不要错误吞进别的 slot

本方法的目标返回是“slot 对应的文字片段 + 特殊标点片段”，所以通常：

- `slot.text = nineteen yuan` -> 返回 `[nineteen, yuan]`
- 结尾的 `.` 不应并入 `it` 或 `yuan` 对应的 slot
- 如果最后剩余的是纯标点，例如 `.`
  - 需要单独作为一个分组追加到结果末尾
  - 例如返回最后一个子项 `[.]`

这里的“特殊标点”先按**句尾连续纯标点**理解，例如：

- `.`
- `!`
- `?`
- `...`
- `.”` 或 `!"` 这类连续尾部符号片段

### 5. 跳过无效 slot

如果 `slot == null`，或者 `slot.text` 为空，直接跳过，不放入结果。

### 6. slot 未命中时要继续尝试后面的正文

因为 `slots` 不是完整覆盖整句，所以不能把“当前游标位置不匹配”直接判定为 slot 失败。

正确策略是：

- 当前 slot 应该从当前游标开始，继续向后扫描，直到找到第一个可命中的连续正文区间
- 扫描过程中遇到与任何 slot 无关的普通正文，例如 `on`，允许跳过
- 但一旦已经命中某个 slot，slot 内部仍然必须是连续片段，不能跳词

如果某个 slot 在剩余正文里完全找不到：

- 不要做猜测性乱配
- 不要跨越过多无关词强行命中

建议采用保守策略：

- 如果当前光标位置无法命中当前 slot，不要向后跨越扫描
- 应该先把当前 `allBlanks[cursor]` 作为一个 `slot == null` 的普通分组输出
- 然后光标继续向后推进一位，再继续尝试匹配当前 slot
- 不因为单个 slot 缺失就整体返回空
- 但已经匹配成功的结果顺序必须保持稳定
- 如果所有 slot 都没有命中，而 `allBlanks` 本身非空，则方法内部必须兜底返回默认分组，不能返回空列表

也就是说，本方法对“slot 缺失”采用宽松策略，对“slot 命中后内部不连续”采用严格策略。

## 返回结构要求

返回值类型是：

```dart
List<SentencePyramidMatchedGroup>
```

结构含义：

- 外层列表：按“命中的 slot 顺序 + 末尾特殊标点顺序”
- 外层列表本质上必须保持**与原句一致的显示顺序**
- `SentencePyramidMatchedGroup.words`：当前分组命中的一个或多个连续 `AssBlankSubtitle`
- `SentencePyramidMatchedGroup.slot`：当前分组命中的 `QuizModelStemSlot?`

补充约束：

- 只要 `allBlanks` 非空，这个方法就不应该返回空列表
- 如果没有任何 slot 命中，则返回默认分组结果，例如每个 `AssBlankSubtitle` 单独一组，且 `slot == null`

例如：

```dart
[
  SentencePyramidMatchedGroup(words: [AssBlankSubtitle(text: "I")], slot: subject),
  SentencePyramidMatchedGroup(words: [AssBlankSubtitle(text: "spent")], slot: spend_verb),
  SentencePyramidMatchedGroup(words: [AssBlankSubtitle(text: "nineteen"), AssBlankSubtitle(text: "yuan")], slot: price_or_quantity),
  SentencePyramidMatchedGroup(words: [AssBlankSubtitle(text: "on")], slot: null),
  SentencePyramidMatchedGroup(words: [AssBlankSubtitle(text: "it")], slot: object),
  SentencePyramidMatchedGroup(words: [AssBlankSubtitle(text: ".")], slot: null),
]
```

## 与页面消费方的契约

当前页面已经把题干数据调整成了“分组对象结构”：

- 外层 `List`：一个展示块
- 每个块同时需要：
  - `words`
  - `slot`

也就是说，`matchAssBlankSubtitle` 返回的每一个 `SentencePyramidMatchedGroup`，最终都会被页面当成一个独立块渲染。

因此：

- `matchAssBlankSubtitle` 本身必须对异常/未命中场景做完兜底
- 页面层不应该再额外写 “如果为空就退回原始 `blanks`” 的二次分支

因此这里要额外明确两个约束：

### 1. 分组粒度要服务页面展示，同时要保留 slot 元信息

- 单词 slot，例如 `I`，返回 `words: [I]`
- 多词 slot，例如 `nineteen yuan`，返回 `words: [nineteen, yuan]`
- 这正好对应页面里 `_buildStemWordsTextListWidget` 对“一个词”与“多个词”的两种展示逻辑
- 并且页面标题、标签、后续交互，都应该从 `slot` 字段读取，而不是再靠顺序猜

### 2. 句尾标点虽然单独返回，但页面必须特殊渲染

因为页面当前是“一个外层分组 = 一个展示块”，所以如果直接把 `[.]` 当普通分组渲染，会出现：

- 单独占一个块
- 可能出现多余间距
- 甚至出现不应该显示的标题/容器

所以提示词里要明确：

- **数据层**：所有未命中 slot 的片段都要保留下来
- **页面层**：`slot == null` 的分组需要显示内容，但不显示标题
- 这包括句尾标点，也包括像 `on` 这种未被 slot 覆盖的普通词

换句话说，`[.]` 和 `[on]` 都属于“无 slot 分组”，因此 `slot == null`。

### 3. 当前方法现在必须同时返回 slot

页面上方的标题文案，例如“主语”，本质上来自 slot 语义，而不是来自 `AssBlankSubtitle`。

因此这个方法的职责现在升级为：

- 按展示需要把 ASS 片段分组好
- 给每个普通分组带上它实际命中的 `slot`
- 给特殊标点分组返回 `slot == null`

页面层不应该再自己推导“当前 group 对应哪个 slot”。

## 推荐实现思路

1. 先把 `slots` 过滤成有效项，只保留 `slot.text` 非空的数据，并保持原顺序。
2. 对 `allBlanks` 生成便于匹配的视图：
   - 原始项保留
   - 另外准备一个“是否为有效词项”的判断
   - 再准备一个轻量标准化文本
3. 使用双指针：
   - 一个指针遍历有效 `slots`
   - 一个游标指向 `allBlanks` 当前未消费的位置
   - 匹配必须从当前游标位置开始尝试，不能偷偷向后跨过未显示词
4. 对每个 slot：
   - 先把 `slot.text` 轻量标准化后按空格拆词
   - 从当前游标开始尝试匹配当前 slot
   - 该区间中有效词项拼接后的结果，必须与 slot 的标准化文本完全一致
   - 如果先遇到的是 `isCloze == true` 的占位片段，则直接把这个片段作为当前 slot 的分组
5. 命中后：
   - 收集这个区间内真正属于 slot 的 `AssBlankSubtitle`
   - 组装成 `SentencePyramidMatchedGroup(words: ..., slot: currentSlot)`
   - 将它加入结果
   - 更新全局游标到命中区间之后
6. 如果当前游标位置无法命中当前 slot：
   - 把当前 `allBlanks[cursor]` 直接输出为 `SentencePyramidMatchedGroup(words: [currentWord], slot: null)`
   - 然后游标加一，继续尝试匹配同一个 slot
7. 全部 slot 处理完后：
   - 把剩余未消费片段逐个输出为 `slot: null` 的普通分组
8. 如果最终结果仍为空，但 `allBlanks` 非空：
   - 直接退回默认分组结果，每个 `AssBlankSubtitle` 单独一组，且 `slot: null`

## 重复词命中规则

如果正文中存在重复词或重复短语，例如：

- `I saw it and I bought it.`

而 slots 中也包含：

- `I`
- `it`

则匹配规则必须固定为：

- 只从当前游标之后开始找
- 命中“第一个合法连续区间”就立即使用
- 不回溯，不做全局最优匹配

这条规则必须写死，否则实现时容易出现两种不一致行为：

- 有的人会取最近命中
- 有的人会继续往后找更长命中

当前方法应采用最简单且最稳定的策略：

- **当前游标之后，第一个合法命中优先**
- 如果在当前游标处先遇到 cloze 占位符，则优先把这个 cloze 占位符归给当前 slot

## 细节约束

- 不要修改传入的 `allBlanks`
- 不要新造假的时间数据
- 返回的应当是原始 `AssBlankSubtitle` 对象引用，或者基于原对象的等价安全引用集合
- 保证结果顺序稳定
- 保证多词 slot 一定是连续片段
- 未被 slots 覆盖的普通正文片段必须保留并返回
- 所有 `slot == null` 的普通词或标点都要按原句顺序保留
- 重复词场景下，始终取当前游标后的第一个合法命中
- 当前方法需要同时返回分组结果和对应的 slot
- 如果 slot 对应正文已被 `{{n}}` 替换，则允许用当前游标后的第一个 cloze 占位符兜底匹配
- 不要在这个工具类里新增通用文本清洗正则
- 不要依赖工具类内部去解析 `{{n}}` 对应答案，答案仍由页面侧 `getCorrectAnswer(...)` 获取

## 针对当前示例的明确期望

针对示例句子：

`I spent nineteen yuan on it.`

和 slots：

- `I`
- `spent`
- `nineteen yuan`
- `it`

期望命中：

- `I` -> `allBlanks[0]`
- `spent` -> `allBlanks[1]`
- `nineteen yuan` -> `allBlanks[2] + allBlanks[3]`
- `it` -> `allBlanks[5]`
- `.` -> 作为独立分组返回

其中：

- 中间的 `on` 不属于任何 slot，需要跳过，不返回
- 结尾的 `.` 不属于任何 slot，但它是句尾特殊标点，需要单独返回

## 实现风格要求

- 代码保持单行可读，避免不必要折行
- 不使用嵌套三元表达式
- 可以补充少量高价值注释，重点解释匹配策略和失败回退策略
- 优先写成可读、可验证、可扩展的纯方法
