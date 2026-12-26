
import 'dart:ui';

import 'package:bot_toast/bot_toast.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/svg.dart';
import 'package:ui_essentials/ui_essentials.dart';

import '../enums/enums.dart';
import 'player_controller_progress_widget.dart';
import 'tap_scale_widget.dart';


class PlayerControllerStyle{
  Color cFeedbackInfoBackground;
  Color cSurfaceBrand;
  Color cSurfacePlayerBackground;
  Color cSurfaceLayerElevated;
  Color cSurfacePlayerOverlay;
  Color cBorderDark;
  Color cTextPrimary;
  Color cTextSecondary;
  Color cTextTertiary;
  Color cTextBrand;
  Color cBorderPrimary;
  Color cBorderDefault;

  PlayerControllerStyle({
    this.cFeedbackInfoBackground = const Color(0x3338BDF8),
    this.cSurfaceBrand = const Color(0xFF38BDF8),
    this.cSurfacePlayerBackground = const Color(0x4D000000),
    this.cSurfaceLayerElevated = const Color(0x1AFFFFFF),
    this.cSurfacePlayerOverlay = const Color(0xD9000000),
    this.cBorderDark = const Color(0x33FFFFFF),
    this.cTextPrimary = const Color(0xFFFFFFFF),
    this.cTextSecondary = const Color(0xFFE8EDF4),
    this.cTextTertiary = const Color(0xFFACB5BC),
    this.cTextBrand = const Color(0xFF38BDF8),
    this.cBorderPrimary = const Color(0xFF303335),
    this.cBorderDefault = const Color(0x26FFFFFF),
  });
}


/// 播放控制
class PlayerControllerConfig{
  /// 是否播放
  bool isPlaying;

  /// 是否显示播放进度条
  bool isShowProgress;

  /// 资源时长
  Duration? duration;

  /// 播放进度时长
  Duration? position;

  /// 是否显示上一曲下一曲
  bool isShowPreviousNext;

  /// 是否显示上一句下一句
  bool isShowPreviousNextSentence;

  /// 暂停/播放回调
  void Function(bool playing)? onPlayPause;

  /// 播放进度回调
  void Function(Duration position)? onSeek;

  /// 上一曲下一曲的回调
  void Function(PlayerControllerDirection direction)? onPreviousNext;

  /// 上一句下一句的回调
  void Function(PlayerControllerDirection direction)? onPreviousNextSentence;

  /// 是否是AB复读
  bool isABRepeat;

  /// AB复读开始时间
  Duration abRepeatStartPosition;

  /// AB复读结束时间
  Duration abRepeatEndPosition;

  PlayerControllerConfig({
    required this.isPlaying,
    this.isShowProgress = true,
    this.duration,
    this.position,
    this.isShowPreviousNext = true,
    this.isShowPreviousNextSentence = false,
    this.onPlayPause,
    this.onSeek,
    this.onPreviousNext,
    this.onPreviousNextSentence,
    this.isABRepeat = false,
    this.abRepeatStartPosition = Duration.zero,
    this.abRepeatEndPosition = Duration.zero,
  });
}

/// 收藏配置
class PlayerControllerFavoriteConfig{
  /// 是否显示收藏按钮
  bool isShowFavorite;
  /// 是否收藏
  bool isFavorite;
  /// 收藏回调
  void Function(bool favorite)? onFavorite;

  PlayerControllerFavoriteConfig({
    this.isShowFavorite = false,
    this.isFavorite = false,
    this.onFavorite,
  });
}

/// 下载配置
class PlayerControllerDownloadConfig{
  /// 是否显示下载按钮
  bool isShowDownload;
  /// 下载回调
  void Function()? onTap;

  PlayerControllerDownloadConfig({
    this.isShowDownload = false,
    this.onTap,
  });
}

/// 音量配置
class PlayerControllerVolumeConfig{
  /// 是否显示音量按钮
  bool isShowVolume;
  /// 音量 0 - 100
  int volume;
  /// 音量回调
  void Function(int volume)? onVolumeChange;

  PlayerControllerVolumeConfig({
    this.isShowVolume = false,
    this.volume = 100,
    this.onVolumeChange,
  });
}

/// 填充方式
class PlayerControllerFitConfig{
  /// 是否显示填充方式按钮
  bool isShowFit;
  /// 填充方式
  VideoFitEnum fitEnum;
  /// 填充方式回调
  void Function(VideoFitEnum fit)? onFitChange;

  PlayerControllerFitConfig({
    this.isShowFit = false,
    this.fitEnum = VideoFitEnum.contain,
    this.onFitChange,
  });
}



/// 倍速配置
class PlayerControllerSpeedMultiplierConfig{
  /// 是否显示倍速按钮
  bool isShowSpeedMultiplier;
  /// 倍速列表
  List<double> speedList;

  /// 倍速 0.5 - 2.0
  double speedMultiplier;
  /// 倍速回调
  void Function(double speedMultiplier)? onSpeedMultiplierChange;

  PlayerControllerSpeedMultiplierConfig({
    this.isShowSpeedMultiplier = false,
    this.speedList = const [0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0],
    this.speedMultiplier = 1.0,
    this.onSpeedMultiplierChange,
  });
}

/// 字幕显示配置
class PlayerControllerSubtitleConfig{
  /// 是否显示字幕配置按钮
  bool isShowSubtitle;
  /// 字幕显示方式
  LangPreference langPreference;
  /// 字幕字号
  FontSizeEnum fontSize;
  /// 字幕显示方式回调
  void Function(LangPreference langPreference)? onSubtitleChange;
  /// 字幕显示回调回调
  void Function(FontSizeEnum fontSizeEnum)? onSubtitleFontSizeChange;

  PlayerControllerSubtitleConfig({
    this.isShowSubtitle = false,
    this.langPreference = LangPreference.bilingual,
    this.fontSize = FontSizeEnum.standard,
    this.onSubtitleChange,
    this.onSubtitleFontSizeChange,
  });
}

/// 定时配置
class PlayerControllerDurationConfig{
  /// 是否显示定时按钮
  bool isShowDuration;
  /// 定时时间
  PlayerTimingEnum timing;
  /// 剩余时长文本
  String? remainingTimeText;
  /// 定时回调
  void Function(PlayerTimingEnum timing)? onDurationChange;

  PlayerControllerDurationConfig({
    this.isShowDuration = false,
    this.timing = PlayerTimingEnum.close,
    this.remainingTimeText,
    this.onDurationChange,
  });
}

/// 播放模式配置
class PlayerControllerModeConfig{
  /// 是否显示播放模式按钮
  bool isShowMode;
  /// 播放模式
  PlayerModeEnum mode;
  /// 循环次数
  int loopCount;
  /// 默认模式列表
  List<PlayerModeEnum> defaultModeList;
  /// 循环次数数组
  List<int> loopCountList;
  /// 播放模式回调
  void Function(PlayerModeEnum mode)? onModeChange;
  /// 循环次数回调
  void Function(int loopCount)? onLoopCountChange;

