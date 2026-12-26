
import '../../video_player.dart';

class VideoPlayInfoModel{
    /// 视频总时长
  Duration allDuration;
  /// 视频缓冲进度
  Duration bufferDuration;
  /// 视频播放到的位置
  Duration positionDuration;
  /// 播放状态
  bool playing;
  /// 当前视频播放完成
  bool completed;
  /// 当前播放信息
  MediaModel? playlist;
  /// 设备音量 0.0 - 1.0
  double deviceVolume;

  /// 播放器音量 0.0 - 1.0
  double playerVolume;

  /// 当前播放视频的宽
  int videoWidth;

  /// 当前播放视频的高
  int videoHeight;

  /// 当前播放速度
  double rate;

  /// 当前播放音调
  double pitch;

  /// 是否全屏
  bool fullScreen;

  VideoPlayInfoModel({
    this.allDuration = Duration.zero,
    this.bufferDuration = Duration.zero,
    this.positionDuration = Duration.zero,
    this.playing = false,
    this.completed = false,
    this.deviceVolume = 0.0,
    this.playerVolume = 100.0,
    this.videoWidth = 0,
    this.videoHeight = 0,
    this.rate = 1.0,
    this.pitch = 1.0,
    this.fullScreen = false,
    this.playlist,
  });
}