import 'dart:async';
import 'package:common_utils/common_utils.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:like_button/like_button.dart';
import 'package:ui_essentials/ui_essentials.dart';

import '../component/test_box_widget.dart';
import '../utils/config.dart';
import '../utils/recording_server_utils.dart';
import '../utils/toast_utils.dart';

class RippleWavePlus extends StatefulWidget {
  final void Function(bool result)? onResult;
  final bool isPause;
  final double childSize;
  final double spreadSize;
  final double iconSize;
  final Color themeColor;
  final bool disable;
  final int defaultRecordingType;
  final void Function(bool)? onStartTalking;
  final Future<bool> Function(String? filePath)? onFileCallback;
  final Function(String pcmPath, String wavPath, int sampleRate)? onEvalCallback;
  /// 录音交互按钮测试 id。
  final String? testId;

  /// 录音交互按钮测试语义文案。
  final String? testLabel;

  const RippleWavePlus(
      {super.key,
      this.isPause = false,
      this.childSize = 80,
      this.iconSize = 50,
      this.spreadSize = 200,
      this.themeColor = Colors.blue,
      this.onResult,
      this.disable = false,
      this.defaultRecordingType = 0,
      this.onStartTalking,
      this.onFileCallback,
      this.onEvalCallback,
      this.testId,
      this.testLabel});
  
  @override
  State<StatefulWidget> createState() => RippleWavePlusState();
}

