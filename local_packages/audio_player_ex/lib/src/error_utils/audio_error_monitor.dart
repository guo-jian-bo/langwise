import 'dart:async';

import 'error_utils.dart';

/// 音频播放错误监听器 (单例 + 广播 Stream)
///
/// ============================================================
/// 作用
/// ============================================================
/// 统一收集 AudioPlayerEx / SinglePlay 内部发生的所有超时与异常，
/// 通过 broadcast Stream 分发给业务层。
///
/// 核心能力：
///   1. 按 businessKey 精准分发：A 页面监听 keyA，不会收到 B 页面 keyB 的错误
///   2. 全局监听：addGlobalListener 可收所有 key 的错误，用于统一埋点 / Sentry 上报
///   3. 非阻塞：reportError 只向 Stream 队列里塞事件，不会等待业务回调执行，
///      绝不阻塞播放主流程
///
///
/// ============================================================
/// 业务层使用方式 — Page A 只监听自己业务的错误
/// ============================================================
/// ```dart
/// class _PageAState extends State<PageA> {
///   static const _myKey = 'page_a_word_read';
///   StreamSubscription<AudioErrorEvent>? _errSub;
///
///   @override
///   void initState() {
///     super.initState();
///     // 只监听 _myKey 对应的错误，其他页面的错误一概不收
///     _errSub = AudioErrorMonitor.instance.addListener(_myKey, (event) {
///       switch (event.type) {
///         case AudioErrorType.initTimeout:
///           _toast('网络太慢，音频加载失败，请稍后再试');
///           break;
///         case AudioErrorType.playException:
///           _toast('播放失败: ${event.error}');
///           break;
///         default:
///           break;
///       }
///     });
///   }
///
///   @override
///   void dispose() {
///     // 必须 cancel！否则：
///     // 1. 已销毁页面执行 setState 抛异常
///     // 2. 回调闭包持有上下文导致内存泄漏
///     _errSub?.cancel();
///     super.dispose();
///   }
/// }
/// ```
///
///
/// ============================================================
/// 业务层使用方式 — 全局埋点 / 崩溃上报 (可选)
/// ============================================================
/// ```dart
/// class AppBootstrap {
///   static StreamSubscription<AudioErrorEvent>? _globalSub;
///
///   static void init() {
///     // 收所有业务 key 的错误，统一上报到 Sentry / 友盟 / 自研埋点平台
///     _globalSub = AudioErrorMonitor.instance.addGlobalListener((event) {
///       Sentry.captureException(
///         event.error,
///         stackTrace: event.stackTrace,
///         hint: Hint.withMap({
///           'businessKey': event.businessKey,
///           'audioSource': event.audioSource,
///           'errorType': event.type.name,
///         }),
///       );
///     });
///   }
/// }
/// ```
///
///
/// ============================================================
/// 内部使用 (播放器内部调用，业务层不要直接调用)
/// ============================================================
/// ```dart
/// try {
///   await _audioPlayer.setSource(source).timeout(const Duration(seconds: 3));
/// } on TimeoutException catch (e, s) {
///   AudioErrorMonitor.instance.reportError(
///     businessKey: this.businessKey,
///     type: AudioErrorType.initTimeout,
///     error: e,
///     stackTrace: s,
///     audioSource: url,
///     playerId: playerId,
///     initTimeoutUsed: const Duration(seconds: 3),
///   );
///   rethrow;
/// }
/// ```
class AudioErrorMonitor {
  // ============================================================
  // 单例实现
  // ============================================================

  /// 单例实例 (私有构造，通过 instance / factory 获取)
  static final AudioErrorMonitor _instance = AudioErrorMonitor._internal();

  /// factory 构造，返回同一个单例实例
  factory AudioErrorMonitor() => _instance;

  /// 单例便捷 getter，业务层推荐写法：AudioErrorMonitor.instance.addListener(...)
  static AudioErrorMonitor get instance => _instance;

  /// 私有命名构造函数，禁止外部 new AudioErrorMonitor._internal()
  AudioErrorMonitor._internal();

  // ============================================================
  // 内部广播 Stream
  // ============================================================

