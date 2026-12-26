# AudioPlayerEx 网络超时 & 错误监听方案 — 实现规格说明书

> 版本: 1.0
> 日期: 2026-08-03
> 适用范围: audio_player_ex 插件 (audioplayers: ^6.5.1)
> 状态: 已确认，待编码

---

## 一、需求背景与根因分析

### 1.1 问题现象

播放网络音频资源 (UrlSource) 时，在网络不好 / 弱网 / 服务器无响应的情况下，Dart 层的 `await` 会**无限卡住不返回**，导致业务流程挂起，用户界面无响应。

### 1.2 卡住位置 — 精确定位

经过对 audioplayers 6.x 内部机制的分析，**Dart 层唯一会真正卡住的调用是 `setSource(UrlSource(url))`**。

调用链表现分析：

| 步骤 | 调用 | 是否涉及网络 IO | 弱网下表现 | 是否会卡住 |
|---|---|---|---|---|
| 1 | `setSource(UrlSource(url))` | ✅ 是 | DNS解析 → TCP握手 → TLS握手 → HTTP GET → 等待响应头返回，任何一步都可能 hang 无限等待 | ⚠️ **核心卡住点** |
| 2 | `getDuration()` | ❌ 否 | 仅读取 setSource 后已解析好的元数据 (内存读取) | ❌ 不卡 |
| 3 | `play()` (状态切换) | ❌ 否 | 仅触发 native MediaPlayer/AVPlayer start 指令，纯状态切换 | ❌ 不卡 (前提是 step1 setSource 已完成) |
| 4 | `await onPlayerComplete` | — | 等待音频播放完毕，属于预期等待时长，不是卡住 | ❌ 不卡，不算卡住 |

> **注意**：如果直接调用 `audioPlayer.play(UrlSource(url))` (play 内直接传 source 且未提前 setSource)，内部会先隐式执行 setSource，所以也会卡，本质还是 setSource 卡。

### 1.3 当前代码中所有真正会卡的调用点

| 文件 | 行号 | 代码 | 卡住原因 |
|---|---|---|---|
| `single_play.dart` | L278 | `await audioPlayer.setSource(source)` | UrlSource 建立网络连接阶段，无超时保护 |
| `single_play.dart` | L294 | `await audioPlayer.play(source: source, ...)` | 当 source 为 UrlSource 且内部清理触发重入 setSource 时会卡 |
| `audio_play_ex.dart` | L61 | `await _audioPlayer.setSource(source)` | 底层 setSource，无超时保护 |
| `audio_play_ex.dart` | L95 | `await _audioPlayer.play(source, ...)` | 隐式 setSource + 无超时保护 |
| `audio_play_ex.dart` | L419 | `await play(source: source, ...)` (playFileOrNetSync 内) | 同上，内部走 play+setSource 路径 |

### 1.4 现有代码中 .timeout() 加错位置的问题

当前 `single_play.dart` L306 和 `audio_play_ex.dart` L442 两处都把 `.timeout()` 加在了 **等待播放完成的 completer.future** 上。但在此之前的 setSource / getDuration / play 调用已经卡住，根本走不到 completer.future，所以超时完全无效。

---

## 二、核心设计决策 (已确认)

| 决策项 | 选择 | 理由 |
|---|---|---|
| 超时范围 | **整个初始化流程 (setSource + getDuration + play 状态切换) 总共 3 秒超时** | 用户确认：网络资源只会在 setSource 一个地方卡住，其余步骤不卡，统一 3 秒足够且简单 |
| businessKey 位置 | **AudioPlayerEx 构造函数传入，final 字段，不可变** | 属于"这个播放器实例归哪个业务"的元数据，实例级别属性；SinglePlay 是一次性播放，每次 new 都传一次正好 |
| businessKey 覆盖 | **不支持调用级别的临时覆盖** | 用户确认不需要覆盖，一个实例 = 一个业务，简单清晰，想换业务就 new 新实例 |
| 错误监听分发机制 | **单例 + StreamController.broadcast() + businessKey 的 where 过滤** | Dart 原生，零依赖，GetX 项目友好，支持按 key 精准分发 + 全局监听两个场景 |
| 错误上报位置 | **AudioPlayerEx 内部就近上报**，不要求业务层 try-catch | 业务层只需要监听，不需要每个调用自己 try-catch |

---

## 三、类设计

### 3.1 AudioErrorType 枚举

