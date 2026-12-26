import 'dart:async';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';

import 'audio_play_ex.dart';
import 'error_utils/error_utils.dart';

/// * 单次播放音频工具类
///
/// 语义：每次调用静态方法 -> 内部 new AudioPlayerEx -> 播完自动 dispose。
/// 适用于"一句话朗读、提示音、点击音效"这种一次性的短音频场景。
///
/// ============================================================
/// 核心能力
/// ============================================================
///   1. 内部自动管理播放器生命周期 (new -> setContext -> play -> dispose)
///      业务方不需要手动 dispose
///   2. 网络资源初始化 3 秒超时保护，弱网不卡死
///   3. 按 businessKey 精准分发错误事件，A/B 页面的错误不串
///   4. 播放完成 / 失败 / 异常 任意一种情况都会正常 return Future，
///      不会无限 hang 住
///
/// ============================================================
/// 推荐使用方式 (错误监听 + businessKey)
/// ============================================================
/// ```dart
/// // initState:
/// _errSub = AudioErrorMonitor.instance.addListener('page_a_word_read', (e) {
///   if (e.type == AudioErrorType.initTimeout) _toast('网络太差');
/// });
///
/// // onTap:
/// await SinglePlay.playNetwork(
///   url: 'https://xxx/word.mp3',
///   businessKey: 'page_a_word_read', // ← 和监听 key 对应
/// );
///
/// // dispose:
/// _errSub?.cancel();
/// ```
class SinglePlay {
  /// ============================================================
  /// 便捷入口 1：播放 Flutter 资源音频 (AssetSource)
  /// ============================================================

  /// * 播放资源音频 同步 播放完成之后结束方法
  ///
  /// [assetPath]    资源路径，如 'audios/success.mp3'
  /// [volume]       播放音量 (0.0 - 1.0)，默认用系统音量
  /// [balance]      左右声道平衡 (-1.0 全左 ~ 0.0 居中 ~ 1.0 全右)
  /// [playbackRate] 播放速度 (0.5x - 2.0x)，默认 1.0
  /// [position]     从第几秒开始播放，默认从 0 开始
  /// [ctx]          自定义音频上下文，传 null 用主音频上下文
  /// [mode]         播放模式 (media / lowLatency)
  /// [isMain]       是否为主音频：true=音乐级 (独占音频焦点)，false=音效级 (可 duck)
  /// [prefix]       Asset 前缀，默认 'assets/'
  /// [businessKey]  业务标识 (强烈建议传)，用于错误事件的精准分发
  /// [initTimeout]  初始化超时阈值，默认 3 秒 (核心需求：网络播放不能卡 3s 以上)
  /// [completeTimeout] 等待播放完成超时，不传则自动 = 时长 / 倍速 + 1s
  static Future<void> playAsset({
    required String assetPath,
    double? volume,
    double? balance,
    double? playbackRate,
    Duration? position,
    AudioContext? ctx,
    PlayerMode? mode,
    bool isMain = true,
    String prefix = 'assets/',
    String? businessKey,
    Duration initTimeout = const Duration(seconds: 3),
    Duration? completeTimeout,
  }) async {
    await play(
      source: AssetSource(assetPath),
      volume: volume,
      balance: balance,
      playbackRate: playbackRate,
      position: position,
      ctx: ctx,
      mode: mode,
      isMain: isMain,
      prefix: prefix,
      businessKey: businessKey,
      initTimeout: initTimeout,
      completeTimeout: completeTimeout,
    );
  }

  /// ============================================================
  /// 便捷入口 2：播放网络音频 (UrlSource) —— 最常用入口
  /// ============================================================

