import 'dart:async';

import 'package:flutter/material.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:video_player/src/utils/play_date_utils.dart';

class VideoPlayerSettingWidget extends StatefulWidget {
  final VideoState state;
  const VideoPlayerSettingWidget({super.key, required this.state});

  @override
  State<VideoPlayerSettingWidget> createState() => _VideoPlayerSettingWidgetState();
}

class _VideoPlayerSettingWidgetState extends State<VideoPlayerSettingWidget> {
  /// 显示设置
  bool showSetting = false;
  Timer? showSettingTimer;


  /// 进度条key
  final GlobalKey _progressKey = GlobalKey();
  /// 缓冲进度
  StreamSubscription? _bufferStream;
  /// 缓冲进度
  Duration _bufferDuration = Duration.zero;
  /// 总时长
  StreamSubscription? _allDurationStream;
  /// 总时长
  Duration _allDuration = Duration.zero;

  /// 播放位置
  StreamSubscription? _positionStream;
  /// 播放位置
  Duration _positionDuration = Duration.zero;
  /// 开始拖动进度
  bool _starPanPosition = false;

  /// 播放状态
  StreamSubscription? _playingStream;
  /// 播放状态
  bool _playing = false;


  @override
  void initState() {
    super.initState();
    streamAllListen();
    changeShowSetting();
  }

  void streamAllListen(){
    /// 播放状态
    _playingStream = widget.state.widget.controller.player.stream.playing.listen((bool playing){
      _playing = playing;
      if(mounted) setState(() {});
    });
    /// 总时长
    _allDurationStream = widget.state.widget.controller.player.stream.duration.listen((Duration duration){
      _allDuration = duration;
      if(mounted) setState(() {});
    });
    /// 播放位置
    _positionStream = widget.state.widget.controller.player.stream.position.listen((Duration duration){
      if(!_starPanPosition){
        _positionDuration = duration;
        if(mounted) setState(() {});
      } 
    });
    /// 缓冲进度
    _bufferStream = widget.state.widget.controller.player.stream.buffer.listen((Duration duration){
      _bufferDuration = duration;
      if(mounted) setState(() {});
    });
  }

  /// 隐藏显示设置界面
  Future<void> changeShowSetting() async{
    showSetting = !showSetting;
    if(mounted) setState(() {});
    if(showSetting){
      starShowSettingCountdown();
    }else{
      showSettingTimer?.cancel();
    }
  }

  void starShowSettingCountdown(){
    showSettingTimer?.cancel();
    showSettingTimer = Timer(const Duration(seconds: 50), (){
      showSetting = false;
      if(mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _playingStream?.cancel();
    _allDurationStream?.cancel();
    _positionStream?.cancel();
    _bufferStream?.cancel();
    showSettingTimer?.cancel();
    super.dispose();
  }

  

  @override
  Widget build(BuildContext context) {

    MediaQueryData mediaQueryData = MediaQuery.of(context);

    return GestureDetector(
      onTap: changeShowSetting,
      onDoubleTap: () async{
        await widget.state.widget.controller.player.playOrPause();
      },
      child: Container(
        color: Colors.transparent,
        child: Stack(
          children: [

            _buildTitleWidget(mediaQueryData),

            _buildBottomWidget(mediaQueryData),
          ],
        ),
      ),
    );
  }


  Widget _buildBottomWidget(MediaQueryData mediaQueryData){
    bool isLandscape = mediaQueryData.orientation == Orientation.landscape;

    double paddingBottom = 0;
    if(isLandscape) {
      paddingBottom = mediaQueryData.padding.bottom;
    }

    return AnimatedPositioned(
      bottom: showSetting ? 0 : (-100 - paddingBottom),
      duration: const Duration(milliseconds: 100),
      child: GestureDetector(
        onTap: starShowSettingCountdown,
        onDoubleTap: starShowSettingCountdown,
        child: Container(
          padding: EdgeInsets.only(bottom: isLandscape ? paddingBottom : 0),
          height: 100,
          width: mediaQueryData.size.width,
          color: Colors.black.withValues(alpha: 0.1),
          child: Row(
            children: [
              _buildPlayIconWidget(),
        
              Expanded(
                child: Container(
                  key: _progressKey,
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return Stack(
                        alignment: Alignment.centerLeft,
                        children: [
                          _buildOverallProgressWidget(),
                          _buildBufferProgressWidget(constraints.maxWidth),
                          _buildPositionProgressWidget(constraints.maxWidth),
                        ],
                      );
                    },
                  ),
                ),
              ),
        
              Container(
                constraints: BoxConstraints(
                  minWidth: 150,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    _buildPositionText(),
                    _buildDurationText(),
                    SizedBox(width: 10),
                  ],
                ),
              ),

              _buildFullWidget(),
              
            ],
          ),
        ),
      ),
    );
  }

