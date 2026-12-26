# oral_evaluation_service 改造提示词

你现在要改造 `lib/utils/oral_evaluation_service.dart` 以及它在句子评测中的接入方式，目标是把当前实现收敛为 **单题单链接** 模式，先解决断网重连后旧连接与新题目连接互相打架、导致流程卡死的问题。

## 一、背景与现状

- 当前 `OralEvaluationHttpService` 是单例。
- 当前服务内部持有全局 `_webSocketChannel`、`websocketStreamController`、`_isReconnecting`、`_manuallyClosed`、`_reconnectAttempts`。
- 当前 `connectWebSocket()` 在开始时会先调用 `_disposeSocket(closeStreamController: false)`。
- 当前 `_scheduleReconnect()` 使用 `Future.delayed(const Duration(seconds: 3))` 发起自动重连，但这个延迟任务不可取消。
- 当前页面退出、暂停、恢复、重新进题时，也会调用 `disposeWebSocket()` / `connectWebSocket()`。
- 在“断网 -> 退出或切题 -> 恢复网络 -> 再次进入题目”场景下，旧重连任务仍可能继续执行，和新题目的连接流程抢占同一个单例资源，造成反复 `dispose/connect/dispose/connect`，最终卡死。

## 二、改造目标

把评测 websocket 调整为 **单题单链接、单次评测单生命周期**：

1. 每次进入一道需要口语评测的题目时，只为当前题目创建并持有自己的连接状态。
2. 当前题目结束、重置、暂停、销毁时，必须彻底释放当前题目的 websocket 及其相关监听、重连任务。
3. 旧题目的任何异步回调、自动重连、延迟任务，都不允许再影响新题目。
4. 不支持多题并行复用同一个 websocket 连接。
5. 先保证稳定性，再考虑性能优化；本次不要追求“整套题共用长连接”。

## 三、必须遵守的设计原则

### 1. 单题单链接

- 一个题目实例只能绑定一个 websocket 会话。
- 新题开始前，必须确认上一题的连接、监听、重连任务已全部失效。
- 不允许旧题连接继续向新题分发数据。

### 2. 生命周期闭环

- `connect -> init -> start -> send audio -> stop -> receive final result -> dispose`
- 任一异常分支都必须能走到最终释放。
- `dispose` 必须是幂等的，可重复调用，不抛异常。

### 3. 重连必须可控

- 不允许使用不可取消的裸 `Future.delayed` 作为长期重连机制。
- 如果仍保留重连能力，必须有当前题目的会话标识或 generation 标识。
- 旧会话失效后，延迟中的重连任务必须自动放弃执行。
- 手动关闭后，禁止再次自动重连。

### 4. 结果隔离

- 当前题目只能接收当前题目会话的 websocket 消息。
- 页面 `dispose`、`pause`、`reset` 后，任何晚到消息都必须被忽略。
- 不允许把旧题残留结果继续投递到新的 `recordResultStreamController`。

### 5. 非阻塞

- 不要引入会阻塞主线程的同步等待。
- 网络失败、连接失败、重连失败应视为“当前评测失败并退出当前流程”，不能把整个题目流程卡死。

## 四、推荐改造方向

本次优先选择下面这条路线，不要扩展成大而全的连接池：

### 路线：将 websocket 会话从“全局单例状态”改成“单次题目会话状态”

建议方向如下：

1. 为 `OralEvaluationHttpService` 引入“评测会话 id / generation id / owner token”。
2. 每次 `connectWebSocket()` 时生成新的会话标识。
3. `_scheduleReconnect()` 执行前后都要校验当前会话是否仍然有效。
4. `disposeWebSocket()` 时不仅要关闭 socket 和 stream，还要使当前会话失效，并取消待执行的重连任务。
5. 所有 websocket 回调、重连回调、消息分发前，都要先校验“是不是当前会话”。
6. `sentence_evaluation.dart` 中的 `listenerRecord()` 在重新初始化前，要先取消旧的 `recordFileStreamController`、`streamSubscription`、`recordResultStreamController`、`waveAmplitudeSubscription`，避免重复监听。

## 五、必须重点修掉的问题

### 问题 1：旧重连任务不可取消

当前 `_scheduleReconnect()` 的延迟重连在旧题销毁后仍可能执行，这是本次最优先要修复的问题。

### 问题 2：`connectWebSocket()` 会重置手动关闭状态

当前 `connectWebSocket()` 一开始就把 `_manuallyClosed = false`，会把旧题已经关闭的状态重新打开。需要改成只有“当前新会话确认生效”时，才进入可连接状态，而不是简单覆盖全局标记。

### 问题 3：服务是单例，但题目没有隔离 ownership

当前多个题目或多个生命周期事件都在操作同一个服务实例，但没有 owner 概念，容易串题。必须补上“当前连接属于谁”的约束。

### 问题 4：页面层重复订阅

`sentence_evaluation.dart` 中 `listenerRecord()` 每次调用前，没有先系统性释放旧订阅；在暂停恢复、重进题目、重置状态时，容易重复监听，放大异常行为。需要一并梳理。

## 六、实现约束

1. 保留现有日志风格，继续输出 `quiz----` 前缀日志，方便对比改造前后行为。
2. 不要破坏现有评测协议字段。
3. 不要把本次改造扩散到无关题型。
4. 不要为了“避免卡死”而简单粗暴删除全部重连逻辑；如果保留重连，必须做到可取消、可失效、可隔离。
5. 不要依赖用户手动返回页面来恢复状态；题目自身要能自洽清理。

## 七、验收标准

至少满足以下场景：

1. 正常有网进入句子评测，流程可正常完成。
2. 断网进入句子评测，连接失败后能正常提示，不会卡死。
3. 断网后退出题目，再恢复网络重新进入，旧连接不会继续影响新题。
4. 断网期间触发过自动重连，随后页面销毁，恢复网络后不会再出现旧重连抢占新连接。
5. 连续做多道句子评测题时，上一题释放干净，不会把旧结果投递到下一题。
6. `disposeWebSocket()` 可重复调用，不报错、不残留异步副作用。

## 八、建议输出

开始改代码前，请先给出：

1. 根因拆解
2. 改造方案
3. 需要修改的文件列表
4. 每个文件的职责变化
5. 风险点与回归点

改代码后，请补充：

1. 关键日志点
2. 生命周期时序说明
3. 断网重连与销毁场景的验证结论

## 九、一句话目标

请把当前口语评测 websocket 从“全局单例共享连接 + 不可取消重连”改造成“单题单链接 + 生命周期隔离 + 旧会话彻底失效 + 不再串题”的稳定实现。