```dart
/// 音频播放错误类型，用于业务层区分处理
enum AudioErrorType {
  /// 播放初始化总超时 (setSource + getDuration + play 整体超过 3 秒)
  /// 这是网络不好时 99% 会触发的错误类型
  initTimeout,

  /// 等待播放完成超时 (非本次核心需求，保留原有 completer.future.timeout，
  /// 超时阈值 = 音频时长 / 倍速 + 1 秒，不占 3 秒初始化超时配额)
  completeTimeout,

  /// 非超时的其他播放异常 (native 抛错、文件损坏等)
  playException,

  /// setAudioContext 失败 (极少发生)
  audioContextError,

  /// dispose / 资源释放失败 (内部错误，一般不需业务处理)
  disposeError,
}
```

### 3.2 AudioErrorEvent 事件模型

```dart
/// 音频错误事件，单条错误的完整上下文
class AudioErrorEvent {
  /// 业务标识，与 AudioPlayerEx 构造函数传入的 businessKey 对应
  /// 用于 AudioErrorMonitor.addListener(key) 精准过滤
  final String businessKey;

  /// 错误类型枚举，业务层可按类型给不同用户提示
  final AudioErrorType type;

  /// 出错的音频资源定位符：
  ///   UrlSource  -> url
  ///   DeviceFileSource -> 文件 path
  ///   AssetSource / BytesSource -> null
  final String? audioSource;

  /// 原始错误对象 (可能是 TimeoutException / 平台异常 / ...)
  final Object error;

  /// 原始堆栈，埋点上报用
  final StackTrace? stackTrace;

  /// 错误发生时间
  final DateTime timestamp;

  /// 播放器 playerId，排查多实例冲突问题用
  final String? playerId;

  /// 本次使用的初始化超时阈值 (目前固定 3 秒，后续可调参时记录实际值)
  final Duration? initTimeoutUsed;

  AudioErrorEvent({
    required this.businessKey,
    required this.type,
    required this.error,
    this.audioSource,
    this.stackTrace,
    this.playerId,
    this.initTimeoutUsed,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  @override
  String toString() {
    return '[AudioError][$businessKey][$type] source=$audioSource, '
        'error=$error, initTimeout=${initTimeoutUsed?.inMilliseconds}ms, '
        'playerId=$playerId, time=${timestamp.toIso8601String()}';
  }
}
```

### 3.3 AudioErrorMonitor 单例 (核心监听类)

```dart
/// 音频播放错误监听器 (广播单例)
///
/// =============== 业务层使用方式 ===============
///
/// // ---- Page A 监听自己业务的错误 ----
/// // initState 里:
/// final sub = AudioErrorMonitor.instance.addListener(
///   'page_a_word_read',
///   (event) {
///     switch (event.type) {
///       case AudioErrorType.initTimeout:
///         _toast('网络太慢，音频加载失败，请稍后再试');
///         break;
///       case AudioErrorType.playException:
///         _toast('播放失败: ${event.error}');
///         break;
///       default: break;
///     }
///   },
/// );
///
/// // dispose 里 (必须取消，避免 setState 回调到已销毁页面):
/// await sub.cancel();
///
///
/// // ---- 全局埋点 / 崩溃上报 (可选) ----
/// final globalSub = AudioErrorMonitor.instance.addGlobalListener(
///   (event) => _uploadToSentry(event.toString(), event.stackTrace),
/// );
///
///
/// =============== 内部使用 ===============
/// AudioPlayerEx 内部 catch 到错误时调用:
/// AudioErrorMonitor.instance.reportError(
///   businessKey: this.businessKey ?? '_default',
///   type: AudioErrorType.initTimeout,
///   error: e,
///   stackTrace: s,
///   audioSource: url,
///   playerId: playerId,
///   initTimeoutUsed: const Duration(seconds: 3),
/// );
///
class AudioErrorMonitor {
  // ---- 单例 ----
  static final AudioErrorMonitor _instance = AudioErrorMonitor._internal();
  factory AudioErrorMonitor() => _instance;
  static AudioErrorMonitor get instance => _instance;
  AudioErrorMonitor._internal();

  // ---- 广播 Stream ----
  final StreamController<AudioErrorEvent> _controller =
      StreamController<AudioErrorEvent>.broadcast();

  // ---- 最近一次错误 (方便 UI "重试上一次" 场景) ----
  AudioErrorEvent? _lastError;
  AudioErrorEvent? get lastError => _lastError;

  // =====================================================================
  // 对外监听 API
  // =====================================================================

  /// 监听指定业务 key 的错误事件
  ///
  /// [businessKey] 必须与 AudioPlayerEx 构造函数传入的 key 完全一致 (String 全匹配)
  /// 返回 [StreamSubscription]，页面 dispose 时务必 cancel，否则：
  ///   1. 已销毁页面执行 setState 抛异常
  ///   2. 回调闭包持有上下文导致内存泄漏 (broadcast 本身不会阻止 GC，但回调仍会执行)
  StreamSubscription<AudioErrorEvent> addListener(
    String businessKey,
    void Function(AudioErrorEvent event) onError,
  ) {
    return _controller.stream
        .where((event) => event.businessKey == businessKey)
        .listen(onError);
  }

  /// 监听全部业务 key 的错误事件 (用于全局埋点 / 崩溃上报 / 调试日志)
  StreamSubscription<AudioErrorEvent> addGlobalListener(
    void Function(AudioErrorEvent event) onError,
  ) {
    return _controller.stream.listen(onError);
  }

  // =====================================================================
  // 对内上报 API (播放器内部调用，业务层不要直接调用)
  // =====================================================================

  /// 上报一条错误事件，会通过 broadcast Stream 分发给所有匹配 key 的监听者
  ///
  /// [businessKey] 允许传 null，内部自动降级为 '_default'，
  /// 但此时 addListener('xxx') 匹配不到，等于"上报但没人收"，所以强烈建议必传。
  void reportError({
    String? businessKey,
    required AudioErrorType type,
    required Object error,
    String? audioSource,
    StackTrace? stackTrace,
    String? playerId,
    Duration? initTimeoutUsed,
  }) {
    final event = AudioErrorEvent(
      businessKey: businessKey ?? '_default',
      type: type,
      error: error,
      audioSource: audioSource,
      stackTrace: stackTrace,
      playerId: playerId,
      initTimeoutUsed: initTimeoutUsed,
    );

    _lastError = event;

    // Stream.add 是同步操作放入队列，不会抛异常阻塞主流程；
    // 即使业务层 onError 回调里 throw，也不会影响到这里 (由 Zone 捕获隔离)
    if (!_controller.isClosed) {
      _controller.add(event);
    }
  }

  // =====================================================================
  // 生命周期
  // =====================================================================

  /// 关闭 Stream Controller (一般不需要调用，单例伴随 App 生命周期)
  /// 仅在特殊场景 (如热重载清理资源 / 测试用例 teardown) 才需要
  Future<void> close() async {
    await _controller.close();
  }
}
```

