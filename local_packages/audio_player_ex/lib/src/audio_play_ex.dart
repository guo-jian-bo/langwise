import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';

import 'error_utils/error_utils.dart';

/// 音频播放器扩展类
///
/// 在 audioplayers 的 [AudioPlayer] 基础上，额外提供：
///   1. 网络资源 3 秒初始化超时保护 (弱网不卡死)
///   2. 按 businessKey 精准分发的错误事件 (A/B页面错误不串)
///   3. 更丰富的便捷播放方法 (playFromUrl / playFromAsset / playFromBytes / playFileOrNet 等)
///   4. 自动清理与恢复逻辑 (播放失败自动 stop + 重置上下文)
///
/// 使用方式：
/// ```dart
/// // 构造时一次性传入 businessKey，实例生命周期内不可变、不支持覆盖
/// final player = AudioPlayerEx(businessKey: 'page_a_word_read');
///
/// // 监听本业务 key 的错误 (其他页面错误不会进来)
/// final sub = AudioErrorMonitor.instance.addListener('page_a_word_read', (e) {
///   if (e.type == AudioErrorType.initTimeout) _toast('网络太差');
/// });
///
/// // 直接播放 —— 内部自动 3s 超时，弱网不卡死
/// await player.playFromUrl(url: 'https://xxx/a.mp3');
///
/// // dispose 时别忘取消订阅
/// sub.cancel();
/// player.dispose();
/// ```
class AudioPlayerEx {
  /// 底层 audioplayers 播放器实例
  late final AudioPlayer _audioPlayer;

  /// 是否已初始化 (用于 guard 调用，防止未初始化就执行操作)
  bool _isInitialized = false;

  /// 业务标识，构造函数一次性传入，final 不可变
  ///
  /// 用途：
  ///   - 内部 reportError 时自动作为 AudioErrorEvent.businessKey
  ///   - 配合 [AudioErrorMonitor.addListener(key)] 做精准错误分发
  ///
  /// 推荐必传；不传则降级为 '_default'，业务方 addListener 匹配不到。
  final String? businessKey;

  /// ============================================================
  /// 构造函数
  /// ============================================================

  /// 创建 AudioPlayerEx 实例
  ///
  /// [playerId] : 播放器唯一标识，可手动指定用于跨实例追踪；
  ///              不传则由 audioplayers 内部自动生成。
  /// [prefix]   : AudioCache 的资源前缀，默认 'assets/'，用于 AssetSource 加载。
  /// [businessKey] : 业务标识 (强烈推荐传)，按此 key 分发错误事件。
  AudioPlayerEx({
    String? playerId,
    String prefix = 'assets/',
    this.businessKey,
  }) {
    // 初始化全局 AudioCache，多个 AudioPlayerEx 实例共享
    AudioCache.instance =
        AudioCache(prefix: prefix, cacheId: "audio_play_ex_cache");

    // 创建底层播放器实例
    _audioPlayer = AudioPlayer(playerId: playerId);

    // 标记已初始化
    _isInitialized = true;

    // 确保 audioplayers 全局引擎初始化完成
    AudioPlayer.global.ensureInitialized();
  }

  /// ============================================================
  /// 内部工具方法
  /// ============================================================

  /// 初始化状态检查 Guard
  ///
  /// 在所有 public 异步方法开头调用，
  /// 若未初始化则直接抛 [StateError]，防止进入不一致状态。
  void _checkInitialized() {
    if (!_isInitialized) {
      throw StateError('AudioPlayerEx 未初始化');
    }
  }

  /// ============================================================
  /// 音频上下文 / AudioFocus
  /// ============================================================

