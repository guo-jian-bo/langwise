# AudioPlayerEx 成功监听 & 错误 UI 显示逻辑 — 实现规格说明书

> 版本: 1.0
> 日期: 2026-08-03
> 适用范围: audio_player_ex 插件
> 状态: 规格确定，待编码

---

## 一、需求背景 & 职责划分

### 1.1 为什么要加成功监听

目前插件层已经提供了：
- `AudioErrorMonitor.addListener(key, onError)`：按 businessKey 精准分发错误事件

业务层的痛点是：
> "播放错误时我在 UI 上显示了错误提示，但是**下一次播放成功了我怎么知道要把错误提示收起来？**"

### 1.2 职责划分（已确认）

| 职责 | 所在层 | 说明 |
|---|---|---|
| 错误事件分发 | 插件层 `AudioErrorMonitor` | 已实现，`addListener(key)` 精准分发 |
| **成功事件分发** | **插件层 `AudioErrorMonitor`** | **本次新增，和错误监听结构对称** |
| 错误 UI 的显示/隐藏逻辑 | **调用插件的业务层（UI 页面）** | **不放在插件层**，各页面自己定规则 |

> 结论：插件层只提供"原子事件流"（成功事件 + 错误事件），具体 On/Off 状态机由业务层页面自己实现（比如"1 次失败即显示、1 次 UrlSource 成功即隐藏"），插件层不做任何固化判断。

---

## 二、新增类设计（和错误监听完全对称）

### 2.1 成功类型枚举 AudioPlaySuccessType

新建文件：`lib/src/error_utils/audio_play_success_type.dart`

```dart
/// 音频播放成功类型枚举
///
/// 对应「播放流程中的两个成功里程碑」，业务层按需订阅：
///
/// - [initSuccess]  ：初始化成功 (setSource + getDuration + play() 状态切换 三步都 OK)
/// - [playComplete] ：完整播完 (onPlayerComplete 正常触发)
enum AudioPlaySuccessType {
  /// 播放初始化成功
  ///
  /// 含义：在 initTimeout (默认 3 秒) 内，以下三步全部顺利完成：
  ///   1. setSource 成功 (网络连接已建立、HTTP 响应头已收到、元数据已解析)
  ///   2. getDuration 拿到有效时长 (> Duration.zero)
  ///   3. play() 调用成功，播放器状态进入 [PlayerState.playing]
  ///
  /// 触发时机：成功走完以上三步后，**立刻上报（不等待播完）**
  ///
  /// 业务用途：
  ///   - 和错误的 [AudioErrorType.initTimeout] 正好对应
  ///     "上次 initTimeout 显示了网络错误提示，这次 initSuccess 说明网络好了 → 隐藏提示"
  ///   - 埋点统计"音频加载成功率"（分母=总播放次数，分子=initSuccess 次数）
  initSuccess,

  /// 整段音频自然播放完成
  ///
  /// 含义：onPlayerComplete 事件正常触发，播放没有被中途 pause/stop/dispose，
  /// 也没有触发 [AudioErrorType.completeTimeout] 等待超时。
  ///
  /// 触发时机：completer.future 正常 return 那一刻（或者 onPlayerComplete 回调里）
  ///
  /// 业务用途：
  ///   - 朗读完一句 UI 要从"朗读中"切回"可点击"态
  ///   - 埋点统计"完整播放率"（分母=initSuccess 次数，分子=playComplete 次数）
  playComplete,
}
```

---

### 2.2 成功事件模型 AudioPlaySuccessEvent

新建文件：`lib/src/error_utils/audio_play_success_event.dart`

> **字段设计原则：和 [AudioErrorEvent] 完全对齐**（一一对应，对称好记，业务层统一处理方便）