---

## 四、AudioPlayerEx 改造方案

### 4.1 构造函数改造 (audio_play_ex.dart L19)

```dart
class AudioPlayerEx {
  late final AudioPlayer _audioPlayer;
  bool _isInitialized = false;

  /// 业务标识，构造时传入，final 不可变，不支持覆盖
  /// 用于错误事件的精准分发 (AudioErrorMonitor.addListener 按此 key 过滤)
  /// 推荐必传；不传则降级为 '_default'，监听者无法按 key 匹配到
  final String? businessKey;

  /// 构造函数
  ///
  /// [playerId] 播放器唯一标识，跨平台区分实例用
  /// [prefix] 资源前缀，AudioCache 用
  /// [businessKey] 业务标识，用于错误监听分发，推荐必传
  AudioPlayerEx({
    String? playerId,
    String prefix = 'assets/',
    this.businessKey, // 新增 final 字段，构造后不可变
  }) {
    AudioCache.instance = AudioCache(prefix: prefix, cacheId: "audio_play_ex_cache");
    _audioPlayer = AudioPlayer(playerId: playerId);
    _isInitialized = true;
    AudioPlayer.global.ensureInitialized();
  }
```

### 4.2 新增私有便捷方法：从 Source 提取定位字符串

```dart
  /// 从 Source 中提取可读的资源定位字符串 (用于错误上报)
  /// UrlSource -> url
  /// DeviceFileSource -> path
  /// 其他 (AssetSource/BytesSource) -> null
  String? _extractSourceIdentity(Source source) {
    if (source is UrlSource) return source.url;
    if (source is DeviceFileSource) return source.path;
    return null;
  }
```

### 4.3 setSource 改造 — 可选超时参数 (默认 3 秒)