  /// 错误事件 broadcast StreamController：
  ///   - 支持多订阅者 (A/B 页面同时 listen 不会互相冲突)
  ///   - 订阅者 cancel 后自动忽略，无需手动从列表移除
  ///   - 不会因某个订阅者回调抛异常影响其他订阅者 (各自 Zone 独立)
  final StreamController<AudioErrorEvent> _errorController =
      StreamController<AudioErrorEvent>.broadcast();

  /// 成功事件 broadcast StreamController —— 与 [_errorController] 并列，双轨并行
  ///
  /// 与错误 Stream 完全对称的设计：
  ///   - addSuccessListener(key) → where 精准按 businessKey 过滤
  ///   - addGlobalSuccessListener → 无过滤，收所有业务 key 的成功
  ///   - reportSuccess → 入队立即返回，非阻塞
  final StreamController<AudioPlaySuccessEvent> _successController =
      StreamController<AudioPlaySuccessEvent>.broadcast();

  /// 最近一次发生的错误事件
  ///
  /// 用途：
  ///   - UI 上"重试上一次失败的播放"：直接读 lastError.audioSource 重放
  ///   - 调试面板显示最近一条错误
  ///
  /// 注意：只保留最近一条，老错误会被覆盖；App 刚启动还没报错时为 null。
  AudioErrorEvent? _lastError;

  /// 最近一次错误事件的只读 getter
  AudioErrorEvent? get lastError => _lastError;

  /// 最近一次成功事件缓存 (与 lastError 对称)
  ///
  /// 用途：调试面板 / 业务层手动查询"上次成功是什么时候、哪条音频"。
  AudioPlaySuccessEvent? _lastSuccess;

  /// 最近一次成功事件的只读 getter
  AudioPlaySuccessEvent? get lastSuccess => _lastSuccess;

  // ============================================================
  // 对外监听 API
  // ============================================================

  /// 监听指定业务 key 的错误事件
  ///
  /// [businessKey] 必须与 AudioPlayerEx 构造函数传入的 key 完全一致
  /// (区分大小写，String 全匹配)。
  ///
  /// 返回 [StreamSubscription]，页面 dispose / 组件 onClose 时务必 cancel，
  /// 否则会出现：
  ///   1. 已销毁页面执行 setState 抛 "setState() called after dispose()" 异常
  ///   2. 回调闭包持有 BuildContext 等对象，造成内存泄漏
  ///     (注：broadcast Stream 本身不会因订阅者未 cancel 而阻止 GC，
  ///      但回调闭包仍会在后续事件到达时被执行)
  ///
  /// [onError] 回调内可以做任何业务操作 (toast、setState、埋点等)，
  /// 回调执行是异步的，不阻塞 reportError 的调用方。
  StreamSubscription<AudioErrorEvent> addListener(
    /// 业务标识，必须与 AudioPlayerEx 构造函数传入的 key 完全匹配
    String businessKey,

    /// 错误回调，参数为完整的 [AudioErrorEvent]
    void Function(AudioErrorEvent event) onError,
  ) {
    // Stream.where 做精准过滤：不匹配 businessKey 的事件在源头上被丢弃，
    // 不会进入 onError，实现"A/B页面错误互不干扰"的需求
    return _errorController.stream
        .where((event) => event.businessKey == businessKey)
        .listen(onError);
  }

  /// 监听全部业务 key 的错误事件
  ///
  /// 用于全局场景：
  ///   - 统一埋点上报 (Sentry / 友盟 / 自研平台)
  ///   - 调试阶段输出所有音频错误到 log
  ///   - 全局错误统计看板
  ///
  /// 同样返回 [StreamSubscription]，App 生命周期内一般不需 cancel，
  /// 仅在热重载 / 测试 teardown 等特殊场景才需要 cancel。
  StreamSubscription<AudioErrorEvent> addGlobalListener(
    /// 所有错误的统一回调入口
    void Function(AudioErrorEvent event) onError,
  ) {
    // 无 where 过滤，所有 key 的事件都原样进入 onError
    return _errorController.stream.listen(onError);
  }

  // ============================================================
  // 新增：成功事件监听 API —— 与 addListener / addGlobalListener 对称
  // ============================================================