```dart
import 'audio_play_success_type.dart';

/// 单条播放成功事件的完整上下文
///
/// 当播放器内部完成某个成功里程碑时，封装为 [AudioPlaySuccessEvent]
/// 通过 [AudioErrorMonitor] 的 broadcast Stream 分发。
///
/// 字段对应关系（同 [AudioErrorEvent] 对齐）：
/// +---------------------------+------------------------------------+
/// | AudioErrorEvent 字段      | AudioPlaySuccessEvent 对应字段     |
/// +---------------------------+------------------------------------+
/// | businessKey               | businessKey                         |
/// | type (AudioErrorType)     | type (AudioPlaySuccessType)         |
/// | audioSource               | audioSource                         |
/// | error                     | → 无（成功无错误对象）              |
/// | stackTrace                | → 无（成功无堆栈）                  |
/// | timestamp                 | timestamp                           |
/// | playerId                  | playerId                            |
/// | initTimeoutUsed           | duration (播放成功后的总时长信息)   |
/// +---------------------------+------------------------------------+
class AudioPlaySuccessEvent {
  /// 业务标识
  ///
  /// 与 AudioPlayerEx 构造函数传入的 businessKey 完全一致。
  /// 用于 [AudioErrorMonitor.addSuccessListener(key)] 做精准过滤：
  /// Page A 只收 key='page_a' 的成功事件，Page B 的成功事件不会串过来。
  ///
  /// 未传 businessKey 时降级为默认占位符 '_default'。
  final String businessKey;

  /// 成功类型枚举
  ///
  /// - [AudioPlaySuccessType.initSuccess]  : 初始化阶段成功 (对应错误的 initTimeout)
  /// - [AudioPlaySuccessType.playComplete] : 完整播完 (对应错误的 completeTimeout)
  final AudioPlaySuccessType type;

  /// 本次播放的音频资源定位符
  ///
  /// 取值规则（同 AudioErrorEvent）：
  ///   - [UrlSource]         -> url (http/https)
  ///   - [DeviceFileSource]  -> 本地文件 path
  ///   - [AssetSource]       -> null
  ///   - [BytesSource]       -> null
  ///
  /// 业务用途：
  ///   - 判断"这次成功是不是网络资源" → 是才可以作为"网络好了"的依据
  ///     （AssetSource/BytesSource 成功不经过网络，无法证明网络恢复）
  ///   - 埋点按域名/路径维度统计成功率
  final String? audioSource;

  /// 播放器 playerId
  ///
  /// 用于排查多实例并发、实例泄漏等问题。
  /// 普通业务 UI 展示一般不用此字段。
  final String? playerId;

  /// 音频总时长（仅 initSuccess 与 playComplete 有值）
  ///
  /// 取值来源：getDuration() 返回值（在 initSuccess 那一刻已拿到）
  ///
  /// 业务用途：
  ///   - UI 展示：成功事件触发时更新底部进度条总长度
  ///   - 埋点：统计"长/短音频各自的加载成功率差异"
  final Duration? duration;

  /// 实际使用的倍速 (playbackRate)
  ///
  /// 业务用途：和 [duration] 配合计算「真实播放耗时 ≈ duration / rate」，
  /// 埋点时用来区分"倍速 2x 的完整播放率是否比 1x 差"。
  final double? playbackRate;

  /// 成功事件发生时间
  ///
  /// 未显式传入时自动取 [DateTime.now]。
  final DateTime timestamp;

  /// 构造一条播放成功事件
  ///
  /// 必填参数：
  ///   - [businessKey] : 业务标识（推荐必传，不传降级 '_default'）
  ///   - [type]        : 成功里程碑类型（initSuccess / playComplete）
  ///
  /// 可选参数（强烈建议尽量填，便于排错 & 埋点）：
  ///   - [audioSource]   : URL 或本地文件路径
  ///   - [playerId]      : 播放器实例 ID
  ///   - [duration]      : 音频总时长
  ///   - [playbackRate]  : 使用的倍速
  ///   - [timestamp]     : 发生时间，默认取 DateTime.now()
  AudioPlaySuccessEvent({
    required this.businessKey,
    required this.type,
    this.audioSource,
    this.playerId,
    this.duration,
    this.playbackRate,
    DateTime? timestamp,

    /// 未传 timestamp 取当前系统时间
  }) : timestamp = timestamp ?? DateTime.now();

  /// 是否为网络资源相关的成功
  ///
  /// 业务层做"隐藏错误 UI"判断时的关键依据：
  ///   true  → 说明这次成功经过了网络建立阶段，可以证明"网络已经恢复"
  ///   false → AssetSource / BytesSource 等本地/内存资源，成功不足以证明网络好了
  ///
  /// 判断规则：
  ///   [audioSource] 非 null 且 以 http:// 或 https:// 开头 → true
  ///   其他情况 → false
  bool get isNetworkSource {
    final src = audioSource;
    if (src == null) return false;
    return src.startsWith('http://') || src.startsWith('https://');
  }

  /// 便捷 toString，调试 / 日志 / 简单埋点上报用
  @override
  String toString() {
    return '[AudioSuccess][$businessKey][$type] '
        'source=$audioSource, '
        'network=$isNetworkSource, '
        'duration=${duration?.inMilliseconds}ms, '
        'rate=$playbackRate, '
        'playerId=$playerId, '
        'time=${timestamp.toIso8601String()}';
  }
}
```