  /// * 播放网络音频 同步 播放完成之后结束方法
  ///
  /// **核心保护**：初始化阶段 (setSource + play) 超过 [initTimeout] (默认 3 秒)
  /// 会立即：
  ///   1. 通过 AudioErrorMonitor 上报 [AudioErrorType.initTimeout] 事件
  ///   2. 清理播放器资源
  ///   3. 正常 return (不 rethrow，因为调用方只希望"不卡死"，
  ///      不需要额外 try-catch，错误已通过监听器分发)
  ///
  /// [url]          网络音频地址 (http / https)
  /// [businessKey]  业务标识 (强烈建议传)，用于错误事件按 key 精准分发
  /// [initTimeout]  初始化超时阈值，默认 3 秒 (绝对不能卡超过 3s)
  static Future<void> playNetwork({
    required String url,
    double? volume,
    double? balance,
    double? playbackRate,
    Duration? position,
    AudioContext? ctx,
    PlayerMode? mode,
    bool isMain = true,
    String? businessKey,
    Duration initTimeout = const Duration(seconds: 3),
    Duration? completeTimeout,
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
        businessKey: businessKey,
        initTimeout: initTimeout,
        completeTimeout: completeTimeout,
      );
    } catch (e) {
      // playNetwork 对外不抛异常 (isRethrow=true 是给内部 playFileOrNet 兜底场景用)
      // 因为：网络不好时超时已通过 AudioErrorMonitor 上报到对应 businessKey，
      // 业务方在 addListener 里处理即可，这里不再二次抛出导致额外的 try-catch 负担
      print(e);
    }
  }

  /// ============================================================
  /// 便捷入口 3：播放本地文件音频 (DeviceFileSource)
  /// ============================================================

  /// * 播放文件音频 同步 播放完成之后结束方法
  ///
  /// [filePath]   本地文件绝对路径
  /// [isRethrow]  是否将异常重新抛出给上层；
  ///              默认 false，异常仅通过 AudioErrorMonitor 分发；
  ///              传 true 时会在兜底 catch 里 rethrow，让调用方自己处理
  /// [businessKey] 业务标识 (推荐传)
  static Future<void> playFile({
    required String filePath,
    double? volume,
    double? balance,
    double? playbackRate,
    Duration? position,
    AudioContext? ctx,
    PlayerMode? mode,
    bool isRethrow = false,
    bool isMain = true,
    String? businessKey,
    Duration initTimeout = const Duration(seconds: 3),
    Duration? completeTimeout,
  }) async {
    await play(
      source: DeviceFileSource(filePath),
      volume: volume,
      balance: balance,
      playbackRate: playbackRate,
      position: position,
      ctx: ctx,
      mode: mode,
      isRethrow: isRethrow,
      isMain: isMain,
      businessKey: businessKey,
      initTimeout: initTimeout,
      completeTimeout: completeTimeout,
    );
  }

  /// ============================================================
  /// 便捷入口 4：播放内存字节 (BytesSource)
  /// ============================================================

  /// * 播放 bytes 同步 播放完成之后结束方法
  ///
  /// [bytes]      音频原始字节 (例如从 HTTP 接口下载到内存后直接播放)
  /// [businessKey] 业务标识 (推荐传)
  static Future<void> playBytes({
    required Uint8List bytes,
    double? volume,
    double? balance,
    double? playbackRate,
    Duration? position,
    AudioContext? ctx,
    PlayerMode? mode,
    bool isMain = true,
    String? businessKey,
    Duration initTimeout = const Duration(seconds: 3),
    Duration? completeTimeout,
  }) async {
    await play(
      source: BytesSource(bytes),
      volume: volume,
      balance: balance,
      playbackRate: playbackRate,
      position: position,
      ctx: ctx,
      mode: mode,
      isMain: isMain,
      businessKey: businessKey,
      initTimeout: initTimeout,
      completeTimeout: completeTimeout,
    );
  }

  /// ============================================================
  /// 便捷入口 5：本地优先 / 网络兜底 (双源播放)
  /// ============================================================

  /// * 优先播放文件音频 如果文件不存在 则播放网络音频 同步 播放完成之后结束方法
  ///
  /// 行为：
  ///   - filePath != null -> 尝试 playFile
  ///     * 成功 -> 直接 return
  ///     * 失败 && url != null -> 兜底 playNetwork
  ///   - filePath == null && url != null -> 直接 playNetwork
  ///   - 两者都为 null -> 直接 return 不做事
  ///
  /// [businessKey] 业务标识 (推荐传)，内部两个分支都透传同一个 key，
  /// 所以业务方 addListener(同一个key) 无论走哪条分支都能收到错误。
  static Future<void> playFileOrNet({
    String? filePath,
    String? url,
    double? volume,
    double? balance,
    double? playbackRate,
    Duration? position,
    AudioContext? ctx,
    PlayerMode? mode,
    bool isMain = true,
    String? businessKey,
    Duration initTimeout = const Duration(seconds: 3),
    Duration? completeTimeout,
  }) async {
    if (filePath == null && url == null) {
      return;
    }

    if (filePath != null) {
      try {
        await playFile(
          filePath: filePath,
          volume: volume,
          balance: balance,
          playbackRate: playbackRate,
          position: position,
          ctx: ctx,
          mode: mode,
          isRethrow: true, // 需要 isRethrow=true 才能 catch 到本地失败，走网络兜底
          isMain: isMain,
          businessKey: businessKey,
          initTimeout: initTimeout,
          completeTimeout: completeTimeout,
        );
      } catch (e) {
        // 本地播放失败，有 url 则兜底用网络播放
        if (url != null) {
          await playNetwork(
            url: url,
            volume: volume,
            balance: balance,
            playbackRate: playbackRate,
            position: position,
            ctx: ctx,
            mode: mode,
            isMain: isMain,
            businessKey: businessKey,
            initTimeout: initTimeout,
            completeTimeout: completeTimeout,
          );
        }
      }
    } else if (url != null) {
      await playNetwork(
        url: url,
        volume: volume,
        balance: balance,
        playbackRate: playbackRate,
        position: position,
        ctx: ctx,
        mode: mode,
        isMain: isMain,
        businessKey: businessKey,
        initTimeout: initTimeout,
        completeTimeout: completeTimeout,
      );
    }
  }

  /// ============================================================
  /// 核心播放方法 (所有便捷入口最终都走这里)
  /// ============================================================

  /// 开始播放 同步 播放完成 / 超时 / 失败 之后结束方法
  ///
  /// ============================================================
  /// 超时策略 (两层独立超时，互不占用配额)
  /// ============================================================
  /// 第一层：[initTimeout]，默认 3 秒
  ///   作用：保护 setAudioContext + setSource + play 三步的总耗时，
  ///         网络不好时绝对不会卡住超过 3 秒。
  ///   触发方式：AudioPlayerEx.setSource / play 内部各自包了 .timeout(initTimeout)，
  ///         任何一步超时都会 rethrow TimeoutException -> 被本方法 catch -> 立即 return。
  ///   上报类型：[AudioErrorType.initTimeout]
  ///
  /// 第二层：[completeTimeout]，默认自动 = 音频时长 / 倍速 + 1 秒
  ///   作用：保护"等待播放完成"这一步，防止播放中途缓冲卡住无限等待 onPlayerComplete。
  ///   触发方式：completer.future.timeout(effectiveCompleteTimeout)。
  ///   上报类型：[AudioErrorType.completeTimeout]
  ///
  /// ============================================================
  /// businessKey 传递链
  /// ============================================================
  /// 调用方 (playNetwork 等) -> play() 的 [businessKey] 参数
  ///                      -> new AudioPlayerEx(businessKey: businessKey) 构造函数
  ///                      -> AudioPlayerEx 内部 reportError 自动带此 key
  ///                      -> AudioErrorMonitor.addListener(key) 精准匹配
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
    String? businessKey,
    Duration initTimeout = const Duration(seconds: 3),
    Duration? completeTimeout,
  }) async {
    // ============================================================
    // Step 1: 实例化 AudioPlayerEx，businessKey 一次性传入 (构造后不可变)
    // ============================================================
    final audioPlayer = AudioPlayerEx(
      playerId: playerId,
      prefix: prefix,
      businessKey: businessKey,
    );

    // 提取：资源类型枚举 + 可读描述（AssetSource/BytesSource 也补齐，之前只有 URL/文件有）
    final AudioSourceType? srcType = AudioSourceHelper.fromSource(source);
    final String? srcIdentity = AudioSourceHelper.describe(source);

    // 播放完成信号 Completer：
    //   onPlayerComplete / stopped / completed / disposed / 错误
    //   任意一种情况都 complete，表示"本次播放流程结束，可以 return Future"
    final Completer<void> completer = Completer<void>();

    // ============================================================
    // 重复上报守卫：标记本次播放流程中「错误是否已经在 AudioPlayerEx
    // 内层被 reportError 上报过了」。
    // 如果内层已经上报过，外层大兜底 catch 不再二次补报，避免重复。
    // 触发场景：
    //   AudioPlayerEx.setSource 抛 PlatformException (非超时)
    //   → 内层 reportError(playException) + rethrow
    //   → SinglePlay 内层小 catch 因 isRethrow=true 再往外 rethrow
    //   → 外层 catch 时如果没有守卫会再报一次，结果就是同一条错误收到两次
    // ============================================================
    bool errorReported = false;

    // 订阅 1：监听播放完成事件 (自然播完 -> complete)
    StreamSubscription? subscription;

    // 订阅 2：监听状态变化事件 (非 playing 状态 -> complete)
    StreamSubscription? stateSubscription;

    try {
      // ============================================================
      // Step 2: 设置音频上下文 (是主音频还是音效)
      // 属于本地操作，理论上不卡，但包一个 try-catch 做错误上报
      // ============================================================
      try {
        if (isMain) {
          await audioPlayer.setAudioContext();
        } else {
          // 非主音频：使用"短暂音效级别"的上下文
          //   - Android: sonification + game + gainTransientMayDuck
          //              (不抢焦点，只 duck 主音频音量，播完自动释放焦点)
          //   - iOS: playback + mixWithOthers (与其他 App 混音)
          await audioPlayer.setAudioContext(
              audioContext: AudioContext(
            android: AudioContextAndroid(
              isSpeakerphoneOn: false,
              stayAwake: false,
              contentType: AndroidContentType.sonification,
              usageType: AndroidUsageType.game,
              audioFocus: AndroidAudioFocus.gainTransientMayDuck,
            ),
            iOS: AudioContextIOS(
              category: AVAudioSessionCategory.playback,
              options: {
                AVAudioSessionOptions.mixWithOthers,
              },
            ),
          ));
        }
      } catch (_) {
        // setAudioContext 失败：内部已 reportError(audioContextError)
        // 已上报过 → 置守卫 true，外层兜底不再重复
        errorReported = true;
        if (isRethrow) rethrow;
        return;
      }

      // ============================================================
      // Step 3: 注册播放完成 / 状态变化监听
      // ** 必须在 setSource / play 之前注册，否则可能漏掉事件 **
      // ============================================================
      subscription = audioPlayer.onPlayerComplete.listen((_) {
        if (!completer.isCompleted) completer.complete();
      });

      stateSubscription = audioPlayer.onPlayerStateChanged.listen((state) {
        // 非 playing 状态都认为"本次播放流程结束"
        // 包含：stopped / paused / completed / disposed
        // (注意：paused 也算结束，因为 SinglePlay 语义是一次性播放，
        //  不支持"暂停后继续"的场景，如需要请直接用 AudioPlayerEx 实例)
        if ((state != PlayerState.playing) && !completer.isCompleted) {
          completer.complete();
        }
      }, onError: (_) {
        // 状态变化流传出错误 -> 认为播放结束
        if (!completer.isCompleted) completer.complete();
      });

      // ============================================================
      // Step 4: setSource —— 最容易卡住的一步
      // AudioPlayerEx.setSource 内部已包 initTimeout (默认 3s)，
      // 超时 / 异常时会：
      //   1. reportError(initTimeout / playException)
      //   2. rethrow TimeoutException / Exception
      // 所以这里只需要 catch 后立即 return 不往下走
      // ============================================================
      try {
        await audioPlayer.setSource(source, timeout: initTimeout);
      } catch (e) {
        // setSource 失败 (超时或异常)：
        //  - 错误已由 AudioPlayerEx 内部 reportError，这里不再二次上报
        //  - 立即 complete + return，不继续 getDuration / play
        //  - 内层已 report → 置守卫 true
        errorReported = true;
        if (!completer.isCompleted) completer.complete();
        if (isRethrow) rethrow;
        return;
      }

      // ============================================================
      // Step 5: getDuration —— 纯内存读取，不会卡
      // 如果拿不到时长 (null / zero)，说明音频源可能损坏或解析失败，
      // 直接清理资源 return (不抛异常)
      // ============================================================
      final baseDuration = await audioPlayer.getDuration();
      if (baseDuration == null || baseDuration == Duration.zero) {
        // 拿不到时长：当做"播放完成"立即 return，避免后续无效等待
        if (!completer.isCompleted) completer.complete();
        unawaited(subscription.cancel());
        unawaited(stateSubscription.cancel());
        await audioPlayer.dispose();
        return;
      }

      // ============================================================
      // ★ 成功上报点 ①：initSuccess
      //   setSource (Step 4) + getDuration (Step 5) 两步均通过 →
      //   说明"源可用、元数据已解析、网络连接已建立"→ 报告 initSuccess
      //
      //   业务层用法：与错误的 initTimeout 成对
      //     "上次 initTimeout 显示了网络错误提示，
      //      这次 initSuccess.isNetworkSource=true → 隐藏错误提示"
      //
      //   注：放在 play() 调用之前而非之后，是因为语义上"连接好了"的确认
      //   不依赖"状态切换到 playing"这个瞬时动作；如果极端 case 下
      //   Step 6 play() 失败，业务层会收到 initSuccess 后立即再收到 playException，
      //   这种边界情况由业务层自行判定 (一般认为是失败)。
      // ============================================================
      final rate = playbackRate ?? 1.0;
      AudioErrorMonitor.instance.reportSuccess(
        businessKey: businessKey,
        type: AudioPlaySuccessType.initSuccess,
        sourceType: srcType,
        audioSource: srcIdentity,
        playerId: audioPlayer.playerId,
        duration: baseDuration,
        playbackRate: rate,
      );

      // 计算"等待播放完成"的超时阈值：
      //   倍速下真实播放时长 = 原时长 / rate
      //   再 + 1 秒作为缓冲余量
      final scaledMicros = (baseDuration.inMicroseconds / rate).round();
      final duration = Duration(microseconds: scaledMicros);
      final effectiveCompleteTimeout = completeTimeout ??
          (duration == Duration.zero
              ? const Duration(seconds: 3)
              : duration + const Duration(seconds: 1));

      // ============================================================
      // Step 6: play() 调用
      // AudioPlayerEx.play 内部已包 initTimeout (默认 3s)，
      // 对 UrlSource 如果 setSource 被清理会隐式重入 setSource 也会卡
      // ============================================================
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
        // play() 失败 (超时或异常)
        // - 错误已由 AudioPlayerEx 内部 reportError，这里不二次上报
        // - 内层已 report → 置守卫 true
        errorReported = true;
        if (!completer.isCompleted) completer.complete();
        if (isRethrow) rethrow;
        return;
      }

      // ============================================================
      // Step 7: 等待播放完成 (第二层超时：completeTimeout)
      // 独立于 initTimeout，不占用 3 秒配额
      // ============================================================
      try {
        await completer.future.timeout(effectiveCompleteTimeout);
        // ============================================================
        // ★ 成功上报点 ②：playComplete
        //   走到这里 = onPlayerComplete 正常触发，且 completeTimeout 未命中
        //   → 报告整段音频自然播完
        // ============================================================
        AudioErrorMonitor.instance.reportSuccess(
          businessKey: businessKey,
          type: AudioPlaySuccessType.playComplete,
          sourceType: srcType,
          audioSource: srcIdentity,
          playerId: audioPlayer.playerId,
          duration: baseDuration,
          playbackRate: rate,
        );
      } on TimeoutException catch (e, s) {
        print('播放超时或发生错误: $e');
        // 等待播放完成超时 -> completeTimeout
        // completeTimeout 是这里自己 catch 处理的，内层没有报过，
        // 所以是第一次上报，不置守卫；外层兜底 catch 不会收到这个异常，
        // 因为这里不 rethrow
        AudioErrorMonitor.instance.reportError(
          businessKey: businessKey,
          type: AudioErrorType.completeTimeout,
          sourceType: srcType,
          error: e,
          stackTrace: s,
          audioSource: srcIdentity,
          playerId: audioPlayer.playerId,
          initTimeoutUsed: effectiveCompleteTimeout,
        );
        // completeTimeout 不 rethrow，属于非致命错误，正常继续 finally 清理
      }
    } catch (e, s) {
      print('AudioPlayer严重错误: $e');

      // 兜底 catch：只有在「内层没有上报过」且「不是 TimeoutException
      // (TimeoutException 是 AudioPlayerEx 内层已 report 了 initTimeout 的)」
      // 时才补报一次，避免重复。
      // errorReported=true 说明内层小 catch 已经标记过 AudioPlayerEx 内
      // 已经 reportError 过了，这里直接跳过补报。
      if (!errorReported && e is! TimeoutException) {
        AudioErrorMonitor.instance.reportError(
          businessKey: businessKey,
          type: AudioErrorType.playException,
          sourceType: srcType,
          error: e,
          stackTrace: s,
          audioSource: srcIdentity,
          playerId: audioPlayer.playerId,
        );
      }

      // 尝试强制释放资源 (dispose 内部保证不抛)
      try {
        await audioPlayer.dispose();
      } catch (releaseError) {
        print('尝试释放资源时出错: $releaseError');
      }

      if (!completer.isCompleted) completer.complete();

      if (isRethrow) rethrow;
    } finally {
      // ============================================================
      // 无论成功 / 失败 / 超时，finally 保证：
      //   1. 取消所有 StreamSubscription，避免回调闭包内存泄漏
      //   2. dispose 播放器实例，释放 native MediaPlayer/AVPlayer
      // ============================================================
      try {
        await subscription?.cancel();
        await stateSubscription?.cancel();
      } catch (e) {
        // 取消订阅失败极少发生，打 log 即可，不影响主流程
        print('取消订阅失败: $e');
      }

      try {
        await audioPlayer.dispose();
      } catch (e) {
        print('在finally块中释放资源时出错: $e');
      }

      print("单次播放完成");
    }
  }
}
