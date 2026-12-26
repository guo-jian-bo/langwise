
import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:media_kit_video/media_kit_video_controls/media_kit_video_controls.dart' as media_kit_video_controls;

class VideoPlayerCustomWidget extends StatefulWidget {
  /// 视频质量
  final FilterQuality filterQuality;

  /// 自定义控制widget
  final Widget Function(VideoState)? controls;

  /// 视窗宽度
  final double? width;

  /// 视窗高度
  final double? height;

  /// 视窗的填充
  final BoxFit fit;

  /// 背景颜色用于填充视频背景
  final Color fill;

  /// 视窗对齐方式
  final Alignment alignment;

  /// 视窗的首选纵横比
  final double? aspectRatio;

  /// 播放视频时是否获取唤醒锁
  final bool wakelock;

  /// 应用程序进入后台模式时是否暂停视频
  final bool pauseUponEnteringBackgroundMode;

  /// 应用程序进入前台模式时是否恢复视频
  ///
  /// 此属性仅在 [pauseUponEnterfaceBackgroundMode] 为“true”时适用
  final bool resumeUponEnteringForegroundMode;

  /// 字幕的配置，例如[TextStyle]和填充等
  final SubtitleViewConfiguration subtitleViewConfiguration;

  /// 当[Video]进入全屏时调用的回调
  final Future<void> Function() onEnterFullscreen;

  /// 当[Video]退出全屏时调用的回调
  final Future<void> Function() onExitFullscreen;

  /// 视频播放器
  final Player? player;

  /// 控制器回调
  final void Function(VideoController controller)? onController;

  const VideoPlayerCustomWidget({
    super.key, 
    this.filterQuality = FilterQuality.low, 
    this.player,
    this.controls = media_kit_video_controls.AdaptiveVideoControls,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
    this.fill = const Color(0xFF000000),
    this.alignment = Alignment.center,
    this.aspectRatio,
    this.wakelock = true,
    this.pauseUponEnteringBackgroundMode = true,
    this.resumeUponEnteringForegroundMode = false,
    this.subtitleViewConfiguration = const SubtitleViewConfiguration(),
    this.onEnterFullscreen = defaultEnterNativeFullscreen,
    this.onExitFullscreen = defaultExitNativeFullscreen,
    this.onController,
  });

  @override
  State<VideoPlayerCustomWidget> createState() => _VideoPlayerCustomWidgetState();
}

class _VideoPlayerCustomWidgetState extends State<VideoPlayerCustomWidget> {
  late final Player _player;
  late final VideoController _controller;
  late final bool _ownsPlayer;

  @override
  void initState() {
    super.initState();
    _ownsPlayer = widget.player == null;
    _player = widget.player ?? Player();

    _controller = VideoController(_player);

    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      widget.onController?.call(_controller);
    });

  }

  @override
  void dispose() {
    if (_ownsPlayer) {
      _player.dispose();
    }
    super.dispose();
  }


  @override
  Widget build(BuildContext context) {
    return Video(
      controller: _controller,
      width: widget.width,
      height: widget.height,
      fill: widget.fill,
      alignment: widget.alignment,
      aspectRatio: widget.aspectRatio,
      filterQuality: widget.filterQuality,
      controls: widget.controls,
      wakelock: widget.wakelock,
      pauseUponEnteringBackgroundMode: widget.pauseUponEnteringBackgroundMode,
      resumeUponEnteringForegroundMode: widget.resumeUponEnteringForegroundMode,
      subtitleViewConfiguration: widget.subtitleViewConfiguration,
      onEnterFullscreen: widget.onEnterFullscreen,
      onExitFullscreen: widget.onExitFullscreen,
    );
  }
}