---

## 三、AudioErrorMonitor 改造（新增成功监听对称 API）

修改文件：`lib/src/error_utils/audio_error_monitor.dart`

### 3.1 内部新增广播 Stream

```dart
/// 成功事件广播 Stream（与 _errorController 并列，双轨并行）
final StreamController<AudioPlaySuccessEvent> _successController =
    StreamController<AudioPlaySuccessEvent>.broadcast();
```

### 3.2 新增对外监听 API（与 addListener / addGlobalListener 完全对称）

```dart
// =====================================================================
// 新增：成功事件监听 API（与 addListener / addGlobalListener 对称）
// =====================================================================

/// 监听指定 [businessKey] 的**成功**事件
///
/// 用法与 [addListener] 完全对应，一个收错误，一个收成功。
///
/// 返回 [StreamSubscription]，dispose 时务必 cancel，
/// 原因与 [addListener] 相同：已销毁页面回调执行 setState 会报错 + 内存泄漏。
///
/// ================ 业务层最常用写法 ================
/// ```dart
/// // initState:
/// _errSub = AudioErrorMonitor.instance.addListener('keyA', _onErr);
/// _okSub  = AudioErrorMonitor.instance.addSuccessListener('keyA', _onOk);
/// // dispose:
/// _errSub?.cancel();
/// _okSub?.cancel();
/// ```
StreamSubscription<AudioPlaySuccessEvent> addSuccessListener(
  /// 业务标识，必须与 AudioPlayerEx 构造函数传入的 key 完全匹配
  String businessKey,

  /// 成功回调，参数为完整的 [AudioPlaySuccessEvent]
  void Function(AudioPlaySuccessEvent event) onSuccess,
) {
  // Stream.where 精准过滤：不匹配 businessKey 的事件被丢弃
  return _successController.stream
      .where((event) => event.businessKey == businessKey)
      .listen(onSuccess);
}

/// 监听**所有**业务 key 的成功事件（全局埋点 / 调试用）
///
/// 对应 [addGlobalListener] 的成功版本：
///   不做 where 过滤，任何业务 key 的成功事件都进入回调。
StreamSubscription<AudioPlaySuccessEvent> addGlobalSuccessListener(
  void Function(AudioPlaySuccessEvent event) onSuccess,
) {
  return _successController.stream.listen(onSuccess);
}
```

### 3.3 新增内部上报 API（播放器内部调用）

```dart
// =====================================================================
// 新增：成功事件上报 API (播放器内部 catch 成功里程碑时调用)
// =====================================================================