```dart
  /// 设置音频资源
  ///
  /// [source] 音频源
  /// [timeout] 初始化超时，默认 3 秒 (匹配本次需求)；传 null 则不加超时 (旧行为)
  ///
  /// 当传入 UrlSource 时，这一步是**唯一会因网络不好卡住的步骤**
  /// (DNS解析 + TCP握手 + TLS握手 + HTTP响应头等待)
  Future<void> setSource(
    Source source, {
    Duration? timeout = const Duration(seconds: 3),
  }) async {
    _checkInitialized();

    final String? srcIdentity = _extractSourceIdentity(source);
    final String? pid = playerId;

    try {
      final Future<void> op = _audioPlayer.setSource(source);
      if (timeout != null) {
        await op.timeout(timeout);
      } else {
        await op;
      }
    } on TimeoutException catch (e, s) {
      // 超时 → 上报 initTimeout 错误
      AudioErrorMonitor.instance.reportError(
        businessKey: businessKey,
        type: AudioErrorType.initTimeout,
        error: e,
        stackTrace: s,
        audioSource: srcIdentity,
        playerId: pid,
        initTimeoutUsed: timeout,
      );
      rethrow; // 让上层知道失败了，立即 return 不往下走
    } catch (e, s) {
      // 非超时异常 → 上报 playException
      AudioErrorMonitor.instance.reportError(
        businessKey: businessKey,
        type: AudioErrorType.playException,
        error: e,
        stackTrace: s,
        audioSource: srcIdentity,
        playerId: pid,
      );
      rethrow;
    }
  }
```

### 4.4 play() 方法改造 — 对隐式 setSource 做同样的超时保护

```dart
  Future<void> play({
    required Source source,
    double? volume,
    double? balance,
    double? playbackRate,
    Duration? position,
    AudioContext? ctx,
    PlayerMode? mode,
    Duration? timeout = const Duration(seconds: 3), // 新增：初始化总超时
  }) async {
    _checkInitialized();

    if (balance != null) {
      await setBalance(balance);
    }
    if (playbackRate != null) {
      await setPlaybackRate(playbackRate);
    }

    final String? srcIdentity = _extractSourceIdentity(source);
    final String? pid = playerId;

    try {
      final Future<void> op = _audioPlayer.play(
        source,
        volume: volume,
        balance: balance,
        position: position,
        ctx: ctx,
        mode: mode,
      );
      if (timeout != null) {
        await op.timeout(timeout);
      } else {
        await op;
      }
    } on TimeoutException catch (e, s) {
      AudioErrorMonitor.instance.reportError(
        businessKey: businessKey,
        type: AudioErrorType.initTimeout,
        error: e,
        stackTrace: s,
        audioSource: srcIdentity,
        playerId: pid,
        initTimeoutUsed: timeout,
      );
      // 原有 reset 逻辑保留
      try {
        if (_audioPlayer.state != PlayerState.disposed) {
          await _audioPlayer.stop();
          await setAudioContext(audioContext: ctx);
        }
      } catch (_) {}
      rethrow;
    } catch (e, s) {
      print('播放时出错: $e');
      AudioErrorMonitor.instance.reportError(
        businessKey: businessKey,
        type: AudioErrorType.playException,
        error: e,
        stackTrace: s,
        audioSource: srcIdentity,
        playerId: pid,
      );
      try {
        if (_audioPlayer.state != PlayerState.disposed) {
          await _audioPlayer.stop();
          await setAudioContext(audioContext: ctx);
        }
      } catch (resetError) {
        print('重置音频系统时出错: $resetError');
      }
      rethrow;
    }
  }
```

### 4.5 setAudioContext / dispose 等非核心方法 — 异常时静默上报

这些方法基本不卡，所以不加 .timeout()，只在 catch 时上报 `audioContextError` / `disposeError`，便于全局埋点观察。**不 rethrow**，避免影响主流程 (这些方法一般是 try 里的铺垫步骤，失败不应阻塞业务)。

```dart
  // setAudioContext 改造示例：
  Future<void> setAudioContext({AudioContext? audioContext}) async {
    _checkInitialized();
    try {
      await _audioPlayer.setAudioContext(audioContext ?? AudioContext(...));
    } catch (e, s) {
      AudioErrorMonitor.instance.reportError(
        businessKey: businessKey,
        type: AudioErrorType.audioContextError,
        error: e,
        stackTrace: s,
        playerId: playerId,
      );
      rethrow; // setAudioContext 失败很严重，选择 rethrow 让上层知道
    }
  }

  // dispose 改造示例：
  Future<void> dispose() async {
    if (_isInitialized) {
      try {
        await stop();
        await _audioPlayer.dispose();
      } catch (e, s) {
        print('dispose error: $e');
        AudioErrorMonitor.instance.reportError(
          businessKey: businessKey,
          type: AudioErrorType.disposeError,
          error: e,
          stackTrace: s,
          playerId: playerId,
        );
      } finally {
        _isInitialized = false;
      }
    }
  }
```

### 4.6 playFileOrNetSync 改造 — 同样的 3 秒初始化超时包在 play() 里