class RippleWavePlusState extends State<RippleWavePlus>
    with TickerProviderStateMixin, SafeSetStateMixin {
  final GlobalKey<LikeButtonState> _globalKey = GlobalKey();

  StreamSubscription<Object>? recordProgressListener;

  StreamSubscription<bool>? _streamSubscription;

  double waveAmplitude = 0;

  double spread = 0;
  bool spreadFlag = true;
  bool spreadFlag1 = true;
  double spread1 = 0;

  Timer? timer;

  /// 0=未开始 1=正在录音 2=结束
  int recordingType = 0;

  bool complete = false;

  bool isLoading = false;

  // 允许录音
  bool isEnableRecord = true;

  /// pcm,wav 录音文件路径
  String _pcmPath = "", _wavPath = "";

  int _actualSampleRate = 0;

  bool showLikeLoading = false;

  @override
  void initState() {
    super.initState();
    spread = widget.childSize;
    spread1 = widget.childSize;
    recordingType = widget.defaultRecordingType;
    WidgetsBinding.instance.addPostFrameCallback((Duration timeStamp) {
      if(!QuizPlayConfig.of(context).isDemo){
        initData();
      }
      
    });
  }

  double calculateSpread() {
    // 基于iOS Recorder.swift中的实际振幅范围：-160.0dB（安静）到 0.0dB（最大音量）
    // 实际使用时，我们关注的时候是人声范围，大约在 -60dB 到 -10dB 之间
    // 将分贝值限制在 -60 到 0 之间
    double clampedDb = waveAmplitude.clamp(-60.0, 0.0);

    // 将负分贝值映射到0-1的比例（接近0表示声音大，接近-60表示声音小）
    double normalizedRatio = (clampedDb + 60) / 60;

    // 将比例应用到波纹大小计算上
    double spread = widget.childSize + (widget.spreadSize - widget.childSize) * normalizedRatio;

    // 确保spread不小于childSize且不大于spreadSize
    return spread.clamp(widget.childSize, widget.spreadSize);
  }

  Future<void> startRecord({void Function()? onStart}) async {
    if (isLoading) return;
    isLoading = true;
    if (QuizPlayConfig.of(context).isDemo) {
      if (defaultTargetPlatform == TargetPlatform.windows) {
        isLoading = false;
      }
      return;
    }
    if (isEnableRecord) {
      isEnableRecord = false;
      await startRecordSpeek();
      onStart?.call();
    } else {
      timer?.cancel();
      await stopARecord();
      isEnableRecord = true;
    }
  }

  Future<void> startRecordSpeek() async {
    if(widget.isPause) return;
    if (QuizPlayConfig.of(context).isDemo) {
      safeSetState(() {
        recordingType = 1;
      });
      return;
    }
    timer?.cancel();

    try {
      bool started = false;
      try {
        await RecordingServerUtils.instance.startRecord(
          context: context,
          onStart: (pcmPath, wavPath, sampleRate, channels) {
            _actualSampleRate = sampleRate;
            _pcmPath = pcmPath;
            _wavPath = wavPath;
            started = true;
          },
        );
        
      } catch (_) {
        
      }
      
      if (defaultTargetPlatform == TargetPlatform.windows && !started) {
        safeSetState(() {
          recordingType = 0;
        });
        isLoading = false;
        isEnableRecord = true;
        widget.onStartTalking?.call(false);
        return;
      }

      safeSetState(() {
        recordingType = 1;
      });

      widget.onStartTalking?.call(true);

      timer = Timer.periodic(const Duration(seconds: 10), (t) {
        t.cancel();
        stopARecord();
      });

      isLoading = false;
    } on PlatformException catch (e) {
      safeSetState(() {
        recordingType = 0;
      });
      if (e.details != null) {
        ToastUtils.showToast(e.details!);
      }
    } catch (e) {
      safeSetState(() {
        recordingType = 0;
      });
      ToastUtils.showToast("无法录音");
    }
  }


  // 停止录音
  Future<void> stopARecord() async {
    if (QuizPlayConfig.of(context).isDemo) {
      isLoading = false;
      recordingType = 0;
      isEnableRecord = true;
      return;
    }
  
    timer?.cancel();
    spread = widget.childSize;
    spread1 = widget.childSize;
    waveAmplitude = 0;
    widget.onStartTalking?.call(false);
  
    try {
      
      final String? res = await RecordingServerUtils.instance.stopARecord();
      debugPrint("录音文件路径:$res");
      
      
      if (ObjectUtil.isEmpty(res)) {
        // 停止录音后返回音频路径
        safeSetState(() {
          isLoading = false;
          recordingType = 0;
          isEnableRecord = true;
        });
        widget.onEvalCallback?.call(_pcmPath, _wavPath, _actualSampleRate);
      }
    } catch (e) {
      safeSetState(() {
        isLoading = false;
        recordingType = 0;
        isEnableRecord = true;
      });
      widget.onStartTalking?.call(false);
      if (mounted) widget.onResult?.call(true);
    }
  }

  /// 单纯停止录音， 用作暂停
  Future<void> stopARecordOnly() async {
    timer?.cancel();
    spread = widget.childSize;
    spread1 = widget.childSize;
    showLikeLoading = false;
    waveAmplitude = 0;
    recordingType = 0;
    isLoading = false;
    isEnableRecord = true;
    _globalKey.currentState?.controller?.reset();
    await RecordingServerUtils.instance.stopARecord();
    widget.onStartTalking?.call(false);
    if (mounted) setState(() {});
  }


  //  评测完成
  void handleEvalCompleted(bool needLike) {
    if (needLike) {
      complete = true;
      _globalKey.currentState?.controller?.reset();
      _globalKey.currentState?.controller?.forward();
    } else {
      complete = false;
      _globalKey.currentState?.controller?.reset();
    }

    timer?.cancel();
    spread = widget.childSize;
    spread1 = widget.childSize;
    waveAmplitude = 0;

    safeSetState(() {
      isLoading = false;
      recordingType = 0;
      isEnableRecord = true;
    });
    widget.onStartTalking?.call(false);
  }

  /// 重置动画状态
  /// 在切换到下一题前调用，确保点赞动画效果完全重置
  void resetAnimationState() {
    // 重置动画状态
    complete = false;
    spread = widget.childSize;
    spread1 = widget.childSize;
    waveAmplitude = 0;

    // 重置状态变量
    safeSetState(() {
      recordingType = 0;
      isLoading = false;
      isEnableRecord = true;
    });

    // 如果需要，可以重置LikeButton状态
    _globalKey.currentState?.controller?.reset();
  }

  // 在initData方法中添加iOS音频会话准备
  Future<void> initData() async {
    if (QuizPlayConfig.of(context).isDemo) {
      isLoading = false;
      return;
    }
  
    recordProgressListener = RecordingServerUtils.instance.waveAmplitudeStreamController.stream.listen((double data) {
      waveAmplitude = data;
      spreadFlag = true;
      spreadFlag1 = true;
  
      if (waveAmplitude > -50) {
        spread = calculateSpread();
        safeSetState(() {});
      }
  
      if (waveAmplitude > -35) {
        Future.delayed(const Duration(milliseconds: 150), () {
          spread1 = calculateSpread();
          safeSetState(() {});
        });
      }
    });
  
    isLoading = false;
  }
  

  void startLikeLoading(bool type) {
    safeSetState(() {
      showLikeLoading = type;
    });
  }

  @override
  void dispose() {
    recordProgressListener?.cancel();
    _streamSubscription?.cancel();
    timer?.cancel();
    
    // 由于 RecordingServerUtils 在 quiz_play 销毁时会重置，此处不需要强制 await，
    // RecordingServerUtils.instance.stopARecord(); 内部会处理好关闭逻辑
    RecordingServerUtils.instance.stopARecord();
    
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: widget.spreadSize,
      height: widget.spreadSize,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedContainer(
            duration: Duration(milliseconds: spreadFlag ? 250 : 500),
            width: spread,
            height: spread,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: recordingType == 0 ? null : widget.themeColor.withOpacity(0.1),
            ),
            onEnd: () {
              spreadFlag = false;
              spread = widget.childSize;
              if (mounted) setState(() {});
            },
          ),
          AnimatedContainer(
            duration: Duration(milliseconds: spreadFlag1 ? 400 : 700),
            width: spread1,
            height: spread1,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: recordingType == 0 ? null : widget.themeColor.withOpacity(0.1),
            ),
            onEnd: () {
              spreadFlag1 = false;
              spread1 = widget.childSize;
              if (mounted) setState(() {});
            },
          ),
          buildWidget(),
        ],
      ),
    );
  }

  Widget buildWidget() {
    Color color = Colors.transparent;
    if (recordingType == 1) {
      color = widget.themeColor.withOpacity(0.0);
      if (waveAmplitude >= 20) {
        double wa = waveAmplitude.clamp(20, 90);
        double o = (wa - 20) / (90 - 20);
        color = Colors.white.withOpacity(o);
      }
      // color = Colors.white;
    }

    final Widget likeButton = LikeButton(
      key: _globalKey,
      size: widget.childSize,
      isLiked: complete,
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      likeCountPadding: EdgeInsets.zero,
      likeBuilder: (isLiked) {
        Widget contentBody = Container();
        if (showLikeLoading) {
          contentBody = Container(
            key: const ValueKey("showLikeLoading"),
            width: widget.childSize,
            height: widget.childSize,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
            ),
            child: SizedBox(
              width: widget.childSize / 2,
              height: widget.childSize / 2,
              child: RefreshProgressIndicator(
                color: Colors.blue,
                elevation: 0,
                strokeWidth: 5.wMin,
                backgroundColor: Colors.white,
                indicatorPadding: EdgeInsets.zero,
                indicatorMargin: EdgeInsets.zero,
              ),
            ),
          );
        } else {
          if (isLiked) {
            contentBody = Container(
              width: widget.childSize,
              height: widget.childSize,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.green,
              ),
              child: Icon(
                Icons.check,
                key: ValueKey(isLiked),
                size: widget.childSize / 2,
                color: Colors.white,
              ),
            );
          } else {
            contentBody = AnimatedContainer(
              key: ValueKey(isLiked),
              duration: const Duration(milliseconds: 100),
              width: widget.childSize,
              height: widget.childSize,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color,
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                transitionBuilder: (child, animation) {
                  return ScaleTransition(scale: animation, child: child);
                },
                child: _buildIconWidget(),
              ),
            );
          }
        }

        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          transitionBuilder: (child, animation) {
            return ScaleTransition(scale: animation, child: child);
          },
          child: contentBody,
        );
      },
      onTap: (isLiked) async {
        if (recordingType == 0) return false;
        startRecord();
        return false;
      },
    );
    if (widget.testId == null || widget.testId!.isEmpty) return likeButton;
    return TestBoxWidget(id: widget.testId!, label: widget.testLabel, child: likeButton);
  }

  Widget _buildIconWidget() {
    if (recordingType == 0) {
      return Icon(
        Icons.mic_off_rounded,
        key: ValueKey(recordingType),
        size: widget.iconSize,
        color: Colors.grey,
      );
    } else if (recordingType == 1) {
      return Icon(
        Icons.mic,
        key: ValueKey(recordingType),
        size: widget.iconSize,
        color: Colors.blue,
      );
    } else {
      return Icon(
        Icons.mic_none,
        key: ValueKey(recordingType),
        size: widget.iconSize,
        color: Colors.blue,
      );
    }
  }
}