  /// 初始化音频焦点和上下文配置
  ///
  /// [audioContext] 自定义音频上下文，传 null 则使用默认配置：
  ///   - Android: speakerphone 关闭 + stayAwake + Music Content + 独占 audioFocus
  ///   - iOS    : Playback 分类 + mixWithOthers 选项
  Future<void> setAudioContext({AudioContext? audioContext}) async {
    _checkInitialized();
    try {
      await _audioPlayer.setAudioContext(audioContext ??
          AudioContext(
            android: AudioContextAndroid(
              isSpeakerphoneOn: false,
              stayAwake: true,
              contentType: AndroidContentType.music,
              usageType: AndroidUsageType.media,
              audioFocus: AndroidAudioFocus.gain,
            ),
            iOS: AudioContextIOS(
              category: AVAudioSessionCategory.playback,
              options: {
                AVAudioSessionOptions.mixWithOthers,
              },
            ),
          ));
    } catch (e, s) {
      // setAudioContext 极少失败 (一般是系统资源冲突)，
      // 统一上报 audioContextError 给全局埋点用
      AudioErrorMonitor.instance.reportError(
        businessKey: businessKey,
        type: AudioErrorType.audioContextError,
        error: e,
        stackTrace: s,
        playerId: playerId,
      );
      // setAudioContext 属于基础性失败，应 rethrow 让上层知道
      rethrow;
    }
  }

  /// ============================================================
  /// 核心方法：设置源 + 播放
  /// ============================================================

  /// 设置音频源 (不自动播放，设置完后手动调用 resume)
  ///
  /// **⚠️ 本方法是网络资源播放时「最容易卡住的一步」**
  /// 对 UrlSource 而言：DNS解析 → TCP握手 → TLS握手 → HTTP GET → 等待响应头返回，
  /// 弱网下任何一步都可能无限 hang。因此这里必须加超时保护。
  ///
  /// [timeout] 初始化超时阈值：
  ///   - 默认 3 秒 (核心需求：网络播放整体不能卡 3s 以上)
  ///   - 传 null 则完全不加超时 (回到旧行为，只有明确需要时才用)
  ///
  /// 超时行为：
  ///   1. 立即通过 AudioErrorMonitor 上报一条 [AudioErrorType.initTimeout]
  ///   2. rethrow [TimeoutException] 让上层知道失败并立即 return，
  ///      不再往下走任何后续步骤 (getDuration / play / ...)
  Future<void> setSource(
    Source source, {
    Duration? timeout = const Duration(seconds: 3),
  }) async {
    _checkInitialized();

    // 提取：资源类型枚举 + 可读描述（Asset/Bytes 之前是 null，现在也补齐）
    final AudioSourceType? srcType = AudioSourceHelper.fromSource(source);
    final String? srcIdentity = AudioSourceHelper.describe(source);
    final String pid = playerId;

    try {
      final Future<void> op = _audioPlayer.setSource(source);
      if (timeout != null) {
        // 有超时阈值 -> 包 .timeout()，超过时间抛出 TimeoutException
        await op.timeout(timeout);
      } else {
        // 显式传 null -> 不加超时，保持旧行为
        await op;
      }
    } on TimeoutException catch (e, s) {
      // 触发超时：上报 initTimeout 事件，业务方 addListener 能精准收到
      AudioErrorMonitor.instance.reportError(
        businessKey: businessKey,
        type: AudioErrorType.initTimeout,
        sourceType: srcType,
        error: e,
        stackTrace: s,
        audioSource: srcIdentity,
        playerId: pid,
        initTimeoutUsed: timeout,
      );
      // 必须 rethrow：让上层 catch 后立即 return 终止流程
      // 不能"吞掉异常"否则上层会继续执行 getDuration/play 产生二次错误
      rethrow;
    } catch (e, s) {
      // 非超时异常 (URL非法、404、证书错误...) -> 统一 playException
      AudioErrorMonitor.instance.reportError(
        businessKey: businessKey,
        type: AudioErrorType.playException,
        sourceType: srcType,
        error: e,
        stackTrace: s,
        audioSource: srcIdentity,
        playerId: pid,
      );
      rethrow;
    }
  }