当前 `playFileOrNetSync` 里的 play()、getDuration() 都不加单独超时。因为 AudioPlayerEx.play() 已经默认带 3 秒超时了，playFileOrNetSync 调用 AudioPlayerEx.play() 时会自动复用。

注意：getDuration 那一步如果在 setSource 已经成功的前提下，纯内存读取不会卡。如果担心极端情况，可以给 getDuration 也加 500ms 超时 (非网络相关，一般不用)。

---

## 五、SinglePlay 改造方案

### 5.1 核心原则

SinglePlay 的模式是"**每次播放都 new AudioPlayerEx，播完即 dispose**"，所以 businessKey 每次 new 的时候传入，正好对应"本次播放属于哪个业务"。符合"businessKey 不可变、不覆盖"的要求。

### 5.2 所有对外静态方法加 `businessKey` 参数 (透传用)

每个静态方法 (playAsset / playNetwork / playFile / playBytes / playFileOrNet / play) 都需要加一个可选参数 `String? businessKey`，最终透传给 `AudioPlayerEx(businessKey: businessKey)`。

示例 (playNetwork)：

```dart
  /// 播放网络音频 同步 播放完成之后结束方法
  ///
  /// [businessKey] 业务标识，用于 AudioErrorMonitor 按 key 分发错误事件
  static Future<void> playNetwork({
    required String url,
    double? volume,
    double? balance,
    double? playbackRate,
    Duration? position,
    AudioContext? ctx,
    PlayerMode? mode,
    bool isMain = true,
    String? businessKey, // 新增
    Duration initTimeout = const Duration(seconds: 3), // 新增：初始化超时，默认 3 秒
  }) async {
    try {
      await play(
        source: UrlSource(url),
        volume: volume,
        balance: balance,
        playbackRate: playbackRate,
        position: position,
        ctx: ctx,
        mode: mode,
        isMain: isMain,
        isRethrow: true,
        businessKey: businessKey,   // ← 透传
        initTimeout: initTimeout,   // ← 透传
      );
    } catch (e) {
      print(e);
      // 注意：play() 内部已经通过 reportError 上报了，这里不需要再报，
      // 否则同一个错误会报两次
    }
  }
```

### 5.3 SinglePlay.play() 核心改造 (single_play.dart L215)

