# [OPEN] android-audio-stall

## 背景
- 症状：安卓端音频偶发播放不出来，部分题型会表现为界面卡住或流程不前进。
- 当前高发范围：`lib/alphabet_words`、`lib/image_text_matching`、`lib/sound_blocks`
- 已知排除项：宿主已开启 `android:usesCleartextTraffic="true"`；`first_time_learning` 长期稳定，暂不作为重点方向。

## 本轮目标
- 先构造一套可重复触发问题的路径。
- 收集运行时证据，确认是音频上下文、播放器重入、还是并发抢焦点导致。
- 在拿到证据前，不修改业务逻辑。

## 初始假设
- 假设 1：这 3 个题型没有初始化 `AudioContext`，导致安卓音频焦点在特定时序下静默失败。
- 假设 2：`sound_blocks` 中题干音频与选项音频并发，两个播放器在安卓上互相抢占，导致某一条播放链路失声。
- 假设 3：`image_text_matching` 使用同一个 `AudioPlayerEx` 重入播放，上一段未完全收尾时下一段开播，导致状态机异常。
- 假设 4：`alphabet_words` 在拖拽过程中高频 `stop + SinglePlay`，安卓端在连续短音频切换时更容易出现失败。
- 假设 5：问题与资源本身无关，而与“进入页面后首播、切后台恢复、快速连续点击/拖拽”这类时序触发有关。

## 证据需求
- 需要记录每次播放请求的：页面、音频类型、来源、开始时间、结束时间、是否真正开始播放、是否超时、是否被 stop、是否被下一次播放覆盖。
- 需要记录安卓端复现步骤和设备信息。

## 当前状态
- 状态：已创建 `example/lib/alphabet_audio_stress_page.dart` 模拟页，并接入 `example/lib/audio_debug_reporter.dart` 上报链路。
- 入口：`example/lib/main.dart` 首页新增“音频压测”按钮。
- 调试环境：`.dbg/android-audio-stall.env`
- 当前上报地址：`http://192.168.58.247:7778/event`
- 新增控制：压测页现在会将题干音频与目标字母音频预下载到本地临时目录，后续播放优先走本地文件，网络只做兜底。
- 已有证据：本地资源模式下仍可复现“30 轮结束后字母继续播放”“TimeoutException after Future not completed”“连续 AudioFocus -3”，可基本排除纯网络因素。

## 本轮追加目标
- 继续复现“完全不播放”或“页面看似继续，但音频完全失声”的硬故障。
- 区分它是“单词题干起播失败”还是“字母短音全部失声”。
- 收集触发前后的时序条件，特别是前后台切换、连续点击、拖尾积压之后的首个播放请求。

## 本轮追加假设
- 假设 6：大量 `SinglePlay` 实例超时后仍需等待底层释放，造成新的播放器虽然被创建，但实际无法起播，表现为完全失声。
- 假设 7：题干主播放器在被多次 `stop/play` 后进入安卓底层异常状态，后续 `playFileOrNet()` 返回但没有真实声音输出。
- 假设 8：前后台切换会放大 `AudioFocus` 丢失问题，导致恢复后 UI 继续调度播放，但底层已经拿不到可用焦点。
- 假设 9：完全失声更容易发生在“拖尾积压刚释放完的一小段窗口”，此时新请求与旧实例回收重叠，播放器状态机最脆弱。
- 假设 10：压测页调试上报在播放前使用同步 `await`，HTTP 上报超时会直接表现为点击后约 1 秒才开始播放，这是调试插桩引入的假延迟。

## 本轮计划
- 先不修改业务逻辑，优先用现有压测页做 3 组更激进复现：
- A 组：关闭 `AudioContext`，自动压测跑到尾声时连续手点字母并观察是否出现全失声。
- B 组：自动压测过程中切后台 1-2 秒再恢复，继续手点字母和题干。
- C 组：压测结束后立刻连续点 `只播题干` 和字母，观察是否进入“按钮有效但完全没声”状态。
- 调整调试插桩：将播放前的 `AudioDebugReporter.report()` 从同步等待改成 `unawaited`，并把上报超时缩短到 250ms，避免调试代码污染播放延迟观测。
- 新增高压预设：压测页增加 `标准 30 轮 / 增强 120 轮 / 极限 300 轮 / 无限 Soak` 四档预设，并支持“轮次重叠”来故意制造更高并发。
- 下一轮重点：优先使用 `极限 300 轮` 和 `无限 Soak`，观察是否出现“事件继续刷新但题干和字母都完全无声”的硬故障。