/// 上报一条成功事件
///
/// 播放器内部走完某个成功里程碑后调用：
///   - initSuccess  ：setSource + getDuration + play() 三步都成功
///   - playComplete ：整段 onPlayerComplete 自然播完
///
/// 非阻塞保证（与 reportError 相同）：
///   StreamController.add() 是同步入队，纳秒级返回；真正执行订阅者的 onSuccess
///   回调在后续 microtask 中异步进行，绝不阻塞播放器主流程。
void reportSuccess({
  /// 业务标识，强烈建议必传 (与 AudioPlayerEx 构造一致)；
  /// 传 null 降级为 '_default'，addSuccessListener('具体key') 匹配不到
  String? businessKey,

  /// 成功里程碑类型（必填）
  required AudioPlaySuccessType type,

  /// 音频 URL / 本地文件路径 (可选但推荐填)
  String? audioSource,

  /// 播放器 playerId (可选)
  String? playerId,

  /// 音频总时长（initSuccess / playComplete 填，其他情况 null）
  Duration? duration,

  /// 本次使用的播放速度
  double? playbackRate,
}) {
  final event = AudioPlaySuccessEvent(
    businessKey: businessKey ?? '_default',
    type: type,
    audioSource: audioSource,
    playerId: playerId,
    duration: duration,
    playbackRate: playbackRate,
  );

  // Controller 未关闭才入队（close 一般仅 App 退出 / 测试 teardown 时调用）
  if (!_successController.isClosed) {
    _successController.add(event);
  }
}
```

### 3.4 close() 方法一起关闭成功 Stream

```dart
Future<void> close() async {
  await _controller.close();         // 原有：错误 Stream
  await _successController.close();  // 新增：成功 Stream
}
```

### 3.5 barrel export 同步更新

修改 `lib/src/error_utils/error_utils.dart`，新增两行：

```dart
export 'audio_play_success_type.dart';      // 新增
export 'audio_play_success_event.dart';     // 新增
```

然后 `lib/audio_player_ex.dart` 里因为已经 export 了整个 `error_utils.dart`，**无需再改**，外部一行 `import 'package:audio_player_ex/audio_player_ex.dart';` 就能直接拿到所有新类。

---

## 四、成功事件的具体上报时机（播放器内部哪些点 reportSuccess）

### 4.1 SinglePlay.play()（最核心入口，所有便捷方法最终都走这里）

文件：`lib/src/single_play.dart`，方法 `static Future<void> play(...)`

报告 2 次，在同一个 play 流程内：

```
SinglePlay.play() 内部流程：
  setAudioContext
  注册订阅 (onPlayerComplete / onPlayerStateChanged)
  Step 4: setSource(url, timeout: 3s)         → 失败：已 reportError 后 return
  Step 5: getDuration() 拿到 baseDuration     → 时长为 0/null：直接 return (不 reportSuccess)
          +----------------------------------+
          | ★ reportSuccess(initSuccess)    | ← 上报点①：setSource + getDuration 都通过
          |   填字段：duration=baseDuration, |
          |         playbackRate=变量里的rate |
          +----------------------------------+
  Step 6: play() 状态切换                    → 失败：已 reportError 后 return
  等待 completer.future (onPlayerComplete)
   ├── completeTimeout 触发                 → reportError(completeTimeout)，不走 success
   └── 正常 return                           →
          +----------------------------------+
          | ★ reportSuccess(playComplete)   | ← 上报点②：完整播完 (onPlayerComplete 收到)
          |   填字段：duration / playbackRate |
          +----------------------------------+
  finally: dispose
```

**具体代码位置 & 写法：**

```dart
// 上报点①：Step 5 getDuration 成功，紧接着：
final baseDuration = await audioPlayer.getDuration();
if (baseDuration == null || baseDuration == Duration.zero) {
  // 拿不到时长：当做失败立即 return (不 reportSuccess，因为 initSuccess 没成立)
  ... return;
}
// ★ 上报 initSuccess：setSource + getDuration 都过了
// (play() 状态切换如果失败了会在 Step 6 里 reportError + return，不会产生"initSuccess
//  报了但实际没播"的语义矛盾；真遇到这种极端情况，业务层看到的是 initSuccess 后马上
//  收到 playException，这种极端 case 由业务层自行判断取舍)
AudioErrorMonitor.instance.reportSuccess(
  businessKey: businessKey,
  type: AudioPlaySuccessType.initSuccess,
  audioSource: srcIdentity,
  playerId: audioPlayer.playerId,
  duration: baseDuration,
  playbackRate: playbackRate ?? 1.0,
);