```dart
  static Future<void> play({
    required Source source,
    double? volume,
    double? balance,
    double? playbackRate,
    Duration? position,
    AudioContext? ctx,
    PlayerMode? mode,
    String? playerId,
    bool isRethrow = false,
    bool isMain = true,
    String prefix = 'assets/',
    String? businessKey,                                  // 新增：透传给 AudioPlayerEx 构造
    Duration initTimeout = const Duration(seconds: 3),    // 新增：初始化 (setSource+play) 总超时
    Duration? completeTimeout,                            // 保留：播放完成等待超时，不传则按 时长/倍速+1s
  }) async {
    // ------------------------------------------------------------
    // Step 1: 实例化 AudioPlayerEx，businessKey 一次性传入 (不可变)
    // ------------------------------------------------------------
    final audioPlayer = AudioPlayerEx(
      playerId: playerId,
      prefix: prefix,
      businessKey: businessKey, // ← 构造函数一次传入，后续所有上报自动带这个 key
    );
    final String? srcIdentity = source is UrlSource ? source.url :
                                source is DeviceFileSource ? source.path : null;

    final Completer<void> completer = Completer<void>();
    StreamSubscription? subscription;
    StreamSubscription? stateSubscription;

    try {
      // ------------------------------------------------------------
      // Step 2: setAudioContext (本地操作，不卡，不加超时但包 guard)
      // ------------------------------------------------------------
      try {
        if (isMain) {
          await audioPlayer.setAudioContext();
        } else {
          await audioPlayer.setAudioContext(audioContext: AudioContext(
            android: AudioContextAndroid(...),
            iOS: AudioContextIOS(...),
          ));
        }
      } catch (_) {
        // setAudioContext 失败内部已经 reportError 了，这里只需要终止流程
        if (isRethrow) rethrow;
        return;
      }

      // 监听播放完成 & 状态变化 (跟原来一样，不用改)
      subscription = audioPlayer.onPlayerComplete.listen((_) {
        if (!completer.isCompleted) completer.complete();
      });
      stateSubscription = audioPlayer.onPlayerStateChanged.listen((state) {
        if ((state != PlayerState.playing) && !completer.isCompleted) {
          completer.complete();
        }
      }, onError: (_) {
        if (!completer.isCompleted) completer.complete();
      });

      // ------------------------------------------------------------
      // Step 3: setSource — 已由 AudioPlayerEx.setSource 内部加 3 秒超时
      // 超时时内部会自动 reportError + rethrow
      // ------------------------------------------------------------
      try {
        await audioPlayer.setSource(source, timeout: initTimeout);
      } catch (e) {
        // 超时或异常 → reportError 已经发过了，这里立即 return 不往下走
        if (!completer.isCompleted) completer.complete();
        if (isRethrow) rethrow;
        return;
      }

      // ------------------------------------------------------------
      // Step 4: getDuration — 纯内存读取，不卡，无超时
      // ------------------------------------------------------------
      final baseDuration = await audioPlayer.getDuration();
      if (baseDuration == null || baseDuration == Duration.zero) {
        completer.complete();
        subscription.cancel();
        stateSubscription.cancel();
        audioPlayer.dispose();
        return;
      }

      final rate = playbackRate ?? 1.0;
      final scaledMicros = (baseDuration.inMicroseconds / rate).round();
      final duration = Duration(microseconds: scaledMicros);
      final effectiveCompleteTimeout = completeTimeout ??
          (duration == Duration.zero
              ? const Duration(seconds: 3)
              : duration + const Duration(seconds: 1));

      // ------------------------------------------------------------
      // Step 5: play() — 已由 AudioPlayerEx.play 内部加 3 秒超时
      // ------------------------------------------------------------
      try {
        await audioPlayer.play(
          source: source,
          volume: volume,
          balance: balance,
          playbackRate: playbackRate,
          position: position,
          ctx: ctx,
          mode: mode,
          timeout: initTimeout,
        );
      } catch (e) {
        // 超时或异常 → reportError 已发，终止流程
        if (!completer.isCompleted) completer.complete();
        if (isRethrow) rethrow;
        return;
      }

      // ------------------------------------------------------------
      // Step 6: 等待播放完成 (保留原有 completeTimeout 逻辑，
      // 不占 3 秒初始化超时配额)
      // ------------------------------------------------------------
      try {
        await completer.future.timeout(effectiveCompleteTimeout);
      } on TimeoutException catch (e, s) {
        print('播放超时或发生错误: $e');
        AudioErrorMonitor.instance.reportError(
          businessKey: businessKey,
          type: AudioErrorType.completeTimeout,
          error: e,
          stackTrace: s,
          audioSource: srcIdentity,
          playerId: audioPlayer.playerId,
        );
      }
    } catch (e, s) {
      print('AudioPlayer严重错误: $e');
      // 兜底：只要走到这里，之前没上报的都补报一次
      // 但注意不要跟上面已上报的重复 —— 通过类型区分，
      // 上面 TimeoutException / playException 已报，这里只报未知异常
      if (e is! TimeoutException) {
        AudioErrorMonitor.instance.reportError(
          businessKey: businessKey,
          type: AudioErrorType.playException,
          error: e,
          stackTrace: s,
          audioSource: srcIdentity,
          playerId: audioPlayer.playerId,
        );
      }
      try {
        await audioPlayer.dispose();
      } catch (_) {}
      if (!completer.isCompleted) completer.complete();
      if (isRethrow) rethrow;
    } finally {
      await subscription?.cancel();
      await stateSubscription?.cancel();
      try {
        await audioPlayer.dispose();
      } catch (e) {
        print('在finally块中释放资源时出错: $e');
      }
      print("单次播放完成");
    }
  }
```

**SinglePlay.play() 的核心超时策略总结**：

```
[3s initTimeout]  ←  setSource + play() 共用，两个步骤任何一步超时，
                     立即 reportError(initTimeout) + return，不再往下走
[duration/rate + 1s]  ←  等待 onPlayerComplete 的超时，与 initTimeout 独立，
                        不占 3 秒配额，超时 reportError(completeTimeout)
```

---

## 六、业务层接入示例

### 6.1 场景一：Page A 用 SinglePlay.playNetwork (单词朗读)