  PlayerControllerModeConfig({
    this.isShowMode = false,
    this.mode = PlayerModeEnum.single,
    this.defaultModeList = const [PlayerModeEnum.single, PlayerModeEnum.list, PlayerModeEnum.random, PlayerModeEnum.singleLoop],
    this.loopCountList = const [1, 2, 3, 4, 5],
    this.onModeChange,
    this.loopCount = 1,
    this.onLoopCountChange,
  });
}

/// 列表配置
class PlayerControllerListConfig{
  /// 是否显示列表按钮
  bool isShowList;
  /// 列表回调
  void Function()? onListShow;

  PlayerControllerListConfig({
    this.isShowList = true,
    this.onListShow,
  });
}



class PlayerControllerWidget extends StatefulWidget { 
  /// 样式
  final PlayerControllerStyle style;
  /// 播放配置
  final PlayerControllerConfig playerConfig;
  /// 收藏配置
  final PlayerControllerFavoriteConfig? favoriteConfig;
  /// 下载配置
  final PlayerControllerDownloadConfig? downloadConfig;
  /// 音量配置
  final PlayerControllerVolumeConfig? volumeConfig;
  /// 填充方式配置
  final PlayerControllerFitConfig? fitConfig;
  /// 倍速配置
  final PlayerControllerSpeedMultiplierConfig? speedMultiplierConfig;
  /// 字幕显示配置
  final PlayerControllerSubtitleConfig? subtitleConfig;
  /// 定时配置
  final PlayerControllerDurationConfig? durationConfig;
  /// 播放模式配置
  final PlayerControllerModeConfig? modeConfig;
  /// 列表配置
  final PlayerControllerListConfig? listConfig;
  /// 自定义中间widget
  final Widget? customCenterWidget;


  /// 播放器附着弹窗显示状态回调（true: 显示中, false: 已关闭）
  final void Function(bool visible)? onPopupVisibilityChanged;
  
  PlayerControllerWidget({
    super.key, 
    PlayerControllerStyle? style,
    required this.playerConfig, 
    this.favoriteConfig,
    this.downloadConfig,
    this.volumeConfig,
    this.fitConfig,
    this.speedMultiplierConfig,
    this.subtitleConfig,
    this.durationConfig,
    this.modeConfig,
    this.listConfig,
    this.onPopupVisibilityChanged,
    this.customCenterWidget,
  }) : style = style ?? PlayerControllerStyle();

  @override
  State<PlayerControllerWidget> createState() => _PlayerControllerWidgetState();
}