  /// 全屏/缩小按钮
  Widget _buildFullWidget(){
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () {
          
        },
        child: Container(
          padding: EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.transparent,
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.fullscreen, color: Colors.white, size: 28),
        ),
      ),
    );
  }


  /// 播放位置进度条
  Widget _buildPositionProgressWidget(double allWidth){
    double percentage = 0;
    if(_allDuration.inMilliseconds != 0){
      percentage = (_positionDuration.inMilliseconds / _allDuration.inMilliseconds);
    }
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTapUp: (details) {
          double currentX = details.localPosition.dx;
          double updatePercentage = (currentX / allWidth).clamp(0.0, 1.0);
          _positionDuration = _allDuration * updatePercentage;
          if(mounted) setState(() {});
          widget.state.widget.controller.player.seek(_positionDuration);
          starShowSettingCountdown();
        },
        child: Container(
          height: 30,
          alignment: Alignment.centerLeft,
          color: Colors.transparent,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              Container(
                alignment: Alignment.centerLeft,
                child: AnimatedContainer(
                  height: 8,
                  duration: Duration(milliseconds: _starPanPosition ? 0 : 50),
                  width: allWidth * percentage,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    color: Colors.blue.withValues(alpha: 0.3),
                  ),
                ),
              ),
              AnimatedPositioned(
                left: (allWidth * percentage - 7 - 8),
                duration: Duration(milliseconds: _starPanPosition ? 0 : 50),
                child: GestureDetector(
                  onPanStart: (details) {
                    showSetting = true;
                    showSettingTimer?.cancel();
                    _starPanPosition = true;
                    if(mounted) setState(() {});
                  },
                  onPanUpdate: (details) {
                    final RenderBox? renderBox = _progressKey.currentContext?.findRenderObject() as RenderBox?;
                    if(renderBox == null) return;
                    final localOffset = renderBox.globalToLocal(details.globalPosition);
                    double currentX = localOffset.dx - 7 - 8;
                    double updatePercentage = (currentX / allWidth).clamp(0.0, 1.0);
                    _positionDuration = _allDuration * updatePercentage;
                    if(mounted) setState(() {});
                  },
                  onPanEnd: (details) async{
                    starShowSettingCountdown();
                    await widget.state.widget.controller.player.seek(_positionDuration);
                    _starPanPosition = false;
                    if(mounted) setState(() {});
                  },
                  child: Container(
                    padding: EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.transparent,
                    ),
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.blue,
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

  /// 缓冲进度条
  Widget _buildBufferProgressWidget(double allWidth){
    double percentage = 0;
    if(_allDuration.inMilliseconds != 0){
      percentage = (_bufferDuration.inMilliseconds / _allDuration.inMilliseconds);
    }
    return AnimatedContainer(
      height: 8,
      duration: const Duration(milliseconds: 100),
      width: allWidth * percentage,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: Colors.white.withValues(alpha: 0.1),
      ),
    );
  }

  /// 进度条背景
  Widget _buildOverallProgressWidget(){
    return Container(
      height: 8,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: Colors.white.withValues(alpha: 0.1),
      ),
    );
  }

  Widget _buildPlayIconWidget(){
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () {
          widget.state.widget.controller.player.playOrPause();
        },
        child: Container(
          padding: EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.transparent,
            shape: BoxShape.circle,
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 100),
            child: Icon(
              _playing ? Icons.pause : Icons.play_arrow, 
              key: ValueKey(_playing),
              color: Colors.white, 
              size: 32,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDurationText(){
    String all = PlayDateUtils.formatHMS(_allDuration);
    return Text(
      "/$all",
      style: TextStyle(
        fontSize: 14,
        color: Colors.white,
      ),
    );
  }

  Widget _buildPositionText(){
    String position = PlayDateUtils.formatHMS(_positionDuration);
    return Text(
      position,
      style: TextStyle(
        fontSize: 14,
        color: Colors.white,
      ),
    );
  }


  Widget _buildTitleWidget(MediaQueryData mediaQueryData){

    bool isLandscape = mediaQueryData.orientation == Orientation.landscape;

    double paddingTop = 0;
    if(isLandscape) {
      paddingTop = mediaQueryData.padding.top;
    }

    return AnimatedPositioned(
      top: showSetting ? 0 : (-100 - paddingTop),
      duration: const Duration(milliseconds: 100),
      child: GestureDetector(
        onTap: starShowSettingCountdown,
        onDoubleTap: starShowSettingCountdown,
        child: Container(
          height: 100,
          padding: EdgeInsets.only(top: isLandscape ? paddingTop : 0),
          width: mediaQueryData.size.width,
          color: Colors.black.withValues(alpha: 0.1),
          child: Row(
            children: [
              MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  child: Container(
                    padding: EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.transparent,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.arrow_back, color: Colors.white, size: 28),
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  "标题",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white,
                  ),
                ),
              ),
              MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  child: Container(
                    padding: EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.transparent,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.more_vert_rounded, color: Colors.white, size: 28),
                  ),
                ),
              ),
            
            ],
          ),
        ),
      ),
    );
  }

}