```dart
import 'package:audio_player_ex/audio_player_ex.dart';

class PageA extends StatefulWidget {
  @override
  State<PageA> createState() => _PageAState();
}

class _PageAState extends State<PageA> {
  static const _myKey = 'page_a_word_read';
  StreamSubscription<AudioErrorEvent>? _errSub;

  @override
  void initState() {
    super.initState();
    // 只监听本页面 key 的错误，其他页面 (如 page_b_sentence) 的错误一概不收
    _errSub = AudioErrorMonitor.instance.addListener(_myKey, (event) {
      switch (event.type) {
        case AudioErrorType.initTimeout:
          _toast('网络太差，单词音频加载失败，请重试');
          break;
        case AudioErrorType.completeTimeout:
          _toast('播放中断');
          break;
        case AudioErrorType.playException:
          _toast('播放失败: ${event.error}');
          break;
        default:
          break;
      }
    });
  }

  Future<void> _onTapWord(String wordUrl) async {
    // 每次调用都传 businessKey，SinglePlay 内部每次 new AudioPlayerEx
    // 正好对应"这次播放属于 page_a_word_read 业务"
    await SinglePlay.playNetwork(
      url: wordUrl,
      volume: 1.0,
      isMain: true,
      businessKey: _myKey,   // ← 关键：传业务 key
      initTimeout: const Duration(seconds: 3), // 默认就是 3 秒，不传也可以
    );
  }

  @override
  void dispose() {
    _errSub?.cancel(); // 必须取消！
    super.dispose();
  }
}
```

### 6.2 场景二：Page B 直接用 AudioPlayerEx (长音频播放器)

```dart
class PageB extends StatefulWidget {
  @override
  State<PageB> createState() => _PageBState();
}

class _PageBState extends State<PageB> {
  static const _myKey = 'page_b_long_player';
  late AudioPlayerEx _player;
  StreamSubscription<AudioErrorEvent>? _errSub;

  @override
  void initState() {
    super.initState();
    // 构造时一次性传入 businessKey，整个实例生命周期都带这个 key
    _player = AudioPlayerEx(businessKey: _myKey);

    _errSub = AudioErrorMonitor.instance.addListener(_myKey, (event) {
      _showSnackbar('音频播放失败 (${event.type.name})');
    });
  }

  Future<void> _playLongAudio(String url) async {
    // 不用再传 businessKey！实例已经带了
    try {
      await _player.setSource(UrlSource(url)); // 内部自动 3 秒超时
      await _player.resume();
    } catch (e) {
      // 一般不用额外 try-catch，
      // 因为监听器已经收到 initTimeout / playException 事件了
      // 这里只是需要做业务回滚才加
    }
  }

  @override
  void dispose() {
    _errSub?.cancel();
    _player.dispose();
    super.dispose();
  }
}
```

### 6.3 场景三：全局埋点 (可选，App 启动时 init 一次)

```dart
class AppBootstrap {
  static StreamSubscription<AudioErrorEvent>? _globalAudioSub;

  static void initGlobalErrorTracker() {
    _globalAudioSub = AudioErrorMonitor.instance.addGlobalListener((event) {
      // 所有页面所有 key 的错误都会到这里，用于统一埋点 / Sentry 上报
      Sentry.captureException(
        event.error,
        stackTrace: event.stackTrace,
        hint: Hint.withMap({
          'businessKey': event.businessKey,
          'audioSource': event.audioSource,
          'playerId': event.playerId,
          'errorType': event.type.name,
        }),
      );
    });
  }
}
```

---

## 七、文件改动清单

| 路径 | 动作 | 核心改动 |
|---|---|---|
| **新建** `lib/src/audio_error_monitor.dart` | 新建文件 | 放 `AudioErrorType` 枚举 + `AudioErrorEvent` 类 + `AudioErrorMonitor` 单例 |
| `lib/audio_player_ex.dart` | 修改 | 新增一行: `export 'src/audio_error_monitor.dart';` |
| `lib/src/audio_play_ex.dart` L9-L26 | 修改构造函数 | 新增 `final String? businessKey;` 字段，构造参数新增 |
| `lib/src/audio_play_ex.dart` L59-L62 | 修改 setSource | 新增 `Duration? timeout = const Duration(seconds: 3)` 参数，包 `.timeout()` + `reportError` + `rethrow` |
| `lib/src/audio_play_ex.dart` L72-L116 | 修改 play | 新增 `Duration? timeout = const Duration(seconds: 3)` 参数，包 `.timeout()` + `reportError` |
| `lib/src/audio_play_ex.dart` L37-L54 | 修改 setAudioContext | catch 时 `reportError(audioContextError)` |
| `lib/src/audio_play_ex.dart` L585-L596 | 修改 dispose | catch 时 `reportError(disposeError)` |
| `lib/src/audio_play_ex.dart` 任意位置 | 新增私有方法 | `String? _extractSourceIdentity(Source source)` |
| `lib/src/single_play.dart` L54-L79 | 修改 playNetwork | 新增 `String? businessKey`, `Duration initTimeout` 参数，透传给 play() |
| `lib/src/single_play.dart` L21-L43 | 修改 playAsset | 同上，加参数透传 |
| `lib/src/single_play.dart` L91-L113 | 修改 playFile | 同上，加参数透传 |
| `lib/src/single_play.dart` L124-L144 | 修改 playBytes | 同上，加参数透传 |
| `lib/src/single_play.dart` L156-L212 | 修改 playFileOrNet | 同上，加参数透传 |
| `lib/src/single_play.dart` L215-L342 | 修改 play (核心) | 1. 实例化 AudioPlayerEx 时传 businessKey 到构造<br>2. setSource / play 调用时传 initTimeout 进去，catch 后立即 return 不往下走<br>3. completeTimeout 处 reportError(completeTimeout)<br>4. 最外层兜底 catch 只补报非 TimeoutException 的未知异常，避免重复上报 |