  /// 播放音频 (直接播放模式)
  ///
  /// 执行步骤：
  ///   1. 检查并应用 balance / playbackRate
  ///   2. 调用底层 _audioPlayer.play() —— 如果传入 source 且未 setSource，
  ///      内部会隐式触发 setSource，这也是另一个"可能卡住"的点，
  ///      因此本方法同样加 [timeout] 参数，默认 3 秒。
  ///   3. 异常时自动执行 stop + 重置上下文，然后 rethrow 给上层
  ///
  /// [timeout] : 初始化超时阈值，默认 3 秒；传 null 则不加超时。
  Future<void> play({
    required Source source,
    double? volume,
    double? balance,
    double? playbackRate,
    Duration? position,
    AudioContext? ctx,
    PlayerMode? mode,
    Duration? timeout = const Duration(seconds: 3),
  }) async {
    _checkInitialized();

    // Step 1: 设置音频平衡 (-1.0 左, 1.0 右)
    if (balance != null) {
      await setBalance(balance);
    }

    // Step 2: 设置播放速度 (0.5x ~ 2.0x)
    if (playbackRate != null) {
      await setPlaybackRate(playbackRate);
    }

    // 提取：资源类型枚举 + 可读描述（使用 AudioSourceHelper，Asset/Bytes 也补齐）
    final AudioSourceType? srcType = AudioSourceHelper.fromSource(source);
    final String? srcIdentity = AudioSourceHelper.describe(source);
    final String pid = playerId;

    // Step 3: 调用底层播放，包超时保护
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
      // 3 秒内没完成 setSource / 初始化播放缓冲
      AudioErrorMonitor.instance.reportError(
        businessKey: businessKey,
        type: AudioErrorType.initTimeout,
        sourceType: srcType,
        error: e,
        stackTrace: s,
        audioSource: srcIdentity,
        playerId: pid,
        initTimeoutUsed: timeout,
      );
      // 原有恢复逻辑：尝试 stop + 重置音频上下文，
      // 避免播放器停留在"半初始化"的异常状态
      try {
        if (_audioPlayer.state != PlayerState.disposed) {
          await _audioPlayer.stop();
          await setAudioContext(audioContext: ctx);
        }
      } catch (_) {
        // 恢复过程中的二次错误静默吞掉，不影响主错误
      }
      // 超时必须 rethrow，让上层知道失败了
      rethrow;
    } catch (e, s) {
      print('播放时出错: $e');
      // 非超时异常：404、解码器不支持、格式错误等
      AudioErrorMonitor.instance.reportError(
        businessKey: businessKey,
        type: AudioErrorType.playException,
        sourceType: srcType,
        error: e,
        stackTrace: s,
        audioSource: srcIdentity,
        playerId: pid,
      );
      // 原有恢复逻辑：stop + 重置上下文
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

  /// ============================================================
  /// 便捷播放方法：本地文件 / 网络URL / 资源 / Bytes
  /// ============================================================

  /// 从本地文件路径播放音频
  ///
  /// 会先检查文件是否存在、大小是否大于0，不满足立即抛异常
  /// (不走 timeout，因为 File.exists / File.length 都是本地 IO 极快)。
  Future<void> playFromFile({
    required String filePath,
    double? volume,
    double? balance,
    double? playbackRate,
    Duration? position,
    AudioContext? ctx,
    PlayerMode? mode,
  }) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) {
        throw Exception('音频文件不存在: $filePath');
      }
      final fileSize = await file.length();
      if (fileSize <= 0) {
        throw Exception('音频文件为空或损坏: $filePath');
      }
      final source = DeviceFileSource(filePath);
      await play(
        source: source,
        volume: volume,
        position: position,
        balance: balance,
        playbackRate: playbackRate,
        ctx: ctx,
        mode: mode,
      );
    } catch (e) {
      print('播放文件时出错: $e');
      // 注意：如果是 play() 内部已上报过的错误 (TimeoutException / PlatformException)，
      // 这里不要再二次 reportError，避免同一条错误报两次。
      // 但本方法开头的"文件不存在/空文件"在 play() 之前就 throw，
      // 需要在这里补报一次：
      if (e is Exception &&
          (e.toString().contains('不存在') || e.toString().contains('为空或损坏'))) {
        AudioErrorMonitor.instance.reportError(
          businessKey: businessKey,
          type: AudioErrorType.playException,
          sourceType: AudioSourceType.deviceFile,
          error: e,
          audioSource: filePath,
          playerId: playerId,
        );
      }
      rethrow;
    }
  }

  /// 从 URL 播放网络音频 (最常用入口之一)
  ///
  /// play() 内部已默认加 3s 超时，无需再包；
  /// 若想调更大/更小阈值，可先手动 setSource(timeout:xxx) 再 resume()。
  Future<void> playFromUrl({
    required String url,
    double? volume,
    double? balance,
    double? playbackRate,
    Duration? position,
    AudioContext? ctx,
    PlayerMode? mode,
  }) async {
    await play(
      source: UrlSource(url),
      volume: volume,
      balance: balance,
      playbackRate: playbackRate,
      position: position,
      ctx: ctx,
      mode: mode,
    );
  }

  /// 从 Flutter 资源 (Asset) 播放音频
  ///
  /// 本地资源加载极快，也会走 play() 的 3s 超时，
  /// 实际执行在毫秒级完成，不会触发超时边界。
  Future<void> playFromAsset({
    required String assetPath,
    double? volume,
    double? balance,
    double? playbackRate,
    Duration? position,
    AudioContext? ctx,
    PlayerMode? mode,
  }) async {
    await play(
      source: AssetSource(assetPath),
      volume: volume,
      balance: balance,
      playbackRate: playbackRate,
      position: position,
      ctx: ctx,
      mode: mode,
    );
  }

  /// 从内存字节 (Uint8List) 播放音频
  ///
  /// 纯内存操作，不会卡；同样复用 play() 的默认超时 (实际不会触发)。
  Future<void> playFromBytes({
    required Uint8List bytes,
    double? volume,
    double? balance,
    double? playbackRate,
    Duration? position,
    AudioContext? ctx,
    PlayerMode? mode,
  }) async {
    await play(
      source: BytesSource(bytes),
      volume: volume,
      balance: balance,
      playbackRate: playbackRate,
      position: position,
      ctx: ctx,
      mode: mode,
    );
  }

  /// ============================================================
  /// 音频片段播放 (裁剪预览)
  /// ============================================================

  /// 播放指定时间段的音频 (常用于"裁剪预览"场景)
  ///
  /// 逻辑：先从 [startTime] 开始播放，然后挂一个 Timer 在 [endTime - startTime]
  /// 后自动 stop，实现片段式预览。
  ///
  /// 注意：play() 调用内部已带 3s 超时，无需额外保护。
  Future<void> playSegment({
    required Source source,
    required Duration startTime,
    required Duration endTime,
    double? volume,
    double? balance,
    double? playbackRate,
    Duration? position,
    AudioContext? ctx,
    PlayerMode? mode,
  }) async {
    _checkInitialized();

    // 如果 start >= end 不合法，尝试用音频实际总时长作为 endTime
    if (startTime >= endTime) {
      final duration = await getDuration();
      if (duration != null) {
        endTime = duration;
      }
    }

    // Step 1: 播放 (自带 3s 超时)
    await play(
      source: source,
      volume: volume,
      balance: balance,
      playbackRate: playbackRate,
      position: startTime,
      ctx: ctx,
      mode: mode,
    );

    // Step 2: 注册 Timer 到时自动 stop —— 注意是局部异步操作，
    // 本方法不会等待 Timer 完成，而是在 play 成功后立即 return。
    final playDuration = endTime - startTime;
    Timer(playDuration, () async {
      await stop();
    });
  }

  /// ============================================================
  /// 本地优先 / 网络兜底 双源播放
  /// ============================================================

  /// 优先播放本地文件，文件不存在/失败则兜底播放网络 URL
  ///
  /// 行为：
  ///   - filePath 不为 null -> 尝试 playFromFile，成功直接 return，失败且 url 不为 null -> 兜底 playFromUrl
  ///   - filePath 为 null 且 url 不为 null -> 直接 playFromUrl
  ///   - 两者都为 null -> 直接 return 不做任何事
  ///
  /// 注意：playFromUrl 内部自动带 3s 超时，弱网不会卡死。
  Future<void> playFileOrNet({
    String? filePath,
    String? url,
    double? volume,
    double? balance,
    double? playbackRate,
    Duration? position,
    AudioContext? ctx,
    PlayerMode? mode,
  }) async {
    if (filePath == null && url == null) {
      return;
    }
    if (filePath != null) {
      try {
        await playFromFile(
          filePath: filePath,
          volume: volume,
          balance: balance,
          playbackRate: playbackRate,
          position: position,
          ctx: ctx,
          mode: mode,
        );
      } catch (e) {
        // 本地失败，有 url 则用网络兜底
        if (url != null) {
          await playFromUrl(
            url: url,
            volume: volume,
            balance: balance,
            playbackRate: playbackRate,
            position: position,
            ctx: ctx,
            mode: mode,
          );
        } else {
          // 无兜底 url -> 把本地错误重新抛出
          rethrow;
        }
      }
    } else if (url != null) {
      // 没有本地文件，直接走网络 (内部 3s 超时)
      await playFromUrl(
        url: url,
        volume: volume,
        balance: balance,
        playbackRate: playbackRate,
        position: position,
        ctx: ctx,
        mode: mode,
      );
    }
  }

  /// 本地优先 / 网络兜底 播放 **同步等待版** (方法返回时表示播放完成/超时)
  ///
  /// 与 [playFileOrNet] 的区别：
  ///   - 本方法用 Completer 监听 onPlayerComplete / onPlayerStateChanged，
  ///     直到播放真正完成 (或超时) 才 return Future。
  ///   - 适用于"朗读一句后等它读完再做下一步"的同步业务场景。
  ///
  /// [timeout] 是"等待播放完成"的超时阈值 (默认 3 秒)，
  /// 仅用于 completer.future.timeout；初始化阶段 (setSource+play) 的 3 秒超时
  /// 由内部的 play() 方法独立保证，两者相加总等待时间可能超过 3 秒 ——
  /// 这是预期行为：初始化超时确保"不卡住"，完成超时确保"不会无限等播放结束"。
  Future<void> playFileOrNetSync({
    String? filePath,
    String? url,
    double? volume,
    double? balance,
    double? playbackRate,
    Duration? position,
    AudioContext? ctx,
    PlayerMode? mode,
    Duration timeout = const Duration(seconds: 3),
  }) async {
    if (filePath == null && url == null) {
      return;
    }

    /// 播放完成信号：onPlayerComplete / stopped / completed / disposed / 出错 任意一个触发都算"完成"
    final Completer<void> completer = Completer<void>();

    // ============================================================
    // 重复上报守卫：同 SinglePlay.play 的用法
    // 内层 play() 已经 reportError 过的异常 (PlatformException/TimeoutException)，
    // 外层兜底 catch 不再二次补报，避免收到两次完全一样的事件。
    // ============================================================
    bool errorReported = false;

    /// 订阅：播放完成事件 (正常播完 -> complete)
    StreamSubscription<void>? completeSubscription;

    /// 订阅：状态变化事件 (stopped / disposed / 错误 -> complete)
    StreamSubscription<PlayerState>? stateSubscription;

    /// 最终使用的源 (本地优先，失败兜底网络)
    Source? source;

    try {
      // ============================================================
      // Step 1: 选择 source (本地优先 / 网络兜底)
      // ============================================================
      if (filePath != null) {
        try {
          final file = File(filePath);
          if (!await file.exists()) {
            throw Exception('音频文件不存在: $filePath');
          }
          final fileSize = await file.length();
          if (fileSize <= 0) {
            throw Exception('音频文件为空或损坏: $filePath');
          }
          source = DeviceFileSource(filePath);
        } catch (_) {
          if (url != null) {
            source = UrlSource(url);
          } else {
            rethrow;
          }
        }
      } else if (url != null) {
        source = UrlSource(url);
      }

      if (source == null) {
        return;
      }

      // ============================================================
      // Step 2: 注册完成监听 (必须在 play 之前注册，避免事件丢失)
      // ============================================================
      completeSubscription = audioPlayer.onPlayerComplete.listen((_) {
        if (!completer.isCompleted) completer.complete();
      });

      stateSubscription = audioPlayer.onPlayerStateChanged.listen((state) {
        if ((state == PlayerState.stopped ||
                state == PlayerState.completed ||
                state == PlayerState.disposed) &&
            !completer.isCompleted) {
          completer.complete();
        }
      }, onError: (_) {
        if (!completer.isCompleted) completer.complete();
      });

      // ============================================================
      // Step 3: 开始播放 (内部自带 3s 初始化超时，超时会 rethrow -> 进入本方法 catch)
      // 包一层小 try-catch 先标记 errorReported=true 再 rethrow，
      // 让外层大兜底 catch 知道：AudioPlayerEx.play 内部已经 report 过了，不要重复报。
      // ============================================================
      try {
        await play(
          source: source,
          volume: volume,
          balance: balance,
          playbackRate: playbackRate,
          position: position,
          ctx: ctx,
          mode: mode,
        );
      } catch (e) {
        // AudioPlayerEx.play 内部对 TimeoutException / 普通 PlatformException
        // 都已经做了 reportError + rethrow，这里标记一下不重复
        errorReported = true;
        rethrow;
      }

      // ============================================================
      // Step 4: 计算"播放完成等待超时"
      //   = 音频总时长 / 倍速 + 1 秒余量，
      //   如果拿不到总时长或计算出的值小于入参 timeout，则用入参 timeout 兜底。
      // ============================================================
      Duration timeoutDuration = timeout;
      final baseDuration = await getDuration();
      final double rate = playbackRate ?? 1.0;

      // 提取：资源类型枚举 + 可读描述（AssetSource/BytesSource 也补齐，之前只有 URL/文件有）
      final AudioSourceType? srcType = AudioSourceHelper.fromSource(source);
      final String? srcIdentity = AudioSourceHelper.describe(source);

      if (baseDuration != null && baseDuration > Duration.zero) {
        final scaledMicros = (baseDuration.inMicroseconds / rate).round();
        timeoutDuration =
            Duration(microseconds: scaledMicros) + const Duration(seconds: 1);
        if (timeoutDuration < timeout) {
          timeoutDuration = timeout;
        }
        // ============================================================
        // ★ 成功上报点 ①：initSuccess
        //   play(Step3) 已通过 + getDuration(Step4) 拿到有效时长 →
        //   初始化阶段完成，报告 initSuccess。
        //   与 SinglePlay.play() 中 initSuccess 语义对齐，
        //   业务层 addSuccessListener 可统一处理。
        // ============================================================
        AudioErrorMonitor.instance.reportSuccess(
          businessKey: businessKey,
          type: AudioPlaySuccessType.initSuccess,
          sourceType: srcType,
          audioSource: srcIdentity,
          playerId: playerId,
          duration: baseDuration,
          playbackRate: rate,
        );
      }

      // ============================================================
      // Step 5: 等待播放完成 (或超时)
      // 注意：这里的超时是"等待播放结束"的超时，与初始化 3 秒超时相互独立。
      // ============================================================
      try {
        await completer.future.timeout(timeoutDuration);
        // ============================================================
        // ★ 成功上报点 ②：playComplete
        //   走到这里 = onPlayerComplete 正常触发，且 completeTimeout 未命中。
        //   baseDuration 非空时已经在上面 initSuccess 报过了，
        //   baseDuration 为空时 (极短音频/异常情况) 也尽量补一次 playComplete
        //   信息保证一致性。
        // ============================================================
        if (baseDuration != null && baseDuration > Duration.zero) {
          AudioErrorMonitor.instance.reportSuccess(
            businessKey: businessKey,
            type: AudioPlaySuccessType.playComplete,
            sourceType: srcType,
            audioSource: srcIdentity,
            playerId: playerId,
            duration: baseDuration,
            playbackRate: rate,
          );
        } else {
          // 兜底：没有拿到 baseDuration 却正常播完了 (极少数 case)，
          // 仍然补一次 playComplete，但 duration 为 null。
          AudioErrorMonitor.instance.reportSuccess(
            businessKey: businessKey,
            type: AudioPlaySuccessType.playComplete,
            sourceType: srcType,
            audioSource: srcIdentity,
            playerId: playerId,
            playbackRate: rate,
          );
        }
      } on TimeoutException catch (e, s) {
        print('播放超时或发生错误: $e');
        // 等待播放完成超时 -> completeTimeout 事件
        AudioErrorMonitor.instance.reportError(
          businessKey: businessKey,
          type: AudioErrorType.completeTimeout,
          sourceType: srcType,
          error: e,
          stackTrace: s,
          audioSource: srcIdentity,
          playerId: playerId,
          initTimeoutUsed: timeoutDuration,
        );
        // completeTimeout 不 rethrow，让方法正常 return —— 因为"播了一半"
        // 业务上通常不希望因为中途卡住就抛异常，而是作为非致命错误处理。
      }
    } catch (e, s) {
      // 兜底 catch：只有在内层没报过 (!errorReported) 且不是
      // TimeoutException (AudioPlayerEx 内层已报 initTimeout) 时
      // 才补报一次，避免重复。
      if (!errorReported && e is! TimeoutException) {
        // 兜底分支中 sourceType / srcIdentity 可能在 if(baseDuration>0) 外，
        // 重新用 AudioSourceHelper 取一次，确保兜底 reportError 也有资源类型。
        final AudioSourceType? sType = AudioSourceHelper.fromSource(source);
        final String? sIdent = AudioSourceHelper.describe(source);
        AudioErrorMonitor.instance.reportError(
          businessKey: businessKey,
          type: AudioErrorType.playException,
          sourceType: sType,
          error: e,
          stackTrace: s,
          audioSource: source != null ? sIdent : null,
          playerId: playerId,
        );
      }
      if (!completer.isCompleted) completer.complete();
      print('playFileOrNetSync error: $e');
      // 同步版本如果初始化阶段就失败，选择 rethrow 让上层知道 (未真正开始播)
      rethrow;
    } finally {
      // 无论成功/失败/异常，确保清理订阅
      try {
        await completeSubscription?.cancel();
        await stateSubscription?.cancel();
      } catch (e) {
        print(e);
      }
    }
  }

  /// ============================================================
  /// 播放控制：暂停 / 恢复 / 停止 / 跳转
  /// ============================================================

  /// 暂停播放 (保留当前位置，后续可 resume 继续)
  Future<void> pause() async {
    _checkInitialized();
    await _audioPlayer.pause();
  }

  /// 恢复播放 (接在 setSource / pause 之后调用)
  ///
  /// 纯状态切换，不涉及网络 IO，无需超时保护
  Future<void> resume() async {
    _checkInitialized();
    await _audioPlayer.resume();
  }

  /// 停止播放
  ///
  /// 允许未初始化时调用 (安全空操作)，因为 dispose 流程会先 stop，
  /// 而 dispose 又要"绝对不能抛"导致资源泄漏。
  Future<void> stop() async {
    if (!_isInitialized) {
      return;
    }
    await _audioPlayer.stop();
  }

  /// 跳转到指定播放位置
  ///
  /// 纯状态切换 / 本地 seek，不涉及网络 IO
  Future<void> seek(Duration position) async {
    _checkInitialized();
    await _audioPlayer.seek(position);
  }

  /// ============================================================
  /// 参数控制：音量 / 倍速 / 平衡 / 播放模式
  /// ============================================================

  /// 设置音量 (0.0 静音 ~ 1.0 最大音量)
  ///
  /// 超出范围会抛 [ArgumentError] (参数错误，不通过 AudioErrorMonitor 上报，
  /// 属于开发期就应该修掉的代码 bug，不属于运行时播放错误)
  Future<void> setVolume(double volume) async {
    _checkInitialized();
    if (volume < 0.0 || volume > 1.0) {
      throw ArgumentError('音量必须在 0.0 到 1.0 之间');
    }
    await _audioPlayer.setVolume(volume);
  }

  /// 设置播放速度 (0.5x ~ 2.0x)
  ///
  /// 超出范围抛 [ArgumentError]
  Future<void> setPlaybackRate(double rate) async {
    _checkInitialized();
    if (rate < 0.5 || rate > 2.0) {
      throw ArgumentError('播放速度必须在 0.5 到 2.0 之间');
    }
    await _audioPlayer.setPlaybackRate(rate);
  }

  /// 设置左右声道平衡 (-1.0 全左 ~ 0.0 居中 ~ 1.0 全右)
  ///
  /// 超出范围抛 [ArgumentError]
  Future<void> setBalance(double balance) async {
    _checkInitialized();
    if (balance < -1.0 || balance > 1.0) {
      throw ArgumentError('音频平衡值必须在 -1.0 到 1.0 之间');
    }
    await _audioPlayer.setBalance(balance);
  }

  /// 设置 ReleaseMode (循环播放 / 播完自动停止 等)
  Future<void> setReleaseMode(ReleaseMode mode) async {
    _checkInitialized();
    await _audioPlayer.setReleaseMode(mode);
  }

  /// ============================================================
  /// 只读属性 & Getter
  /// ============================================================

  /// 当前播放状态
  PlayerState get state => _audioPlayer.state;

  /// 当前音量 (最近一次 setVolume 的值)
  double get volume => _audioPlayer.volume;

  /// 当前播放速度
  double get playbackRate => _audioPlayer.playbackRate;

  /// 当前播放进度位置
  ///
  /// 需要与 native 通讯，是个异步 getter，内部不卡但有异步开销。
  Future<Duration?> getCurrentPosition() async {
    _checkInitialized();
    return await _audioPlayer.getCurrentPosition();
  }

  /// 获取音频总时长
  ///
  /// 注意：必须在 setSource 成功后调用才能拿到有效 Duration。
  /// 纯内存操作 (读取 setSource 时解析好的元数据)，不会卡。
  Future<Duration?> getDuration() async {
    _checkInitialized();
    return await _audioPlayer.getDuration();
  }

  /// 是否正在播放中 (状态 == playing)
  bool get isPlaying => _audioPlayer.state == PlayerState.playing;

  /// 是否暂停
  bool get isPaused => _audioPlayer.state == PlayerState.paused;

  /// 是否已停止
  bool get isStopped => _audioPlayer.state == PlayerState.stopped;

  /// 是否已正常播放完毕
  bool get isCompleted => _audioPlayer.state == PlayerState.completed;

  /// 是否已 dispose (调用后不要再使用该实例)
  bool get isDisposed => _audioPlayer.state == PlayerState.disposed;

  /// ============================================================
  /// 事件流 (透传给业务方，用于自定义进度监听 / 状态监听)
  /// ============================================================

  /// 播放状态变化流 (playing / paused / stopped / completed ...)
  Stream<PlayerState> get onPlayerStateChanged =>
      _audioPlayer.onPlayerStateChanged;

  /// 播放位置变化流 (每 200~500ms 触发一次，取决于平台)
  Stream<Duration> get onPositionChanged => _audioPlayer.onPositionChanged;

  /// 音频总时长变化流 (seeking / 切源 时可能变化)
  Stream<Duration> get onDurationChanged => _audioPlayer.onDurationChanged;

  /// 播放完成事件流 (一次播放自然结束 -> 触发一次)
  Stream<void> get onPlayerComplete => _audioPlayer.onPlayerComplete;

  /// 底层播放器日志流 (调试排查用)
  Stream<String> get onLog => _audioPlayer.onLog;

  /// ============================================================
  /// 生命周期：释放资源
  /// ============================================================

  /// 释放播放器相关资源
  ///
  /// 必须在实例不再使用时调用，否则可能泄漏 native MediaPlayer/AVPlayer 实例。
  ///
  /// 保证「绝对不抛异常」：
  ///   - 内部先 stop 再 dispose，任何异常都被 catch 住，
  ///     即使 native 抛错也会把 _isInitialized 置为 false，
  ///     防止后续调用进入不一致状态。
  ///   - disposeError 错误仅做全局埋点上报 (AudioErrorMonitor)，
  ///     不展示给用户、不 rethrow。
  Future<void> dispose() async {
    if (_isInitialized) {
      try {
        await stop();
        await _audioPlayer.dispose();
      } catch (e, s) {
        print('dispose error: $e');
        // dispose 阶段错误只上报，不抛出
        AudioErrorMonitor.instance.reportError(
          businessKey: businessKey,
          type: AudioErrorType.disposeError,
          error: e,
          stackTrace: s,
          playerId: playerId,
        );
      } finally {
        // 无论成功失败都要标记为"未初始化"，避免后续操作误进入
        _isInitialized = false;
      }
    }
  }

  /// ============================================================
  /// 高级用法：直接访问底层实例
  /// ============================================================

  /// 播放器唯一 ID (与底层 [AudioPlayer.playerId] 一致)
  String get playerId => _audioPlayer.playerId;

  /// 获取底层 [AudioPlayer] 实例 (高级/特殊场景使用)
  ///
  /// 一般场景不建议直接使用，因为：
  ///   - 绕过了本类的 3s 超时保护，直接调用底层 setSource/play 在弱网会卡死
  ///   - 绕过了错误事件 reportError，不会进入 AudioErrorMonitor 分发
  ///
  /// 只在确实需要调用 audioplayers 尚未封装的高级 API 时使用。
  AudioPlayer get audioPlayer => _audioPlayer;
}