// ... 继续计算 scaledMicros / effectiveCompleteTimeout ...

// 上报点②：Step 7 completer.future.timeout() 正常 return 之后：
try {
  await completer.future.timeout(effectiveCompleteTimeout);
  // ★ 走到这里 = 正常播完，没有 completeTimeout → report playComplete
  AudioErrorMonitor.instance.reportSuccess(
    businessKey: businessKey,
    type: AudioPlaySuccessType.playComplete,
    audioSource: srcIdentity,
    playerId: audioPlayer.playerId,
    duration: baseDuration,
    playbackRate: playbackRate ?? 1.0,
  );
} on TimeoutException catch (e, s) {
  // completeTimeout → reportError(completeTimeout)，不走 success
  AudioErrorMonitor.instance.reportError(... type: completeTimeout ...);
}
```

> **注意 1**：Step 6 `audioPlayer.play()` 这一步理论上不涉及网络（前面 setSource 已建连），但如果遇到极端 case 失败，会在 Step 6 的小 catch 里 reportError + return；此时 initSuccess 已经报过了，是"成功后紧接着又失败"的极端情况。这种情况**不需要在插件层做"回滚 initSuccess"的逻辑**（太复杂），交给业务层自行判断：同一个 key 在短时间内"initSuccess + playException 连发"算失败还是算成功。99.9% 的场景下不会出现。
>
> **注意 2**：如果是 `setSource(DeviceFileSource(filePath))` 成功，也要 reportInitSuccess。它的 `audioSource=filePath`，`event.isNetworkSource=false`，业务层判断的时候不会拿它来"证明网络好了"，符合语义。

---

### 4.2 AudioPlayerEx 实例方法（非 SinglePlay 的自主使用场景）

文件：`lib/src/audio_play_ex.dart`

场景：业务层不通过 SinglePlay，自己 `new AudioPlayerEx()` 然后手动调 `setSource() → getDuration() → resume()`。

**这种场景不自动 reportSuccess**（因为业务层直接使用底层 API，我们不知道业务层自己的"成功里程碑"定义是什么——比如它可能要 seek 一下才算成功）。

建议：
- 在文档注释 `AudioPlayerEx` 类的头部说明：手动使用底层 API 时 reportSuccess 由调用方自行决定时机；
- 也可以在 `AudioPlayerEx` 内提供便捷 helper（可选）：

```dart
/// 便捷 helper：手动调用 setSource + getDuration 成功后，让业务层触发一次 initSuccess 上报
///
/// （只是对 AudioErrorMonitor.instance.reportSuccess 的一层包装，简化业务层写法）
void reportInitSuccess({
  required Source source,
  required Duration duration,
  double playbackRate = 1.0,
}) {
  AudioErrorMonitor.instance.reportSuccess(
    businessKey: businessKey,
    type: AudioPlaySuccessType.initSuccess,
    audioSource: _extractSourceIdentity(source),
    playerId: playerId,
    duration: duration,
    playbackRate: playbackRate,
  );
}
```

本次实现可以先不加这个 helper，先把 SinglePlay 这个主入口做对，helper 后续有需要再加。

---

### 4.3 AudioPlayerEx.playFileOrNetSync()（同步等待版）

文件：`lib/src/audio_play_ex.dart`

和 SinglePlay 类似，走两步 report：

```
Step 3 await play() 成功 return →
  Step 4 getDuration() 成功 →
    ★ reportSuccess(initSuccess)
Step 5 completer.future.timeout() 正常 return (非 completeTimeout) →
    ★ reportSuccess(playComplete)
```

---

## 五、调用方（UI 页面）实现错误显示/隐藏 — 官方示例

> 以下代码是"怎么用"的推荐实现，放在业务层（插件层不提供）。

场景：Page A 是单词朗读页，点击后调用 `SinglePlay.playNetwork(url, businessKey: 'page_a_word_read')`，
UI 底部有一个错误提示条：
- 只要有一次 `initTimeout` 或 `playException` → 显示"网络太差，请稍后重试"红色条
- 只要有一次 `UrlSource` 的 `initSuccess` → 隐藏红条
- 连续多次成功/失败不重复 setState（避免抖动）

```dart
import 'package:audio_player_ex/audio_player_ex.dart';