---

## 八、关键约束 & 注意事项

### 8.1 重复上报防控

错误可以经过多个 catch 层 (AudioPlayerEx.play → SinglePlay.play 外层 catch)，要避免重复 reportError。规则：

- **谁第一个 catch 谁负责上报**，内层上报后外层只做资源清理不做二次上报
- 判断依据：TimeoutException 内层一定已上报 initTimeout，外层不报；非 TimeoutException 的兜底 catch 可以补报一次 (只打 playException)

### 8.2 业务 key 规范建议

为了避免字符串拼写错误，建议业务项目内单独维护一个强类型常量类 (放在业务工程里，不放在插件里，插件层只接收任意字符串)：

```dart
// business 工程内
class AudioBusinessKeys {
  static const String pageAWordRead = 'page_a_word_read';
  static const String pageBLongPlayer = 'page_b_long_player';
  static const String pageCSentence = 'page_c_sentence_play';
}
```

### 8.3 3 秒超时的适用范围

3 秒是"网络资源从无到有建立连接"的上限，针对的是以下 Source：
- ✅ UrlSource (网络资源，核心场景)
- ✅ DeviceFileSource (本地文件，一般 3 秒内完成，理论上不卡)
- ❌ AssetSource / BytesSource (纯内存，其实不需要超时，即使走了超时分支 3 秒内一定完成)

如需给 AssetSource 跳过超时，可在 setSource 里判断 source is UrlSource 才加 timeout，其他 source 传 null。用户确认不用，暂统一 3 秒。

### 8.4 非阻塞保证

AudioErrorMonitor 的 `reportError()` 内部执行顺序：
1. 创建 AudioErrorEvent 对象 (同步，极快)
2. 赋值 _lastError (同步，极快)
3. `_controller.add(event)` (同步放入 Stream 队列，不等待监听者执行)
4. 立即返回

所有监听者的 `onError` 回调在后续 microtask 中异步执行，**不会阻塞当前播放流程**。满足用户"非阻塞操作、严禁阻塞主线程"的要求。

---

## 九、测试验证 Checklist

编码完成后按以下 checklist 验证：

| # | 验证项 | 方法 | 预期结果 |
|---|---|---|---|
| 1 | 弱网下 3 秒内能返回 | 用 Charles / Network Link Conditioner 设置 100% 丢包或超大延迟，调用 SinglePlay.playNetwork | 恰好 ~3 秒时方法 return，不卡死；同时 addListener(key) 收到一条 type=initTimeout 的事件 |
| 2 | 正确页面收到事件，错误不串 | A页面监听 keyA、B页面监听 keyB，播放时传 keyA | B页面的 onError 回调不触发；只 A页面收到 |
| 3 | 正常网络下不误触超时 | 良好 WiFi 下连续播 20 条网络音频 | 无一条触发 initTimeout；全部正常播完 |
| 4 | addListener cancel 后不再回调 | Page A dispose cancel sub 后，继续用 keyA 播放其他音频 | 已 dispose 的页面 onError 不触发、无 setState 报错 |
| 5 | 全局监听能收全部 | addGlobalListener 注册后，播放 keyA、keyB 各一条 | 两条都收到，businessKey 分别正确 |
| 6 | 非 UrlSource 正常无影响 | playAsset / playBytes / playFromFile | 无报错，正常播放，不触发 initTimeout |
| 7 | dispose / setAudioContext 错误被静默上报 | 故意 dispose 两次 / 传非法 AudioContext | 不 crash，全局监听能收到 disposeError / audioContextError |
| 8 | 压力测试 300+ 轮循环稳定 | 写个 for 循环调用 300 次 SinglePlay.playNetwork (弱网 + 好网混合) | 无内存泄漏 (Stream 订阅全部正常 cancel)、无卡死、无 OOM |

---

> End of Spec — 按此文档编码实现即可，无需再做设计决策。
