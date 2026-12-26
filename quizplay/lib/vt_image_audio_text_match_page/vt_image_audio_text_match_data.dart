import 'dart:math';
import 'package:flutter/material.dart';
import '../component/component.dart';
import 'package:quiz_play/utils/utils.dart';
import '../models/quiz_model.dart';
import 'vt_image_audio_text_match_type.dart';

class VtImageAudioTextMatchData {
  final int id;
  final GlobalKey? key;
  final int? index;
  final String? contentMediaUrl;
  final String? contentMediaFileUrl;
  final String? contentAudioUrl;
  final String? contentAudioFileUrl;
  final QuizModelVideo? video;
  final String? title;
  final double? width;
  final double? height;

  // 当前位置
  Offset position;

  // 初始位置
  final Offset originalPosition;

  // 是否发生过平移,默认未移动过
  bool isMoved;

  // 是否选中
  bool isSelected;

  // 是否显示图片(默认不显示图片)
  bool isShowImage;

  // 是否抖动(默认不抖动)
  bool isShakeAnimation;

  // 是否不透明
  bool isOpacity;

  // 加载成功后,自动平移随机目标平移位置
  final Offset targetPosition;

  // 随机生成的旋转弧度
  final double angle;

  // 旋转后的四个顶点
  final List<CustomPoint<double>> rotatedVertices;

  // hash flag
  final String flag;

  // 题目类型
  final VtImageAudioTextMatchType imageAudioTextMatchType;

  /// 是否可以播放音频
  final bool playAudio;

  bool playing;

  final String display;

  /// 题干音标
  List<QuizModelGloss?>? gloss;



  VtImageAudioTextMatchData(
      {required this.id,
      this.key,
      this.index,
      this.title,
      this.contentMediaUrl,
      this.contentMediaFileUrl,
      this.contentAudioUrl,
      this.contentAudioFileUrl,
      this.video,
      this.width,
      this.height,
      this.position = Offset.zero,
      this.isMoved = false,
      this.isSelected = false,
      this.isShowImage = false,
      this.isShakeAnimation = false,
      this.isOpacity = true,
      this.playAudio = true,
      this.playing = false,
      required this.display,
      this.gloss,
      this.targetPosition = Offset.zero,
      this.angle = 0,
      this.rotatedVertices = const [],
      this.flag = '0',
      this.videoController,
      required this.imageAudioTextMatchType})
      : originalPosition = position;

  final TipsVideoWidgetController? videoController;

  VtImageAudioTextMatchData copyWith(
      {int? id,
      GlobalKey? key,
      int? index,
      String? title,
      String? contentMediaUrl,
      String? contentMediaFileUrl,
      String? contentAudioUrl,
      String? contentAudioFileUrl,
      QuizModelVideo? video,
      double? width,
      double? height,
      Offset? position,
      bool? isMoved,
      bool? isSelected,
      bool? isShowImage,
      bool? isShakeAnimation,
      bool? isOpacity,
      bool? playAudio,
      bool? playing,
      String? display,
      
      Offset? targetPosition,
      double? angle,
      List<CustomPoint<double>>? rotatedVertices,
      String? flag,
      TipsVideoWidgetController? videoController,
      VtImageAudioTextMatchType? imageAudioTextMatchType,
      List<QuizModelGloss?>? gloss}) {
    return VtImageAudioTextMatchData(
        id: id ?? this.id,
        key: key ?? this.key,
        index: index ?? this.index,
        title: title ?? this.title,
        display: display ?? this.display,
        contentMediaUrl: contentMediaUrl ?? this.contentMediaUrl,
        contentMediaFileUrl: contentMediaFileUrl ?? this.contentMediaFileUrl,
        contentAudioUrl: contentAudioUrl ?? this.contentAudioUrl,
        contentAudioFileUrl: contentAudioFileUrl ?? this.contentAudioFileUrl,
        video: video ?? this.video,
        width: width ?? this.width,
        height: height ?? this.height,
        position: position ?? this.position,
        isMoved: isMoved ?? this.isMoved,
        isSelected: isSelected ?? this.isSelected,
        isShowImage: isShowImage ?? this.isShowImage,
        isShakeAnimation: isShakeAnimation ?? this.isShakeAnimation,
        isOpacity: isOpacity ?? this.isOpacity,
        playAudio: playAudio ?? this.playAudio,
        playing: playing ?? this.playing,
        targetPosition: targetPosition ?? this.targetPosition,
        angle: angle ?? this.angle,
        rotatedVertices: rotatedVertices ?? this.rotatedVertices,
        flag: flag ?? this.flag,
        videoController: videoController ?? this.videoController,
        imageAudioTextMatchType: imageAudioTextMatchType ?? this.imageAudioTextMatchType,
        gloss: gloss ?? this.gloss);
  }

  // 随机小间距值
  Offset getRandomSmallSpacing() {
    return Offset(
      // 0.01
      Random().nextDouble() * 0.5 * (Random().nextBool() ? 1 : -1),
      Random().nextDouble() * 0.5 * (Random().nextBool() ? 1 : -1),
    );
  }

  // 随机生成 -5 到 5 的随机角度
  double getRandomAngle() => (-5 + Random().nextDouble() * 10) * pi / 180;

  @override
  int get hashCode => Object.hash(id, flag);

  @override
  bool operator ==(Object other) =>
      other.runtimeType == runtimeType &&
      other is VtImageAudioTextMatchData &&
      other.id == id &&
      other.flag == flag;

  @override
  String toString() {
    return '{id: $id, key:$key, index:$index, title:$title, contentMediaUrl: $contentMediaUrl, position:$position, '
        'isShowImage:$isShowImage, isShakeAnimation:$isShakeAnimation}';
  }
}