## 新证据（2026-07-27）
- 已拿到安卓真机崩溃日志：`Scudo OOM: The process has exhausted 256M for size class 4624`，随后 `malloc(...) failed`、`Failed to commit: 12 (Out of memory)`，最终 `SIGABRT`。
- 崩溃前反复出现：`AudioPlayer严重错误: TimeoutException after 0:00:30.000000: Future not completed`。
- 崩溃前大量出现 `MediaPlayer finalize() native_finalize called/finished`，说明大量播放器实例在垃圾回收与 native finalize 阶段集中回收。
- 结论趋向：并不是先进入“完全无声”再稳定停住，而是高压下先积压大量 `SinglePlay`/`AudioPlayerEx` 实例，native 资源回收跟不上，最终直接 OOM 崩溃。

## 现阶段结论
- 假设 6 基本成立：大量 `SinglePlay` 实例超时后仍占用 native 资源，新的实例不断创建，最终把进程拖进 OOM。
- 假设 9 基本成立但表现形式更激烈：播放器状态机最脆弱的窗口并不一定先呈现“完全无声”，在高压设备上会直接演化成 native 内存耗尽。
- 假设 8 暂未被这批日志直接证实；这批崩溃证据更强地指向“实例洪泛 + native 资源释放滞后”。

## 针对用户真实症状的策略调整
- 用户线上主诉是“使用十几分钟后失声并卡住”，而不是闪退，因此压测模型需要从“瞬时洪泛”调整为“低压长跑 + 定期突刺”。
- 新增慢性模型预设：
- `慢性 15 分钟`：低并发、长时间、每 18 轮插入一次短突刺，模拟长时间使用后状态逐步劣化。
- `慢性 无限 Soak`：低压连续运行并带周期性突刺，更适合等待“先失声、后卡住”的慢性故障出现。

## 当前实验方案
- 新增 `example/lib/singleton_play_file_or_net.dart`，仿照 `SinglePlay.playFileOrNet` 实现“单例复用”的实验播放器。
- 压测页 `example/lib/alphabet_audio_stress_page.dart` 的字母播放已切换到该单例播放器，`立即停播` 与页面销毁也会主动调用其 `stop/dispose`。
- 本轮目标：验证“复用单个播放器实例”是否能明显缓解长时间运行后的题干失声、整体失声与拖尾漏声。

## 单例实验新证据（2026-07-27）
- 将字母播放改为“单例 + latest wins”后，设备坚持时间变长，但仍会最终崩溃。
- 崩溃点日志显示：`java.lang.OutOfMemoryError: pthread_create (1040KB stack) failed`，堆栈落在 `android.media.MediaPlayer.setSubtitleAnchor -> scanInternalSubtitleTracks`。
- 崩溃前仍可见频繁的 `requestAudioFocus()/abandonAudioFocus()`，且 `USAGE_GAME/CONTENT_TYPE_SONIFICATION` 与 `USAGE_MEDIA/CONTENT_TYPE_MUSIC` 交替出现，说明题干播放器与字母播放器仍在持续互相打断。
- 这说明“多实例播放器洪泛”不是唯一原因；即便字母侧复用单例，只要继续高频 `stop/setSource/play`，底层 `MediaPlayer` 仍会重复创建/释放解码与相关线程，长时运行后依旧可能积累到 OOM。

## 本轮测试调整
- 字母短音实验链路已改为 `audioFocus: AndroidAudioFocus.none`，明确不申请/不抢占题干焦点。
- 题干播放器链路保持不变，本轮重点观察：在“不抢焦点”的前提下，题干是否仍会先失声，整体失声是否明显推迟。
- 为了避免测试工具污染结果，压测页已切到“轻量测试版”：
- `example/lib/audio_debug_reporter.dart` 远程上报已整体关闭。
- `alphabet_audio_stress_page.dart` 已去掉题干位置心跳上报，并将本地事件列表改为 250ms 批量刷新，减少 `setState` 频率与 Dart/Socket 压力。
- 新一轮崩溃栈落在 Flutter `RenderObject._paintWithContext -> flushPaint -> drawFrame`，说明长跑过程中测试页自身的 UI 重绘仍可能是主要放大器之一。
- 因此压测页继续收敛为“近乎无 UI”版本：默认不渲染事件列表，题干状态流不再触发 `setState`，自动压测状态文本也改为 1 秒节流刷新。