  /// 监听指定业务 key 的**成功**事件
  ///
  /// 用法与 [addListener] 完全对应，一个收错误，一个收成功。
  ///
  /// 业务层最常用对称写法：
  /// ```dart
  /// // initState:
  /// _errSub = AudioErrorMonitor.instance.addListener(_k, _onErr);
  /// _okSub  = AudioErrorMonitor.instance.addSuccessListener(_k, _onOk);
  /// // dispose:
  /// _errSub?.cancel();
  /// _okSub?.cancel();
  /// ```
  ///
  /// 返回 [StreamSubscription]，dispose 时务必 cancel，
  /// 原因与 [addListener] 相同：
  ///   - 已销毁页面执行 setState 抛 "setState() called after dispose()"
  ///   - 回调闭包持有 BuildContext 等对象造成内存泄漏
  StreamSubscription<AudioPlaySuccessEvent> addSuccessListener(
    /// 业务标识，必须与 AudioPlayerEx 构造函数传入的 key 完全匹配
    String businessKey,

    /// 成功回调，参数为完整的 [AudioPlaySuccessEvent]
    void Function(AudioPlaySuccessEvent event) onSuccess,
  ) {
    // Stream.where 做精准过滤：不匹配 businessKey 的成功事件不会进入回调
    return _successController.stream
        .where((event) => event.businessKey == businessKey)
        .listen(onSuccess);
  }

  /// 监听**所有**业务 key 的成功事件 (全局埋点 / 调试用)
  ///
  /// 对应 [addGlobalListener] 的成功版本：不做 where 过滤，
  /// 任何业务 key 的成功事件都进入回调。
  ///
  /// 典型用途：
  ///   - 全局埋点：统计所有音频的 initSuccess / playComplete 次数
  ///   - 调试面板：实时显示所有音频播放成功流水 log
  StreamSubscription<AudioPlaySuccessEvent> addGlobalSuccessListener(
    /// 所有成功事件的统一回调入口
    void Function(AudioPlaySuccessEvent event) onSuccess,
  ) {
    // 无 where 过滤，直接 listen 全部成功事件
    return _successController.stream.listen(onSuccess);
  }

  // ============================================================
  // 对内上报 API (播放器内部 catch 时调用，业务层不要用)
  // ============================================================

  /// 上报一条错误事件
  ///
  /// 执行步骤：
  ///   1. 封装 [AudioErrorEvent] 对象
  ///   2. 写入 [_lastError] (最近一次错误缓存)
  ///   3. 调用 _errorController.add() 把事件放入 broadcast Stream 队列
  ///   4. 立即返回 —— 不等任何订阅者的 onError 回调执行完
  ///
  /// 非阻塞保证：
  ///   StreamController.add() 是同步入队操作，极快 (纳秒级)，
  ///   真正执行订阅者的 onError 回调在后续 microtask 中异步进行，
  ///   所以 reportError 的调用方 (播放器内部) 绝不会被业务回调阻塞，
  ///   满足"非阻塞操作、严禁阻塞主线程"的要求。
  ///
  /// 异常隔离：
  ///   即使某个订阅者的 onError 回调里 throw 了，
  ///   也只会影响该订阅者自己的 Zone，不会向上冒泡到 reportError 的调用方，
  ///   更不会影响其他订阅者收到事件。
  void reportError({
    /// 业务标识，强烈建议必传 (与 AudioPlayerEx 构造一致)；
    /// 传 null 时内部自动降级为 '_default'，此时 addListener('具体key') 匹配不到
    String? businessKey,

    /// 错误类型枚举 (必填)
    required AudioErrorType type,

    /// catch 到的原始错误对象 (必填)
    required Object error,

    /// 资源类型枚举 (可选但强烈推荐填，url/deviceFile/asset/bytes 之一)
    AudioSourceType? sourceType,

    /// 资源可读描述 (可选但推荐填)：
    ///   UrlSource -> url，DeviceFileSource -> path，AssetSource -> 'asset:xxx'，
    ///   BytesSource -> 'bytes:128KB'，未知 Source 为 null
    String? audioSource,

    /// catch 时的 stackTrace (可选但推荐填)
    StackTrace? stackTrace,

    /// 播放器 playerId (可选)
    String? playerId,

    /// 本次使用的初始化超时阈值 (仅 initTimeout / completeTimeout 需要填)
    Duration? initTimeoutUsed,
  }) {
    // Step 1: 构造完整事件对象；businessKey 为 null 时降级占位符
    final event = AudioErrorEvent(
      businessKey: businessKey ?? '_default',
      type: type,
      error: error,
      sourceType: sourceType,
      audioSource: audioSource,
      stackTrace: stackTrace,
      playerId: playerId,
      initTimeoutUsed: initTimeoutUsed,
    );

    // Step 2: 缓存最近一次错误
    _lastError = event;

    // Step 3: 入队 broadcast Stream；如果 Controller 已关闭 (close 被调用过)
    // 则静默丢弃，不影响调用方 (close 只在 App 退出 / 热重载清理时发生)
    if (!_errorController.isClosed) {
      _errorController.add(event);
    }
    // Step 4: 立即返回，不等待订阅者回调 —— 非阻塞保证
  }

