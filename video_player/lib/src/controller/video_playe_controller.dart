import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:volume_controller/volume_controller.dart';

import '../models/video_play_info_model.dart';

class VideoPlayeController{

  VideoPlayerWidgetState? state;

  /// 获取播放信息
  VideoPlayInfoModel? get videoPlayInfoModel => state?.videoPlayInfoModel;

  /// 播放或暂停
  Future<void> playOrPause() async{
    await state?.player.playOrPause();
  }

  /// 停止
  Future<void> stop() async{
    await state?.player.stop();
  }

  /// 暂停
  Future<void> pause() async{
    await state?.player.pause();
  }

  /// 播放
  Future<void> play() async{
    await state?.player.play();
  }

  /// 跳转位置
  Future<void> seek(Duration duration) async{
    await state?.player.seek(duration);
  }

  /// 上一个视频
  Future<void> previous() async{
    await state?.player.previous();
  }

  /// 下一个视频
  Future<void> next() async{
    await state?.player.next();
  }

  /// 跳转到第index个视频
  Future<void> jump(int index) async{
    await state?.player.jump(index);
  }

  /// 打开资源
  Future<void> open(List<MediaModel> playList, {bool autoPlay = true, int index = 0}) async{
    List<Media> mediaList = [];
    for(int i = 0; i < playList.length; i++){
      mediaList.add(Media(
        playList[i].resource,
        extras: playList[i].extras,
        httpHeaders: playList[i].httpHeaders,
        start: playList[i].start,
        end: playList[i].end,
      ));
    }

    Playlist playable = Playlist(
      mediaList,
      index: index,
    );
    await state?.player.open(playable, play: autoPlay);
  }

  /// 设置视频播放音量 0.0 - 100.0 默认 100.0
  Future<void> setVolume(double volume) async{
    await state?.player.setVolume(volume);
  }

  /// 获取系统当前音量 0.0 - 1.0
  Future<double> getSystemVolume() async{
    double volume = await VolumeController.instance.getVolume();
    return volume;
  }

  /// 设置系统音量 0.0 - 1.0
  Future<void> setSystemVolume(double volume) async{
    bool isMuted = await VolumeController.instance.isMuted();
    if(isMuted){
      await VolumeController.instance.setMute(false);
    }
    await VolumeController.instance.setVolume(volume);
  }

  /// 设置倍速
  Future<void> setRate(double rate) async{
    await state?.player.setRate(rate);
  }

  /// 视频当前帧的图像字节
  Future<Uint8List?> screenshot({String? format = 'image/jpeg'}) async{
    return await state?.player.screenshot(format: format);
  }

  /// 设置字幕
  Future<void> setSubtitleTrack(SubtitleTrack track) async{
    await state?.player.setSubtitleTrack(track);
  }

  /// 全屏
  Future<void> setFullScreen(BuildContext context) async{
    await state?.fullScreenUtils.enter(context);
  }

  /// 退出全屏
  Future<void> exitFullScreen(BuildContext context) async{
    await state?.fullScreenUtils.exit(context);
  }

  

  /// * 设置播放器的播放列表模式
  /// * none 一旦到达播放列表末尾，就结束播放。
  /// * single 无限循环播放列表中当前播放的文件。
  /// * loop 循环播放列表并在到达结尾时从头重新开始
  Future<void> setPlaylistMode(PlaylistMode mode) async {
    await state?.player.setPlaylistMode(mode);
  }

  Future<void> dispose() async{
    VolumeController.instance.showSystemUI = true;
    VolumeController.instance.removeListener();
    await state?.player.dispose();
  }

}