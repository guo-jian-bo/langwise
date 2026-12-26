
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:video_player/src/utils/size_utils.dart';
import 'package:video_player/src/widgets/setting_widgets/video_player_setting_widget.dart';
import 'package:volume_controller/volume_controller.dart';

import '../../video_player.dart';
import '../models/video_play_info_model.dart';


class VideoPlayerWidget extends StatefulWidget {
  /// 控制器
  final VideoPlayeController? controller;
  /// 视频质量
  final FilterQuality filterQuality;
  /// 播放列表
  final List<MediaModel> playList;
  /// 是否自动播放
  final bool autoPlay;
  /// 初始播放的索引
  final int autoPlayIndex;
  /// 播放信息变化回调
  final void Function(VideoPlayInfoModel into)? onVideoPlayInfoChange;
  /// 是否准备好播放
  final void Function()? onReady;
  /// 设计图尺寸
  final Size designSize;
  /// 加载显示
  final Widget? loadingWidget;
  /// 提前缓冲
  final int bufferSize;
  final Widget Function(VideoState)? controls;
  
  
  const VideoPlayerWidget({
    super.key, 
    this.controller,
    this.filterQuality = FilterQuality.low,
    required this.playList,
    this.autoPlay = true,
    this.autoPlayIndex = 0,
    this.onVideoPlayInfoChange,
    this.onReady,
    this.loadingWidget,
    this.designSize = const Size(1920, 1080),
    this.bufferSize = 32 * 1024 * 1024,
    this.controls,
  }) : assert(
    autoPlayIndex >= 0 && autoPlayIndex < playList.length,
    'autoPlayIndex must be between 0 and playList length',
  );

  @override
  State<VideoPlayerWidget> createState() => VideoPlayerWidgetState();
}

class VideoPlayerWidgetState extends State<VideoPlayerWidget> {
  bool isLoading = true;

  /// 标记是否正在缓冲
  bool isBuffering = false; 

  /// 记录上一次的播放位置
  Duration _lastPosition = Duration.zero; 
  /// 记录上一次位置更新的时间
  DateTime _lastPositionUpdateTime = DateTime.now();

  VideoPlayInfoModel videoPlayInfoModel = VideoPlayInfoModel();

  FullScreenUtils fullScreenUtils = FullScreenUtils();

  late final Player player;
  late final _controller = VideoController(player);

  bool isInitPlayed = false;

  /// 缓冲进度
  StreamSubscription? _bufferStream;
  /// 总时长
  StreamSubscription? _allDurationStream;
  /// 播放位置
  StreamSubscription? _positionStream;
  /// 播放状态
  StreamSubscription? _playingStream;
  /// 当前视频完成
  StreamSubscription? _completedStream;
  /// 播放列表
  StreamSubscription? _playlistStream;
  /// 设备音量0.0 - 1.0
  StreamSubscription? _deviceVolumeStream;
  /// 播放器音量0.0 - 1.0
  StreamSubscription? _playerVolumeStream;
  /// 视频宽
  StreamSubscription? _videoWidthStream;
  /// 视频高
  StreamSubscription? _videoHeightStream;
  /// 播放速度
  StreamSubscription? _rateStream;
  /// 播放音调
  StreamSubscription? _pitchStream;
  /// 全屏
  StreamSubscription? _fullScreenStream;
  

  @override
  void initState() {
    super.initState();
    widget.controller?.state = this;
    player = Player(
      configuration: PlayerConfiguration(
        bufferSize: widget.bufferSize,
        ready: () {
          print("video ready complete");
          isLoading = false;
          widget.onReady?.call();
          if(mounted) setState(() {});
        },
      ),
    );
    _initPlayDatas();
    _getSysetingVolume();
    _streamAllListen();
    _initFullScreen();
  }

  @override
  void dispose() {
    player.dispose();
    _playerVolumeStream?.cancel();
    _rateStream?.cancel();
    _pitchStream?.cancel();
    _videoWidthStream?.cancel();
    _videoHeightStream?.cancel();
    _playlistStream?.cancel();
    _completedStream?.cancel();
    _deviceVolumeStream?.cancel();
    _playingStream?.cancel();
    _bufferStream?.cancel();
    _allDurationStream?.cancel();
    _positionStream?.cancel();
    _fullScreenStream?.cancel();
    super.dispose();
  }

