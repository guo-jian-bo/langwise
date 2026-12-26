import 'dart:typed_data';
import 'dart:ui';

class PhotoCapture {
  const PhotoCapture({
    this.image,
    this.filePath,
    this.size = Size.zero,
  });

  // 图片流
  final Uint8List? image;

  // filePath
  final String? filePath;

  // 图片尺寸
  final Size size;
}

class CameraDevice {
  const CameraDevice({
    this.id,
    this.name,
    this.position,
  });

  // 相机唯一id
  final String? id;

  // filePath
  final String? name;

  // 相机位置
  final String? position;
}