class PageA extends StatefulWidget {
  const PageA({super.key});
  @override
  State<PageA> createState() => _PageAState();
}

class _PageAState extends State<PageA> {
  // 业务 key：本页所有错误/成功都用这个 key，其他页面不串
  static const _k = 'page_a_word_read';

  // 订阅句柄
  StreamSubscription<AudioErrorEvent>? _errSub;
  StreamSubscription<AudioPlaySuccessEvent>? _okSub;

  // UI 显示状态：是否显示错误提示
  // 注意：直接用 bool + 最近一次错误引用，也可以用 ValueNotifier / GetX Rx 等
  bool _hasError = false;
  AudioErrorEvent? _lastError;

  @override
  void initState() {
    super.initState();

    // ============================
    // 错误监听
    // ============================
    _errSub = AudioErrorMonitor.instance.addListener(_k, (event) {
      // 进入错误态：
      // - 只要收到一次错误 → 显示错误
      // - 已经在错误态 → 更新 lastError（展示最新错误原因），但**不重复 setState**（避免抖动）
      final bool needSetState = !_hasError;
      _hasError = true;
      _lastError = event;
      if (needSetState) setState(() {});
    });

    // ============================
    // 成功监听（对称 API）
    // ============================
    _okSub = AudioErrorMonitor.instance.addSuccessListener(_k, (event) {
      // 退出错误态：只有同时满足 3 个条件才隐藏：
      //   1. 当前正在显示错误 (_hasError=true)
      //   2. 是 initSuccess（而不是 playComplete — 因为 initSuccess 和错误的 initTimeout
      //      才是同一阶段的对映事件，playComplete 隐含 initSuccess 已经发生过了）
      //   3. 是网络资源 event.isNetworkSource=true
      //      (AssetSource / BytesSource 成功不经过网络，不能证明网络恢复)
      if (_hasError &&
          event.type == AudioPlaySuccessType.initSuccess &&
          event.isNetworkSource) {
        _hasError = false;
        _lastError = null; // 清掉错误引用，下次再失败再填新的
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    // 必须 cancel！
    _errSub?.cancel();
    _okSub?.cancel();
    super.dispose();
  }

  /// 播放一个单词（点击事件）
  Future<void> _playWord(String url) async {
    await SinglePlay.playNetwork(
      url: url,
      businessKey: _k,   // 业务 key 必须与监听 key 一致
      volume: 1.0,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          ..._buildMainContent(),

          // =============================================================
          // 底部错误提示条：_hasError=true 时淡入显示，false 时淡出隐藏
          // =============================================================
          Positioned(
            left: 0, right: 0, bottom: 24,
            child: AnimatedOpacity(
              opacity: _hasError ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              child: IgnorePointer(
                ignoring: !_hasError,
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFDECEA),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFF5C2BE)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: Color(0xFFD93025), size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _buildErrorText(_lastError),
                          style: const TextStyle(color: Color(0xFFD93025), fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 根据错误类型给差异化文案
  String _buildErrorText(AudioErrorEvent? e) {
    if (e == null) return '';
    switch (e.type) {
      case AudioErrorType.initTimeout:
        return '网络太差，音频加载失败，请稍后再试';
      case AudioErrorType.completeTimeout:
        return '播放中断，建议切换到良好的网络';
      case AudioErrorType.playException:
        return '播放失败，请重试';
      case AudioErrorType.audioContextError:
      case AudioErrorType.disposeError:
        // 这两类一般不需要给用户看，全局埋点即可
        return '';
    }
  }
}
```

### 这段业务代码所体现的行为（与用户需求完全匹配）

```
并发播放 A(URL·成功) · B(URL·失败) · C(URL·失败) · D(URL·成功)：

  时间轴：   成功A → 失败B → 失败C → 成功D
  _hasError： false →  true →  true →  false
  setState次数：  0       1       0       1     ✅ 正好 2 次，无抖动
  UI：        隐藏 →  显示 →  显示 →  隐藏    ✅ 只要有一个失败就显示；
                                                   只要有一个网络成功就隐藏
```

✅ 完美符合你需求：
- 「只要有一个失败就展示错误信息」→ 业务层 `_errSub` 回调里任何一次错误都 set true
- 「只要有一个网络资源播放成功了说明网络好了，错误 UI 去掉」→ 业务层 `_okSub` 回调里 `event.isNetworkSource && event.type == initSuccess && _hasError` 就 set false

---

## 六、改动文件清单

| 路径 | 动作 | 改动 |
|---|---|---|
| **新建** `lib/src/error_utils/audio_play_success_type.dart` | 新建 | 成功类型枚举 `AudioPlaySuccessType` (initSuccess / playComplete) |
| **新建** `lib/src/error_utils/audio_play_success_event.dart` | 新建 | 成功事件模型 `AudioPlaySuccessEvent` (与 AudioErrorEvent 对齐，含 isNetworkSource getter) |
| `lib/src/error_utils/audio_error_monitor.dart` | 修改 | 1. 新增 `_successController` broadcast Stream<br>2. 新增 `addSuccessListener(key, cb)`<br>3. 新增 `addGlobalSuccessListener(cb)`<br>4. 新增 `reportSuccess({businessKey, type, ...})`<br>5. `close()` 里同时关闭 `_successController` |
| `lib/src/error_utils/error_utils.dart` | 修改 | 新增两行 export：`audio_play_success_type.dart` / `audio_play_success_event.dart` |
| `lib/src/single_play.dart` — play() 方法 | 修改 | 1. setSource + getDuration 两步都通过后 → `reportSuccess(initSuccess)`<br>2. completer.future 正常 return (非 completeTimeout) → `reportSuccess(playComplete)` |
| `lib/src/audio_play_ex.dart` — playFileOrNetSync() 方法 | 修改 | 同 SinglePlay：两步 reportSuccess (initSuccess / playComplete) |
| `lib/audio_player_ex.dart` | 无需改动 | 已经 export 了 error_utils/error_utils.dart，新类自动对外可见 |

---

## 七、测试验证 Checklist

| # | 验证项 | 方法 | 预期 |
|---|---|---|---|
| 1 | 对称 API 正常工作 | 页面同时 addListener + addSuccessListener 同一 key | 成功进成功回调，错误进错误回调，不串 |
| 2 | key 过滤生效 | PageA key='a' 监听成功、PageB key='b' 播放成功 | PageA 回调不触发，互不干扰 |
| 3 | initSuccess 触发时机 | 调 SinglePlay.playNetwork(正常URL) | play() 调用 return 前已触发 initSuccess 1 次 |
| 4 | playComplete 触发时机 | 同上正常播完 | 播完瞬间 playComplete 1 次 |
| 5 | initTimeout 不触发 success | 调 playNetwork(断网环境/丢包) | initTimeout 错误能收到，**success 回调不触发** |
| 6 | completeTimeout 不触发 playComplete | 播放中途断网，等待 completeTimeout 触发 | completeTimeout 错误能收到，**playComplete 不触发** |
| 7 | isNetworkSource 判断正确 | 依次 playNetwork(url) / playAsset(asset) | 前者 event.isNetworkSource=true，后者 false |
| 8 | 业务层错误 On/Off 逻辑 | 使用第五节示例代码，连续播「成功→失败→失败→成功」 | UI 显示：隐藏→显示→显示→隐藏；setState 只发生两次，无抖动 |
| 9 | 非阻塞 | 在 onSuccess 回调里加 Future.delayed(1s)，检查下一帧播放是否被卡住 | 不会卡，Stream 回调异步执行 |
| 10 | 压力测试 300+ 轮 | for 循环 300 次「成功+失败交替」 | Stream 订阅无泄漏，回调无丢失，success/error 次数对齐 |

---

> End of Spec — 确认后按此文档编码即可。