class _PlayerControllerWidgetState extends State<PlayerControllerWidget> {
  int _seekPositionMs = 0;
  bool _isSeeking = false;
  final FocusNode _keyboardFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _syncPositionFromWidget();
  }

  @override
  void dispose() {
    _keyboardFocusNode.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant PlayerControllerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_isSeeking) return;
    if (oldWidget.playerConfig.position != widget.playerConfig.position || oldWidget.playerConfig.duration != widget.playerConfig.duration) {
      _syncPositionFromWidget();
    }
   }

  /// 同步播放位置
  void _syncPositionFromWidget() {
    final int durationMs = widget.playerConfig.duration?.inMilliseconds??0;
    final int positionMs = widget.playerConfig.position?.inMilliseconds??0;
    final int maxMs = durationMs < 0 ? 0 : durationMs;
    final int safePositionMs = positionMs.clamp(0, maxMs);
    _seekPositionMs = safePositionMs;
  }

  void _notifyPopupVisibility(bool visible){
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.onPopupVisibilityChanged?.call(visible);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: _keyboardFocusNode,
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent) {
          if (event.logicalKey == LogicalKeyboardKey.space) {
            widget.playerConfig.onPlayPause?.call(!widget.playerConfig.isPlaying);
            return KeyEventResult.handled;
          }

          if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
            final int durationMs = widget.playerConfig.duration?.inMilliseconds??0;
            final int maxMs = durationMs < 0 ? 0 : durationMs;
            final int nextPositionMs = (_seekPositionMs - 5000).clamp(0, maxMs);
            _seekPositionMs = nextPositionMs;
            widget.playerConfig.onSeek?.call(Duration(milliseconds: nextPositionMs));
            if(mounted) setState(() {});
            return KeyEventResult.handled;
          }

          if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
            final int durationMs = widget.playerConfig.duration?.inMilliseconds??0;
            final int maxMs = durationMs < 0 ? 0 : durationMs;
            final int nextPositionMs = (_seekPositionMs + 5000).clamp(0, maxMs);
            _seekPositionMs = nextPositionMs;
            widget.playerConfig.onSeek?.call(Duration(milliseconds: nextPositionMs));
            if(mounted) setState(() {});
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () {
          if(!_keyboardFocusNode.hasFocus){
            _keyboardFocusNode.requestFocus();
          }
        },
        child: Container(
          height: 104.wMin + (widget.playerConfig.isShowProgress ? 44.wMin : 0),
          color: Colors.transparent,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildTimeProgressWidget(),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 60.wMin),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 5.wMin, sigmaY: 5.wMin),
                    child: Container(
                      height: 104.wMin,
                      width: double.infinity,
                      padding: EdgeInsets.symmetric(horizontal: 24.wMin),
                      decoration: BoxDecoration(
                        color: widget.style.cSurfacePlayerBackground,
                        border: Border.all(width: 1.wMin, color: widget.style.cBorderDark),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                
                          Positioned.fill(
                            child: Row(
                              children: [
                                _buildPreviousNextButton(PlayerControllerDirection.previous),
                                _buildPreviousNextSentenceButton(PlayerControllerDirection.previous),
                                _buildPlayButton(),
                                _buildPreviousNextSentenceButton(PlayerControllerDirection.next),
                                _buildPreviousNextButton(PlayerControllerDirection.next),
                                SizedBox(width: 40.wMin),
                                _buildTimeProgressTextWidget(),
                                const Spacer(),
                                _buildFavoriteButton(),
                                _buildDownloadButton(),
                                _buildVolumeButton(),
                                _buildFitButton(),
                                _buildSpeedMultiplierButton(),
                                _buildSubtitleButton(),
                                _buildDurationButton(),
                                _buildModeButton(),
                                _buildListButton(),
                              ],
                            ),
                          ),

                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              widget.customCenterWidget??const SizedBox(),
                            ],
                          ),
                
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 播放按钮
  Widget _buildPlayButton(){
    return TapScaleWidget(
      onTap: () {
        _notifyPopupVisibility(false);
        widget.playerConfig.onPlayPause?.call(!widget.playerConfig.isPlaying);
      },
      sclae: 1.05,
      child: Container(
        width: 80.wMin,
        height: 80.wMin,
        color: Colors.transparent,
        alignment: Alignment.center,
        child: SvgPicture.asset(
          widget.playerConfig.isPlaying ? "assets/svg/icon_player_pause.svg" : "assets/svg/icon_player_play.svg",
          package: "video_player",
          width: 80.wMin,
          colorFilter: ColorFilter.mode(widget.style.cTextPrimary, BlendMode.srcIn),
        ),
      ),
    );
  }

  /// 上一曲下一曲按钮
  Widget _buildPreviousNextButton(PlayerControllerDirection direction){
    if(!widget.playerConfig.isShowPreviousNext) return const SizedBox();

    String svg = "assets/svg/icon_previous_track.svg";
    if(direction == PlayerControllerDirection.next){
      svg = "assets/svg/icon_next_track.svg";
    }

    return TapScaleWidget(
      onTap: () {
        _notifyPopupVisibility(false);
        widget.playerConfig.onPreviousNext?.call(direction);
      },
      sclae: 1.05,
      child: Container(
        width: 66.wMin,
        height: 66.wMin,
        color: Colors.transparent,
        alignment: Alignment.center,
        child: SvgPicture.asset(
          svg,
          package: "video_player",
          width: 40.wMin,
          colorFilter: ColorFilter.mode(widget.style.cTextPrimary, BlendMode.srcIn),
        ),
      ),
    );
  }

  /// 上一句下一句按钮
  Widget _buildPreviousNextSentenceButton(PlayerControllerDirection direction){
    if(!widget.playerConfig.isShowPreviousNextSentence) return const SizedBox();

    return TapScaleWidget(
      onTap: () {
        _notifyPopupVisibility(false);
        widget.playerConfig.onPreviousNextSentence?.call(direction);
      },
      sclae: 1.03,
      child: Container(
        height: 66.wMin,
        alignment: Alignment.center,
        color: Colors.transparent,
        padding: EdgeInsets.symmetric(horizontal: 16.wMin),
        child: Text(
          direction == PlayerControllerDirection.previous ? "上一句" : "下一句",
          style: TextStyle(
            color: widget.style.cTextPrimary,
            fontSize: 20.wMin,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }


  /// icon按钮
  Widget _buldIconButtonWidget(String svg){
    return Container(
      width: 60.wMin,
      height: 60.wMin,
      color: Colors.transparent,
      alignment: Alignment.center,
      child: SvgPicture.asset(
        svg,
        package: "video_player",
        width: 40.wMin,
        colorFilter: ColorFilter.mode(widget.style.cTextPrimary, BlendMode.srcIn),
      ),
    );
  }

  /// 将毫秒转换为分秒
  static String _convertMillisecondsToMinSec(int milliseconds) {
    int seconds = milliseconds ~/ 1000;  // 用整除得到秒数
    if(seconds <= 0){
      return "00:00";
    }
    int minutes = seconds ~/ 60;  // 用整除得到分钟数
    int remainingSeconds = seconds % 60;  // 得到剩余的秒数
    
    // 使用字符串格式化，确保分钟和秒数为两位数
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }


  /// 时间进度文本
  Widget _buildTimeProgressTextWidget(){
    if(!widget.playerConfig.isShowProgress) return const SizedBox();
    String position = _convertMillisecondsToMinSec(_seekPositionMs);
    String duration = _convertMillisecondsToMinSec(widget.playerConfig.duration?.inMilliseconds??0);

    return Text(
      "$position / $duration",
      style: TextStyle(
        color: widget.style.cTextPrimary.withValues(alpha: 0.8),
        fontSize: 20.wMin,
        fontWeight: FontWeight.w400,
      ),
    );
  }



  /// 收藏按钮
  Widget _buildFavoriteButton(){
    if(widget.favoriteConfig == null) return const SizedBox();
    if(!widget.favoriteConfig!.isShowFavorite) return const SizedBox();
    return Container(
      margin: EdgeInsets.only(left: 8.wMin),
      child: TapScaleWidget(
        onTap: () async {
          _notifyPopupVisibility(false);
          widget.favoriteConfig!.onFavorite?.call(!widget.favoriteConfig!.isFavorite);
        },
        sclae: 1.08,
        child: Container(
          alignment: Alignment.center,
          width: 64.wMin,
          height: 64.wMin,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.transparent,
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            switchInCurve: Curves.easeOutBack,
            transitionBuilder: (child, animation) {

              final animWidget = child.key == ValueKey(widget.favoriteConfig!.isFavorite);
              if(animWidget){
                if(!widget.favoriteConfig!.isFavorite) return child;
                return ScaleTransition(
                  scale: animation,
                  child: child,
                );
              }

              if(widget.favoriteConfig!.isFavorite) return child;
              
              return ScaleTransition(
                scale: animation,
                child: FadeTransition(
                  opacity: animation,
                  child: child,
                ),
              );
              
            },
            child: SvgPicture.asset(
              widget.favoriteConfig!.isFavorite ? "assets/svg/icon_like.svg" : "assets/svg/icon_dislike.svg",
              package: "video_player",
              width: 40.wMin,
              key: ValueKey(widget.favoriteConfig!.isFavorite),
            ),
          ),
        ),
      ),
    );
  }

  /// 下载按钮
  Widget _buildDownloadButton(){
    if(widget.downloadConfig == null) return const SizedBox();
    if(widget.downloadConfig?.isShowDownload != true) return const SizedBox();
    return Container(
      margin: EdgeInsets.only(left: 8.wMin),
      child: TapScaleWidget(
        onTap: widget.downloadConfig?.onTap,
        sclae: 1.08,
        child: _buldIconButtonWidget("assets/svg/icon_download.svg"),
      ),
    );
  }



  /// 音量按钮
  Widget _buildVolumeButton(){
    if(widget.volumeConfig?.isShowVolume != true) return const SizedBox();
    
    return Container(
      margin: EdgeInsets.only(left: 16.wMin),
      child: Builder(
        builder: (context) {
          return TapScaleWidget(
            onTap: () {
              PlayerControllerDialog.showVolumeDialog(
                context: context,
                style: widget.style,
                volume: widget.volumeConfig?.volume??100,
                onVolumeChange: widget.volumeConfig?.onVolumeChange,
                onVisibilityChanged: _notifyPopupVisibility,
              );
            },
            sclae: 1.03,
            child: _buldIconButtonWidget(
              widget.volumeConfig!.volume == 0 ? "assets/svg/icon_player_horn_mute.svg" : "assets/svg/icon_player_horn.svg",
            ),
          );
        },
      ),
    );
  }

  /// 填充方式按钮
  Widget _buildFitButton(){
    if(widget.fitConfig?.isShowFit != true) return const SizedBox();
    return Container(
      margin: EdgeInsets.only(left: 16.wMin),
      child: Builder(
        builder: (ctx) {
          return TapScaleWidget(
            onTap: () {
              PlayerControllerDialog.showFitDialog(
                context: ctx,
                style: widget.style,
                fitEnum: widget.fitConfig?.fitEnum ?? VideoFitEnum.contain,
                onFitChange: widget.fitConfig?.onFitChange,
                onVisibilityChanged: _notifyPopupVisibility,
              );
            },
            sclae: 1.03,
            child: _buldIconButtonWidget("assets/svg/icon_fit.svg"),
          );
        },
      ),
    );

  }






  /// 倍速按钮
  Widget _buildSpeedMultiplierButton(){
    if(widget.speedMultiplierConfig?.isShowSpeedMultiplier != true) return const SizedBox();
    
    return Container(
      margin: EdgeInsets.only(left: 16.wMin),
      child: Builder(
        builder: (ctx) {
          return TapScaleWidget(
            onTap: () {
              PlayerControllerDialog.showSpeedMultiplierDialog(
                context: ctx,
                style: widget.style,
                speedList: widget.speedMultiplierConfig?.speedList ?? const [0.5, 0.75, 1.0, 1.25, 2.0],
                speedMultiplier: widget.speedMultiplierConfig?.speedMultiplier ?? 1.0,
                onSpeedMultiplierChange: widget.speedMultiplierConfig?.onSpeedMultiplierChange,
                onVisibilityChanged: _notifyPopupVisibility,
              );
            },
            sclae: 1.03,
            child: _buldIconButtonWidget("assets/svg/icon_speed_multiplier.svg"),
          );
        },
      ),
    );
  }

  /// 字幕显示按钮
  Widget _buildSubtitleButton(){
    if(widget.subtitleConfig?.isShowSubtitle != true) return const SizedBox();
    
    return Container(
      margin: EdgeInsets.only(left: 16.wMin),
      child: Builder(
        builder: (context) {
          return TapScaleWidget(
            onTap: () {
              PlayerControllerDialog.showSubtitleDialog(
                context: context,
                style: widget.style,
                langPreference: widget.subtitleConfig?.langPreference ?? LangPreference.bilingual,
                fontSize: widget.subtitleConfig?.fontSize ?? FontSizeEnum.standard,
                onSubtitleChange: widget.subtitleConfig?.onSubtitleChange,
                onSubtitleFontSizeChange: widget.subtitleConfig?.onSubtitleFontSizeChange,
                onVisibilityChanged: _notifyPopupVisibility,
              );
            },
            sclae: 1.03,
            child: _buldIconButtonWidget("assets/svg/icon_subtitle.svg"),
          );
        },
      ),
    );
  }

  /// 定时按钮
  Widget _buildDurationButton(){
    if(widget.durationConfig?.isShowDuration != true) return const SizedBox();
    
    return Container(
      margin: EdgeInsets.only(left: 16.wMin),
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Builder(
            builder: (context) {
              return TapScaleWidget(
                onTap: () {
                  PlayerControllerDialog.showDurationDialog(
                    context: context,
                    style: widget.style,
                    timing: widget.durationConfig?.timing ?? PlayerTimingEnum.close,
                    onTimingChange: widget.durationConfig?.onDurationChange,
                    onVisibilityChanged: _notifyPopupVisibility,
                  );
                },
                sclae: 1.03,
                child: _buldIconButtonWidget("assets/svg/icon_duration.svg"),
              );
            },
          ),
          Positioned(
            bottom: -10.wMin,
            child: IgnorePointer(
              ignoring: true,
              child: Visibility(
                visible: (widget.durationConfig?.isShowDuration == true) && (widget.durationConfig?.timing != PlayerTimingEnum.close),
                child: Text(
                  widget.durationConfig?.remainingTimeText ?? "",
                  style: TextStyle(
                    fontSize: 16.wMin,
                    color: widget.style.cTextSecondary,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
            ),
          ),

        ],
      ),
    );
  }

  /// 播放模式按钮
  Widget _buildModeButton(){
    if(widget.modeConfig?.isShowMode != true) return const SizedBox();
    
    return Container(
      margin: EdgeInsets.only(left: 16.wMin),
      child: Builder(
        builder: (context) {
          return TapScaleWidget(
            onTap: () {
              PlayerControllerDialog.showModeDialog(
                context: context,
                style: widget.style,
                mode: widget.modeConfig?.mode ?? PlayerModeEnum.list,
                defaultModeList: widget.modeConfig?.defaultModeList ?? const [PlayerModeEnum.single, PlayerModeEnum.list, PlayerModeEnum.random, PlayerModeEnum.singleLoop],
                /// 循环次数数组
                loopCountList: widget.modeConfig?.loopCountList ?? const [1, 2, 3, 4, 5],
                loopCount: widget.modeConfig?.loopCount ?? 0,
                onModeChange: widget.modeConfig?.onModeChange,
                onLoopCountChange: widget.modeConfig?.onLoopCountChange,
                onVisibilityChanged: _notifyPopupVisibility,
              );
            },
            sclae: 1.03,
            child: _buldIconButtonWidget(widget.modeConfig!.mode.icon),
          );
        },
      ),
    );
  }

  /// 列表按钮
  Widget _buildListButton(){
    if(widget.listConfig?.isShowList != true) return const SizedBox();
    
    return Container(
      margin: EdgeInsets.only(left: 16.wMin),
      child: TapScaleWidget(
        onTap: () {
          widget.listConfig?.onListShow?.call();
        },
        sclae: 1.03,
        child: _buldIconButtonWidget("assets/svg/icon_player_more.svg"),
      ),
    );
  }

  /// 播放进度条
  Widget _buildTimeProgressWidget(){
    if(!widget.playerConfig.isShowProgress) return const SizedBox();

    return PlayerControllerProgressWidget(
      style: widget.style,
      playerConfig: widget.playerConfig,
      seekPositionMs: _seekPositionMs,
      onChangeStart: (_) {
        _isSeeking = true;
      },
      onChanged: (value) {
        final int durationMs = widget.playerConfig.duration?.inMilliseconds??0;
        final int maxMs = durationMs < 0 ? 0 : durationMs;
        final int nextPositionMs = value.round().clamp(0, maxMs);
        _seekPositionMs = nextPositionMs;
        print(_seekPositionMs);
        widget.playerConfig.onSeek?.call(Duration(milliseconds: nextPositionMs));
        _notifyPopupVisibility(false);

        if(mounted) setState(() {});
      },
      onChangeEnd: (_) {
        _isSeeking = false;
      },
    );
  }

  
}


class PlayerControllerDialog{

  /// 显示音量弹窗
  static void showVolumeDialog({
    required BuildContext context,
    PlayerControllerStyle? style,
    int volume = 100,
    void Function(int volume)? onVolumeChange,
    void Function(bool visible)? onVisibilityChanged,
  }){
    onVisibilityChanged?.call(true);
    BotToast.showAttachedWidget(
      targetContext: context,
      preferDirection: PreferDirection.topCenter,
      verticalOffset: 52.wMin,
      allowClick: false,
      attachedBuilder: (cancelFunc) {
        return _DismissOnWindowChange(
          cancelFunc: cancelFunc,
          child: PlayerControllerDialogVolumeWidget(
            style: style,
            volume: volume,
            onVolumeChange: onVolumeChange,
          ),
        );
      },
      onClose: () {
        onVisibilityChanged?.call(false);
      },
    );
  }

  /// 显示填充方式弹窗
  static void showFitDialog({
    required BuildContext context,
    PlayerControllerStyle? style,
    VideoFitEnum fitEnum = VideoFitEnum.contain,
    void Function(VideoFitEnum fitEnum)? onFitChange,
    void Function(bool visible)? onVisibilityChanged,
  }){
    onVisibilityChanged?.call(true);
    BotToast.showAttachedWidget(
      targetContext: context,
      preferDirection: PreferDirection.topCenter,
      verticalOffset: 52.wMin,
      allowClick: false,
      attachedBuilder: (cancelFunc) {
        return _DismissOnWindowChange(
          cancelFunc: cancelFunc,
          child: PlayerControllerDialogFitWidget(
            style: style,
            fitEnum: fitEnum,
            onFitChange: onFitChange,
          ),
        );
      },
      onClose: () {
        onVisibilityChanged?.call(false);
      },
    );
  }



  /// 显示倍速弹窗
  static void showSpeedMultiplierDialog({
    required BuildContext context,
    PlayerControllerStyle? style,
    List<double> speedList = const [0.5, 0.75, 1.0, 1.25, 2.0],
    double speedMultiplier = 1.0,
    void Function(double speedMultiplier)? onSpeedMultiplierChange,
    void Function(bool visible)? onVisibilityChanged,
  }){
    onVisibilityChanged?.call(true);
    BotToast.showAttachedWidget(
      targetContext: context,
      preferDirection: PreferDirection.topCenter,
      verticalOffset: 52.wMin,
      allowClick: false,
      attachedBuilder: (cancelFunc) {
        return _DismissOnWindowChange(
          cancelFunc: cancelFunc,
          child: PlayerControllerDialogSpeedMultiplierWidget(
            style: style,
            speedList: speedList,
            speedMultiplier: speedMultiplier,
            onSpeedMultiplierChange: onSpeedMultiplierChange,
          ),
        );
      },
      onClose: () {
        onVisibilityChanged?.call(false);
      },
    );
  }

  /// 显示字幕弹窗
  static void showSubtitleDialog({
    required BuildContext context,
    PlayerControllerStyle? style,
    LangPreference langPreference = LangPreference.bilingual,
    FontSizeEnum fontSize = FontSizeEnum.standard,
    void Function(LangPreference langPreference)? onSubtitleChange,
    void Function(FontSizeEnum fontSize)? onSubtitleFontSizeChange,
    void Function(bool visible)? onVisibilityChanged,
  }){
    onVisibilityChanged?.call(true);
    BotToast.showAttachedWidget(
      targetContext: context,
      preferDirection: PreferDirection.topCenter,
      verticalOffset: 52.wMin,
      allowClick: false,
      attachedBuilder: (cancelFunc) {
        return _DismissOnWindowChange(
          cancelFunc: cancelFunc,
          child: PlayerControllerDialogSubtitleWidget(
            style: style,
            langPreference: langPreference,
            fontSize: fontSize,
            onSubtitleChange: onSubtitleChange,
            onSubtitleFontSizeChange: onSubtitleFontSizeChange,
          ),
        );
      },
      onClose: () {
        onVisibilityChanged?.call(false);
      },
    );
  }

  /// 显示定时关闭弹窗
  static void showDurationDialog({
    required BuildContext context,
    PlayerControllerStyle? style,
    PlayerTimingEnum timing = PlayerTimingEnum.close,
    void Function(PlayerTimingEnum timing)? onTimingChange,
    void Function(bool visible)? onVisibilityChanged,
  }){
    onVisibilityChanged?.call(true);
    BotToast.showAttachedWidget(
      targetContext: context,
      preferDirection: PreferDirection.topCenter,
      verticalOffset: 52.wMin,
      allowClick: false,
      attachedBuilder: (cancelFunc) {
        return _DismissOnWindowChange(
          cancelFunc: cancelFunc,
          child: PlayerControllerDialogDurationWidget(
            style: style,
            timing: timing,
            onTimingChange: onTimingChange,
          ),
        );
      },
      onClose: () {
        onVisibilityChanged?.call(false);
      },
    );
  }

  /// 显示播放模式弹窗
  static void showModeDialog({
    required BuildContext context,
    PlayerControllerStyle? style,
    PlayerModeEnum mode = PlayerModeEnum.list,
    /// 默认模式列表
    List<PlayerModeEnum> defaultModeList = const [PlayerModeEnum.single, PlayerModeEnum.list, PlayerModeEnum.random, PlayerModeEnum.singleLoop],
    /// 循环次数数组
    List<int> loopCountList = const [1, 2, 3, 4, 5],
    int loopCount = 0,
    void Function(PlayerModeEnum mode)? onModeChange,
    void Function(int loopCount)? onLoopCountChange,
    void Function(bool visible)? onVisibilityChanged,
  }){
    onVisibilityChanged?.call(true);
    BotToast.showAttachedWidget(
      targetContext: context,
      preferDirection: PreferDirection.topCenter,
      verticalOffset: 52.wMin,
      allowClick: false,
      attachedBuilder: (cancelFunc) {
        return _DismissOnWindowChange(
          cancelFunc: cancelFunc,
          child: PlayerControllerDialogModeWidget(
            style: style,
            mode: mode,
            defaultModeList: defaultModeList,
            /// 循环次数数组
            loopCountList: loopCountList,
            loopCount: loopCount,
            onModeChange: onModeChange,
            onLoopCountChange: onLoopCountChange,
          ),
        );
      },
      onClose: () {
        onVisibilityChanged?.call(false);
      },
    );
  }


}

class _DismissOnWindowChange extends StatefulWidget {
  final CancelFunc cancelFunc;
  final Widget child;

  const _DismissOnWindowChange({
    required this.cancelFunc,
    required this.child,
  });

  @override
  State<_DismissOnWindowChange> createState() => _DismissOnWindowChangeState();
}

class _DismissOnWindowChangeState extends State<_DismissOnWindowChange> with WidgetsBindingObserver {
  bool _isDismissed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeMetrics() {
    _dismissDialog();
  }

  void _dismissDialog() {
    if (_isDismissed) return;
    _isDismissed = true;
    widget.cancelFunc.call();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}

class PlayerControllerDialogVolumeWidget extends StatefulWidget {
  final PlayerControllerStyle style;
  final int volume;
  final void Function(int volume)? onVolumeChange;
  PlayerControllerDialogVolumeWidget({
    super.key,
    PlayerControllerStyle? style,
    required this.volume,
    this.onVolumeChange,
  }) : style = style ?? PlayerControllerStyle();

  @override
  State<PlayerControllerDialogVolumeWidget> createState() => _PlayerControllerDialogVolumeWidgetState();
}

class _PlayerControllerDialogVolumeWidgetState extends State<PlayerControllerDialogVolumeWidget> {
  late int _volume;

  @override
  void initState() {
    super.initState();
    _volume = widget.volume.clamp(0, 100);
  }

  @override
  void didUpdateWidget(covariant PlayerControllerDialogVolumeWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.volume != widget.volume) {
      _volume = widget.volume.clamp(0, 100);
    }
  }

  void _updateVolume(int volume) {
    final int nextVolume = volume.clamp(0, 100);
    _volume = nextVolume;
    if(mounted) setState(() {});
    widget.onVolumeChange?.call(nextVolume);
  }

  void _updateVolumeFromDy(double dy, double height) {
    if (height <= 0) return;
    final double clampedDy = dy.clamp(0.0, height);
    final double ratio = 1 - (clampedDy / height);
    _updateVolume((ratio * 100).round());
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: Container(
        width: 80.wMin,
        height: 300.wMin,
        padding: EdgeInsets.symmetric(vertical: 20.wMin),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20.wMin),
          border: Border.all(width: 0.8.wMin, color: widget.style.cBorderPrimary),
          color: widget.style.cSurfacePlayerOverlay,
        ),
        child: Column(
          children: [

            Text(
              "$_volume",
              style: TextStyle(
                color: widget.style.cTextSecondary,
                fontSize: 20.wMin,
                fontWeight: FontWeight.w400,
              ),
            ),

            SizedBox(height: 12.wMin),

            Expanded(
              child: _buildSliderWidget(),
            ),

            SizedBox(height: 12.wMin),

            TapScaleWidget(
              onTap: () {
                _updateVolume(_volume == 0 ? 100 : 0);
              },
              sclae: 1.03,
              child: SvgPicture.asset(
                _volume == 0 ? "assets/svg/icon_player_horn_mute.svg" : "assets/svg/icon_player_horn.svg",
                package: "video_player",
                width: 40.wMin,
                colorFilter: ColorFilter.mode(widget.style.cTextPrimary, BlendMode.srcIn),
              ),
            ),

          ],
        ),
      ),
    );
  }

  Widget _buildSliderWidget(){
    return LayoutBuilder(
      builder: (context, constraints) {
        final double sliderHeight = constraints.maxHeight;
        final double thumbSize = 20.wMin;
        final double trackWidth = 8.wMin;
        final double progress = _volume / 100;
        final double thumbBottom = progress * (sliderHeight - thumbSize);

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (details) {
            _updateVolumeFromDy(details.localPosition.dy, sliderHeight);
          },
          onVerticalDragStart: (details) {
            _updateVolumeFromDy(details.localPosition.dy, sliderHeight);
          },
          onVerticalDragUpdate: (details) {
            _updateVolumeFromDy(details.localPosition.dy, sliderHeight);
          },
          child: Center(
            child: SizedBox(
              width: 28.wMin,
              height: sliderHeight,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Align(
                    alignment: Alignment.center,
                    child: Container(
                      width: trackWidth,
                      height: sliderHeight,
                      decoration: BoxDecoration(
                        color: widget.style.cSurfaceLayerElevated,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      width: trackWidth,
                      height: sliderHeight * progress,
                      decoration: BoxDecoration(
                        color: widget.style.cSurfaceBrand,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  Positioned(
                    left: (28.wMin - thumbSize) / 2,
                    bottom: thumbBottom,
                    child: Container(
                      width: thumbSize,
                      height: thumbSize,
                      decoration: BoxDecoration(
                        color: widget.style.cSurfaceBrand,
                        shape: BoxShape.circle,
                        border: Border.all(
                          width: 1.wMin,
                          color: widget.style.cBorderDark,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

}


class PlayerControllerDialogFitWidget extends StatefulWidget {
  final PlayerControllerStyle style;
  final VideoFitEnum fitEnum;
  final void Function(VideoFitEnum fitEnum)? onFitChange;
  PlayerControllerDialogFitWidget({
    super.key,
    PlayerControllerStyle? style,
    this.fitEnum = VideoFitEnum.contain,
    required this.onFitChange,
  }) : style = style ?? PlayerControllerStyle();

  @override
  State<PlayerControllerDialogFitWidget> createState() => _PlayerControllerDialogFitWidgetState();
}

class _PlayerControllerDialogFitWidgetState extends State<PlayerControllerDialogFitWidget> {
  VideoFitEnum _selectedFitEnum = VideoFitEnum.contain;

  @override
  void initState(){
    super.initState();
    _selectedFitEnum = widget.fitEnum;
  }

  @override
  void didUpdateWidget(covariant PlayerControllerDialogFitWidget oldWidget){
    super.didUpdateWidget(oldWidget);
    if(oldWidget.fitEnum != widget.fitEnum){
      _selectedFitEnum = widget.fitEnum;
      if(mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: Container(
        width: 240.wMin,
        padding: EdgeInsets.all(20.wMin),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20.wMin),
          border: Border.all(width: 0.8.wMin, color: widget.style.cBorderPrimary),
          color: widget.style.cSurfacePlayerOverlay,
        ),
        child: Column(
          spacing: 12.wMin,
          mainAxisSize: MainAxisSize.min,
          children: List.generate(VideoFitEnum.values.length, (index){

            VideoFitEnum fitEnum = VideoFitEnum.values[index];

            bool isSelected = fitEnum == _selectedFitEnum;

            return TapScaleWidget(
              onTap: () {
                if(isSelected) return;
                _selectedFitEnum = fitEnum;
                if(mounted) setState(() {});
                widget.onFitChange?.call(fitEnum);
              },
              sclae: 1.03,
              child: Container(
                height: 56.wMin,
                alignment: Alignment.centerLeft,
                padding: EdgeInsets.symmetric(horizontal: 16.wMin),
                width: double.infinity,
                decoration: BoxDecoration(
                  color: isSelected ? widget.style.cFeedbackInfoBackground : widget.style.cSurfaceLayerElevated,
                  borderRadius: BorderRadius.circular(12.wMin),
                ),
                child: Text(
                  fitEnum.name,
                  style: TextStyle(
                    fontSize: 24.wMin,
                    fontWeight: FontWeight.w500,
                    color: isSelected ? widget.style.cTextBrand : widget.style.cTextSecondary,
                  ),
                ),
              ),
            );

          }),
        ),
      ),
    );
  }
}





class PlayerControllerDialogSpeedMultiplierWidget extends StatefulWidget {
  final PlayerControllerStyle style;
  final double speedMultiplier;
  /// 倍速列表
  final List<double> speedList;
  final void Function(double speedMultiplier)? onSpeedMultiplierChange;
  PlayerControllerDialogSpeedMultiplierWidget({
    super.key,
    PlayerControllerStyle? style,
    required this.speedList,
    required this.speedMultiplier,
    required this.onSpeedMultiplierChange,
  }) : style = style ?? PlayerControllerStyle();

  @override
  State<PlayerControllerDialogSpeedMultiplierWidget> createState() => _PlayerControllerDialogSpeedMultiplierWidgetState();
}

class _PlayerControllerDialogSpeedMultiplierWidgetState extends State<PlayerControllerDialogSpeedMultiplierWidget> {

  double _selectedSpeedMultiplier = 1.0;

  @override
  void initState(){
    super.initState();
    _selectedSpeedMultiplier = widget.speedMultiplier;
  }

  @override
  void didUpdateWidget(covariant PlayerControllerDialogSpeedMultiplierWidget oldWidget){
    super.didUpdateWidget(oldWidget);
    if(oldWidget.speedMultiplier != widget.speedMultiplier){
      _selectedSpeedMultiplier = widget.speedMultiplier;
      if(mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {

    return Material(
      type: MaterialType.transparency,
      child: Container(
        width: 240.wMin,
        padding: EdgeInsets.all(20.wMin),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20.wMin),
          border: Border.all(width: 0.8.wMin, color: widget.style.cBorderPrimary),
          color: widget.style.cSurfacePlayerOverlay,
        ),
        child: Column(
          spacing: 12.wMin,
          mainAxisSize: MainAxisSize.min,
          children: List.generate(widget.speedList.length, (index){

            bool isSelected = widget.speedList[index] == _selectedSpeedMultiplier;

            return TapScaleWidget(
              onTap: () {
                if(isSelected) return;
                _selectedSpeedMultiplier = widget.speedList[index];
                if(mounted) setState(() {});
                widget.onSpeedMultiplierChange?.call(widget.speedList[index]);
              },
              sclae: 1.03,
              child: Container(
                height: 56.wMin,
                alignment: Alignment.centerLeft,
                padding: EdgeInsets.symmetric(horizontal: 16.wMin),
                width: double.infinity,
                decoration: BoxDecoration(
                  color: isSelected ? widget.style.cFeedbackInfoBackground : widget.style.cSurfaceLayerElevated,
                  borderRadius: BorderRadius.circular(12.wMin),
                ),
                child: Text(
                  "${widget.speedList[index]}x",
                  style: TextStyle(
                    fontSize: 24.wMin,
                    fontWeight: FontWeight.w500,
                    color: isSelected ? widget.style.cTextBrand : widget.style.cTextSecondary,
                  ),
                ),
              ),
            );

          }),
        ),
      ),
    );
  }
}


class PlayerControllerDialogSubtitleWidget extends StatefulWidget {
  final PlayerControllerStyle style;
  final LangPreference langPreference;
  final FontSizeEnum fontSize;
  final void Function(LangPreference langPreference)? onSubtitleChange;
  final void Function(FontSizeEnum fontSize)? onSubtitleFontSizeChange;
  
  PlayerControllerDialogSubtitleWidget({
    super.key, 
    PlayerControllerStyle? style,
    this.langPreference = LangPreference.bilingual, 
    this.fontSize = FontSizeEnum.standard, 
    this.onSubtitleChange, 
    this.onSubtitleFontSizeChange,
  }) : style = style ?? PlayerControllerStyle();

  @override
  State<PlayerControllerDialogSubtitleWidget> createState() => _PlayerControllerDialogSubtitleWidgetState();
}

class _PlayerControllerDialogSubtitleWidgetState extends State<PlayerControllerDialogSubtitleWidget> {

  LangPreference _selectedLangPreference = LangPreference.bilingual;
  FontSizeEnum _selectedFontSize = FontSizeEnum.standard;

  @override
  void initState(){
    super.initState();
    _selectedLangPreference = widget.langPreference;
    _selectedFontSize = widget.fontSize;
  }

  @override
  void didUpdateWidget(covariant PlayerControllerDialogSubtitleWidget oldWidget){
    super.didUpdateWidget(oldWidget);
    if(oldWidget.langPreference != widget.langPreference){
      _selectedLangPreference = widget.langPreference;
      if(mounted) setState(() {});
    }
    if(oldWidget.fontSize != widget.fontSize){
      _selectedFontSize = widget.fontSize;
      if(mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    
    return Material(
      type: MaterialType.transparency,
      child: Container(
        width: 368.wMin,
        padding: EdgeInsets.all(20.wMin),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20.wMin),
          border: Border.all(width: 0.8.wMin, color: widget.style.cBorderPrimary),
          color: widget.style.cSurfacePlayerOverlay,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "字幕",
              style: TextStyle(
                fontSize: 20.wMin,
                fontWeight: FontWeight.w400,
                color: widget.style.cTextTertiary,
              ),
            ),
            SizedBox(height: 12.wMin),
            GridView.builder(
              itemCount: LangPreference.values.length,
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12.wMin,
                crossAxisSpacing: 12.wMin,
                childAspectRatio: 150 / 56,
              ),
              itemBuilder: (context, index){
                return TapScaleWidget(
                  onTap: () {
                    if(_selectedLangPreference == LangPreference.values[index]) return;
                    _selectedLangPreference = LangPreference.values[index];
                    if(mounted) setState(() {});
                    widget.onSubtitleChange?.call(LangPreference.values[index]);
                  },
                  sclae: 1.03,
                  child: _buildItemWidget(LangPreference.values[index].name, _selectedLangPreference == LangPreference.values[index]),
                );
              },
            ),

            Container(
              height: 1.wMin,
              color: widget.style.cBorderDefault,
              margin: EdgeInsets.symmetric(vertical: 24.wMin),
            ),

            Text(
              "字号",
              style: TextStyle(
                fontSize: 20.wMin,
                fontWeight: FontWeight.w400,
                color: widget.style.cTextTertiary,
              ),
            ),
            SizedBox(height: 12.wMin),
            GridView.builder(
              itemCount: FontSizeEnum.values.length,
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12.wMin,
                crossAxisSpacing: 12.wMin,
                childAspectRatio: 150 / 56,
              ),
              itemBuilder: (context, index){
                return TapScaleWidget(
                  onTap: () {
                    if(_selectedFontSize == FontSizeEnum.values[index]) return;
                    _selectedFontSize = FontSizeEnum.values[index];
                    if(mounted) setState(() {});
                    widget.onSubtitleFontSizeChange?.call(_selectedFontSize);
                  },
                  sclae: 1.03,
                  child: _buildItemWidget(FontSizeEnum.values[index].name, _selectedFontSize == FontSizeEnum.values[index]),
                );
              },
            ),

          ],
        ),
      ),
    );
  }

  Widget _buildItemWidget(String text, bool isSelected){
    return Container(
      height: 56.wMin,
      alignment: Alignment.center,
      padding: EdgeInsets.symmetric(horizontal: 16.wMin),
      width: double.infinity,
      decoration: BoxDecoration(
        color: isSelected ? widget.style.cFeedbackInfoBackground : widget.style.cSurfaceLayerElevated,
        borderRadius: BorderRadius.circular(12.wMin),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 24.wMin,
          fontWeight: FontWeight.w500,
          color: isSelected ? widget.style.cTextBrand : widget.style.cTextSecondary,
        ),
      ),
    );
  }


}


class PlayerControllerDialogDurationWidget extends StatefulWidget {
  final PlayerControllerStyle style;
  final PlayerTimingEnum timing;
  final void Function(PlayerTimingEnum timing)? onTimingChange;
  PlayerControllerDialogDurationWidget({
    super.key,
    PlayerControllerStyle? style,
    required this.timing,
    this.onTimingChange,
  }) : style = style ?? PlayerControllerStyle();

  @override
  State<PlayerControllerDialogDurationWidget> createState() => _PlayerControllerDialogDurationWidgetState();
}

class _PlayerControllerDialogDurationWidgetState extends State<PlayerControllerDialogDurationWidget> {
  PlayerTimingEnum _selectedTiming = PlayerTimingEnum.close;

  @override
  void initState() {
    super.initState();
    _selectedTiming = widget.timing;
  }

  @override
  void didUpdateWidget(covariant PlayerControllerDialogDurationWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if(oldWidget.timing != widget.timing) {
      _selectedTiming = widget.timing;
      if(mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: Container(
        width: 240.wMin,
        padding: EdgeInsets.all(20.wMin),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20.wMin),
          border: Border.all(width: 0.8.wMin, color: widget.style.cBorderPrimary),
          color: widget.style.cSurfacePlayerOverlay,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "定时关闭",
              style: TextStyle(
                fontSize: 20.wMin,
                fontWeight: FontWeight.w400,
                color: widget.style.cTextTertiary,
              ),
            ),
            SizedBox(height: 12.wMin),
            Column(
              spacing: 12.wMin,
              mainAxisSize: MainAxisSize.min,
              children: List.generate(PlayerTimingEnum.values.length, (index){
            
                bool isSelected = PlayerTimingEnum.values[index] == _selectedTiming;
            
                return TapScaleWidget(
                  onTap: () {
                    if(isSelected) return;
                    _selectedTiming = PlayerTimingEnum.values[index];
                    if(mounted) setState(() {});
                    widget.onTimingChange?.call(_selectedTiming);
                  },
                  sclae: 1.03,
                  child: Container(
                    height: 56.wMin,
                    alignment: Alignment.centerLeft,
                    padding: EdgeInsets.symmetric(horizontal: 16.wMin),
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: isSelected ? widget.style.cFeedbackInfoBackground : widget.style.cSurfaceLayerElevated,
                      borderRadius: BorderRadius.circular(12.wMin),
                    ),
                    child: Text(
                      PlayerTimingEnum.values[index].name,
                      style: TextStyle(
                        fontSize: 24.wMin,
                        fontWeight: FontWeight.w500,
                        color: isSelected ? widget.style.cTextBrand : widget.style.cTextSecondary,
                      ),
                    ),
                  ),
                );
            
              }),
            ),
          ],
        ),
      ),
    );
  }
}



class PlayerControllerDialogModeWidget extends StatefulWidget {
  final PlayerControllerStyle style;
  final PlayerModeEnum mode;
  final List<PlayerModeEnum> defaultModeList;
  /// 循环次数数组
  final List<int> loopCountList;
  final void Function(PlayerModeEnum mode)? onModeChange;
  final int loopCount;
  final void Function(int loopCount)? onLoopCountChange;
  PlayerControllerDialogModeWidget({
    super.key, 
    PlayerControllerStyle? style,
    this.mode = PlayerModeEnum.list, 
    this.defaultModeList = const [PlayerModeEnum.single, PlayerModeEnum.list, PlayerModeEnum.random, PlayerModeEnum.singleLoop],
    /// 循环次数数组
    this.loopCountList = const [1, 2, 3, 4, 5],
    this.onModeChange, 
    this.loopCount = 1, 
    this.onLoopCountChange,
  }) : style = style ?? PlayerControllerStyle(); 

  @override
  State<PlayerControllerDialogModeWidget> createState() => _PlayerControllerDialogModeWidgetState();
}

class _PlayerControllerDialogModeWidgetState extends State<PlayerControllerDialogModeWidget> {

  PlayerModeEnum _selectedMode = PlayerModeEnum.list;
  int _selectedLoopCount = 1;

  @override
  void initState() {
    super.initState();
    _selectedMode = widget.mode;
    _selectedLoopCount = widget.loopCount;
  }

  @override
  void didUpdateWidget(covariant PlayerControllerDialogModeWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if(oldWidget.mode != widget.mode) {
      _selectedMode = widget.mode;
      if(mounted) setState(() {});
    }
    if(oldWidget.loopCount != widget.loopCount) {
      _selectedLoopCount = widget.loopCount;
      if(mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: Container(
        width: 368.wMin,
        padding: EdgeInsets.all(20.wMin),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20.wMin),
          border: Border.all(width: 0.8.wMin, color: widget.style.cBorderPrimary),
          color: widget.style.cSurfacePlayerOverlay,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "播放模式",
              style: TextStyle(
                fontSize: 20.wMin,
                fontWeight: FontWeight.w400,
                color: widget.style.cTextTertiary,
              ),
            ),
            SizedBox(height: 12.wMin),
            GridView.builder(
              itemCount: widget.defaultModeList.length,
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12.wMin,
                crossAxisSpacing: 12.wMin,
                childAspectRatio: 150 / 56,
              ),
              itemBuilder: (context, index){
                return TapScaleWidget(
                  onTap: () {
                    if(_selectedMode == widget.defaultModeList[index]) return;
                    _selectedMode = widget.defaultModeList[index];
                    if(mounted) setState(() {});
                    widget.onModeChange?.call(widget.defaultModeList[index]);
                  },
                  sclae: 1.03,
                  child: _buildItemWidget(widget.defaultModeList[index].title, _selectedMode == widget.defaultModeList[index]),
                );
              },
            ),

            Visibility(
              visible: _selectedMode != PlayerModeEnum.singleLoop,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 1.wMin,
                    color: widget.style.cBorderDefault,
                    margin: EdgeInsets.symmetric(vertical: 24.wMin),
                  ),
              
                  Text(
                    "循环次数",
                    style: TextStyle(
                      fontSize: 20.wMin,
                      fontWeight: FontWeight.w400,
                      color: widget.style.cTextTertiary,
                    ),
                  ),
                  SizedBox(height: 12.wMin),
                  GridView.builder(
                    itemCount: widget.loopCountList.length,
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 5,
                      mainAxisSpacing: 12.wMin,
                      crossAxisSpacing: 12.wMin,
                      childAspectRatio: 1,
                    ),
                    itemBuilder: (context, index){
                      return TapScaleWidget(
                        onTap: () {
                          if(_selectedLoopCount == widget.loopCountList[index]) return;
                          _selectedLoopCount = widget.loopCountList[index];
                          if(mounted) setState(() {});
                          widget.onLoopCountChange?.call(_selectedLoopCount);
                        },
                        sclae: 1.03,
                        child: _buildItemWidget(widget.loopCountList[index].toString(), _selectedLoopCount == widget.loopCountList[index]),
                      );
                    },
                  ),
                ],
              ),
            ),

          ],
        ),
      ),
    );
  }

  Widget _buildItemWidget(String text, bool isSelected){
    return Container(
      height: 56.wMin,
      alignment: Alignment.center,
      padding: EdgeInsets.symmetric(horizontal: 16.wMin),
      width: double.infinity,
      decoration: BoxDecoration(
        color: isSelected ? widget.style.cFeedbackInfoBackground : widget.style.cSurfaceLayerElevated,
        borderRadius: BorderRadius.circular(12.wMin),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 24.wMin,
          fontWeight: FontWeight.w500,
          color: isSelected ? widget.style.cTextBrand : widget.style.cTextSecondary,
        ),
      ),
    );
  }

}