  // ============================================================
  // 新增：成功事件上报 API (播放器内部调用，业务层不要直接用)
  // ============================================================

  /// 上报一条成功事件
  ///
  /// 播放器内部走完某个成功里程碑后调用：
  ///   - [AudioPlaySuccessType.initSuccess]  ：setSource + getDuration + play 三步均成功
  ///   - [AudioPlaySuccessType.playComplete] ：整段 onPlayerComplete 自然播完
  ///
  /// 执行步骤与 reportError 对称：
  ///   1. 封装 [AudioPlaySuccessEvent]
  ///   2. 写入 [_lastSuccess] 缓存 (最近一次成功)
  ///   3. 调用 _successController.add() 入队
  ///   4. 立即返回 —— 非阻塞
  ///
  /// 非阻塞保证 (与 reportError 完全一致)：
  ///   StreamController.add() 纳秒级返回，订阅者的 onSuccess 回调在后续
  ///   microtask 中异步执行，绝不会阻塞播放器主流程。
  void reportSuccess({
    /// 业务标识，强烈建议必传 (与 AudioPlayerEx 构造一致)；
    /// 传 null 降级为 '_default'，addSuccessListener('具体key') 将匹配不到。
    String? businessKey,

    /// 成功里程碑类型 (必填)
    required AudioPlaySuccessType type,

    /// 资源类型枚举 (可选但强烈推荐填)
    AudioSourceType? sourceType,

    /// 资源可读描述 (可选但推荐填)：
    ///   URL / 文件路径 / 'asset:xxx' / 'bytes:128KB'
    String? audioSource,

    /// 播放器 playerId (可选)
    String? playerId,

    /// 音频总时长 (initSuccess / playComplete 填写，其他情况 null)
    Duration? duration,

    /// 本次使用的倍速 playbackRate
    double? playbackRate,
  }) {
    // Step 1: 构造成功事件
    final event = AudioPlaySuccessEvent(
      businessKey: businessKey ?? '_default',
      type: type,
      sourceType: sourceType,
      audioSource: audioSource,
      playerId: playerId,
      duration: duration,
      playbackRate: playbackRate,
    );

    // Step 2: 缓存最近一次成功
    _lastSuccess = event;

    // Step 3: 入队 broadcast Stream；Controller 已关闭则静默丢弃
    if (!_successController.isClosed) {
      _successController.add(event);
    }
    // Step 4: 立即返回，不等待订阅者回调 —— 非阻塞保证
  }

  // ============================================================
  // 生命周期 (一般不需要调用)
  // ============================================================

  /// 关闭内部所有 Stream Controller
  ///
  /// 正常场景下**不需要调用**，因为 AudioErrorMonitor 是单例，
  /// 生命周期与 App 进程一致，没有关闭的必要。
  ///
  /// 适用场景：
  ///   - 单元测试 teardown：防止测试用例之间的 Stream 串扰
  ///   - 热重载前清理：极少数特殊热重载场景需要
  ///   - App 主动退出前的资源释放 (其实不做也无妨，系统会回收)
  ///
  /// 关闭顺序：错误 Stream → 成功 Stream，两者都 await 确保真正释放
  Future<void> close() async {
    // 先关错误 Stream，再关成功 Stream；顺序无业务语义但保持确定性
    await _errorController.close();
    await _successController.close();
  }
}