  bool _isCurrentM3u8Source() {
    final resource = videoPlayInfoModel.playlist?.resource ?? (widget.playList.isNotEmpty ? widget.playList[widget.autoPlayIndex].resource : '');
    final path = Uri.tryParse(resource)?.path.toLowerCase() ?? resource.toLowerCase();
    return path.endsWith('.m3u8');
  }

  /// 初始化数据
  Future<void> _initPlayDatas() async{
    if(widget.playList.isEmpty) return;
    List<Media> mediaList = [];
    for(int i = 0; i < widget.playList.length; i++){
      mediaList.add(Media(
        widget.playList[i].resource,
        extras: widget.playList[i].extras,
        httpHeaders: widget.playList[i].httpHeaders,
        start: widget.playList[i].start,
        end: widget.playList[i].end,
      ));
    }

    await player.open(Playlist(mediaList, index: widget.autoPlayIndex), play: widget.autoPlay);
      
    if(widget.autoPlay){
      _checkBuffering();
    }
  
  }

  /// 初始化全屏
  Future<void> _initFullScreen() async{
    WidgetsBinding.instance.addPostFrameCallback((_) {
      videoPlayInfoModel.fullScreen = isFullscreen(context);
      widget.onVideoPlayInfoChange?.call(videoPlayInfoModel);
    });
  }

  /// 初始化音量
  Future<void> _getSysetingVolume() async{
    double vol = await VolumeController.instance.getVolume();
    videoPlayInfoModel.deviceVolume = vol;
    widget.onVideoPlayInfoChange?.call(videoPlayInfoModel);
    if(mounted) setState(() {});
  }

  void _streamAllListen(){
    _playerVolumeStream?.cancel();
    _rateStream?.cancel();
    _pitchStream?.cancel();
    _videoWidthStream?.cancel();
    _videoHeightStream?.cancel();
    _playlistStream?.cancel();
    _completedStream?.cancel();
    _deviceVolumeStream?.cancel();
    _playingStream?.cancel();
    _bufferStream?.cancel();
    _allDurationStream?.cancel();
    _positionStream?.cancel();

    /// 播放状态
    _playingStream = player.stream.playing.listen((bool playing){
      videoPlayInfoModel.playing = playing;
      widget.onVideoPlayInfoChange?.call(videoPlayInfoModel);
      if(mounted) setState(() {});
    });
    
    /// 缓冲进度
    _bufferStream = player.stream.buffer.listen((Duration duration){
      videoPlayInfoModel.bufferDuration = duration;
      widget.onVideoPlayInfoChange?.call(videoPlayInfoModel);

      _checkBuffering();

      if(mounted) setState(() {});
    });
    
    /// 总时长
    _allDurationStream = player.stream.duration.listen((Duration duration){
      videoPlayInfoModel.allDuration = duration;
      widget.onVideoPlayInfoChange?.call(videoPlayInfoModel);
      if(mounted) setState(() {});
    });
    /// 播放位置
    _positionStream = player.stream.position.listen((Duration duration){
      if (isInitPlayed == false && duration.inMilliseconds > 0 && Platform.isAndroid && _isCurrentM3u8Source()) {
        player.seek(videoPlayInfoModel.playlist?.start??Duration.zero);
        isInitPlayed = true;
      }

      // 检测播放是否卡住
      if (videoPlayInfoModel.playing && duration != Duration.zero) {
        final now = DateTime.now();
        // 如果播放位置在一定时间内没有变化，且正在播放，说明可能在缓冲
        if (duration == _lastPosition && 
            now.difference(_lastPositionUpdateTime).inMilliseconds > 500) {
          // 检查缓冲区是否足够
          _checkBuffering();
        } else {
          // 播放位置有变化，说明不在缓冲
          isBuffering = false;
        }
        
        _lastPosition = duration;
        _lastPositionUpdateTime = now;
      }
      
      videoPlayInfoModel.positionDuration = duration;
      widget.onVideoPlayInfoChange?.call(videoPlayInfoModel);
      if(mounted) setState(() {});
    });

    _completedStream = player.stream.completed.listen((event){
      videoPlayInfoModel.completed = event;
      widget.onVideoPlayInfoChange?.call(videoPlayInfoModel);
      if(mounted) setState(() {});
    });

    _playlistStream = player.stream.playlist.listen((event){
      videoPlayInfoModel.playlist = widget.playList[event.index];
      widget.onVideoPlayInfoChange?.call(videoPlayInfoModel);
      if(mounted) setState(() {});
    });

    _videoWidthStream = player.stream.width.listen((int? width){
      videoPlayInfoModel.videoWidth = width??0;
      widget.onVideoPlayInfoChange?.call(videoPlayInfoModel);
      if(mounted) setState(() {});
    });

    _videoHeightStream = player.stream.height.listen((int? height){
      videoPlayInfoModel.videoHeight = height??0;
      widget.onVideoPlayInfoChange?.call(videoPlayInfoModel);
      if(mounted) setState(() {});
    });

    _rateStream = player.stream.rate.listen((double rate){
      videoPlayInfoModel.rate = rate;
      widget.onVideoPlayInfoChange?.call(videoPlayInfoModel);
      if(mounted) setState(() {});
    });

    _pitchStream = player.stream.pitch.listen((double pitch){
      videoPlayInfoModel.pitch = pitch;
      widget.onVideoPlayInfoChange?.call(videoPlayInfoModel);
      if(mounted) setState(() {});
    });

    _deviceVolumeStream = VolumeController.instance.addListener((double vol){
      videoPlayInfoModel.deviceVolume = vol;
      widget.onVideoPlayInfoChange?.call(videoPlayInfoModel);
      if(mounted) setState(() {});
    });

    _playerVolumeStream = player.stream.volume.listen((double volume){
      videoPlayInfoModel.playerVolume = volume;
      widget.onVideoPlayInfoChange?.call(videoPlayInfoModel);
      if(mounted) setState(() {});
    });

    _fullScreenStream = fullScreenUtils.fullScreenStream.listen((bool fullScreen){
      videoPlayInfoModel.fullScreen = fullScreen;
      widget.onVideoPlayInfoChange?.call(videoPlayInfoModel);
      if(mounted) setState(() {});
    });
    
    

  }

  /// 检查是否正在缓冲
  void _checkBuffering() {
    if (!videoPlayInfoModel.playing) return;
    
    // 如果缓冲进度只比当前播放位置多一点点，认为是在缓冲中
    final bufferAhead = videoPlayInfoModel.bufferDuration - videoPlayInfoModel.positionDuration;
    isBuffering = bufferAhead.inMilliseconds < 1000; // 如果缓冲区小于1秒，显示缓冲状态
    
    if(mounted) setState(() {});
  }



  @override
  Widget build(BuildContext context) {

    MediaQueryData mediaQueryData = MediaQuery.of(context);
    ScreenUtils(designSize: widget.designSize).initialize(
      context, 
      mediaQueryData.size,
    );
   
    return SizedBox(
      child: Stack(
        children: [
          Video(
            controller: _controller,
            filterQuality: widget.filterQuality,
            controls: (state) {
              if(widget.controls != null){
                return widget.controls!(state);
              }
              return VideoPlayerSettingWidget(
                state: state, 
                videoPlayInfoModel: videoPlayInfoModel,
                designSize: widget.designSize,
              );
            },
          ),
          Visibility(
            visible: isLoading || isBuffering,
            child: Container(
              alignment: Alignment.center,
              child: widget.loadingWidget ?? Container(
                width: 140.wMin,
                height: 140.wMin,
                padding: EdgeInsets.all(30.wMin),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black54,
                ),
                child: CircularProgressIndicator(
                  color: Colors.blue,
                  strokeCap: StrokeCap.round,
                  strokeWidth: 4.wMin,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}