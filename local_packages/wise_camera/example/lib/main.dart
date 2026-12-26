import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:wise_camera/photo_capture.dart';
import 'package:wise_camera/wise_camera.dart';
import 'package:wise_camera/wise_camera_platform_interface.dart';

import 'package:image/image.dart' as img;
import 'dart:ui' as ui;

void main() {
  runApp(
    const MaterialApp(
      title: 'Mobile Scanner Example',
      home: MyApp(),
    ),
  );
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  String _platformVersion = 'Unknown';
  final _wiseCameraPlugin = WiseCamera();

  final WiseCamera _camera = WiseCamera();

  @override
  void initState() {
    super.initState();
    initPlatformState();
  }

  // Platform messages are asynchronous, so we initialize in an async method.
  Future<void> initPlatformState() async {
    String platformVersion;
    // Platform messages may fail, so we use a try/catch PlatformException.
    // We also handle the message potentially returning null.
    try {
      platformVersion = await _wiseCameraPlugin.getPlatformVersion() ?? 'Unknown platform version';
    } on PlatformException {
      platformVersion = 'Failed to get platform version.';
    }

    // If the widget was removed from the tree while the asynchronous platform
    // message was in flight, we want to discard the reply rather than calling
    // setState to update our non-existent appearance.
    if (!mounted) return;

    setState(() {
      _platformVersion = platformVersion;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Plugin example app'),
      ),
      body: Center(
        child: GestureDetector(
          onTap: () {
            // _camera.start();
            // return;
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => CameraWidget(),
              ),
            );
          },
          child: Container(
            width: 200,
            height: 300,
            color: Colors.orange,
            child: Text('点击'),
          ),
        ),
      ),
    );
  }
}

class CameraWidget extends StatefulWidget {
  const CameraWidget({
    this.onPhotoError = _onPhotoErrorHandler,
    this.fit = BoxFit.cover,
    this.overlayBuilder,
    this.placeholderBuilder,
    this.scanWindow,
    this.scanWindowUpdateThreshold = 0.0,
    super.key,
  });

  final void Function(Object error, StackTrace stackTrace) onPhotoError;

  final BoxFit fit;

  final LayoutWidgetBuilder? overlayBuilder;

  final Widget Function(BuildContext, Widget?)? placeholderBuilder;

  final Rect? scanWindow;

  final double scanWindowUpdateThreshold;

  @override
  State<CameraWidget> createState() => _CameraWidgetState();

  static void _onPhotoErrorHandler(Object error, StackTrace stackTrace) {
    // Do nothing.
  }
}

class _CameraWidgetState extends State<CameraWidget> with WidgetsBindingObserver {
  Rect? scanWindow;

  final WiseCamera _camera = WiseCamera();

  StreamSubscription<PhotoCapture?>? _photosSubscription;

  PhotoCapture? _photo;

  String? get _filePath => _photo?.filePath;

  bool get hasFilePath => _filePath != null && _filePath!.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _camera.start().then((value) {
      print('---开始CameraWidget，value: $value---');
      setState(() {});
    });

    _setupListeners();
  }

  void _setupListeners() {
    _photosSubscription = WiseCameraPlatform.instance.photosStream.listen(
      (PhotoCapture? photo) {
        print('---😆😆接收拍摄的照片:${photo?.filePath}😆😆---');
        _photo = photo;
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => PhotoEditPage(
              photo: photo,
              onCancelTap: () {},
            ),
          ),
        );
      },
      onError: (Object error) {},
      cancelOnError: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    print('---😆😆CameraWidget, textureId: ${WiseCameraPlatform.instance.textureId ?? 0}😆😆---');
    if ((WiseCameraPlatform.instance.textureId ?? 0) == 0) {
      return SizedBox();
    }

    // if (hasFilePath) {
    //   return Container(
    //     width: double.infinity,
    //     height: double.infinity,
    //     child: Stack(
    //       children: [
    //         Image.file(
    //           File(_filePath!),
    //           fit: BoxFit.contain,
    //         ),
    //         Positioned(
    //             right: 200,
    //             bottom: 30,
    //             width: 50,
    //             height: 50,
    //             child: GestureDetector(
    //               onTap: () {
    //                 setState(() {
    //                   _photo = null;
    //                 });
    //               },
    //               child: Container(
    //                 color: Colors.red,
    //                 child: Text('取消'),
    //               ),
    //             )),
    //         Positioned(
    //             right: 100,
    //             bottom: 30,
    //             width: 50,
    //             height: 50,
    //             child: GestureDetector(
    //               onTap: () {
    //                 setState(() {
    //                   _photo = null;
    //                 });
    //               },
    //               child: Container(
    //                 color: Colors.orange,
    //                 child: Text('下一步'),
    //               ),
    //             )),
    //       ],
    //     ),
    //   );
    // }

    return Container(
        width: double.infinity,
        height: double.infinity,
        // width: MediaQuery.of(context).size.width - 100,
        // height: MediaQuery.of(context).size.height - 100,
        color: Colors.red,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              // width: MediaQuery.of(context).size.width - 100,
              // height: MediaQuery.of(context).size.height - 100,
              child: WiseCameraPlatform.instance.buildCameraView(),
            ),
            Positioned(
                top: 50,
                right: 100,
                child: GestureDetector(
                  onTap: () {
                    print('---😆😆点击拍照啦😆😆---');
                    _camera.takePhoto();
                  },
                  child: Container(
                    width: 100,
                    height: 50,
                    child: Text("拍照"),
                  ),
                )),
            Positioned(
                top: 0,
                bottom: 0,
                child: CustomPaint(
                  painter: CameraDottedLinePainter(0, MediaQuery.of(context).size.height, 0.5),
                ))
          ],
        ));
  }

  @override
  void dispose() {
    super.dispose();
    _photosSubscription?.cancel();
    _photosSubscription = null;
    _camera.dispose();
    WidgetsBinding.instance.removeObserver(this);
  }

// @override
// void didChangeAppLifecycleState(AppLifecycleState state) {
//   if (widget.controller != null || !controller.value.hasCameraPermission) {
//     return;
//   }
//
//   switch (state) {
//     case AppLifecycleState.detached:
//     case AppLifecycleState.hidden:
//     case AppLifecycleState.paused:
//       return;
//     case AppLifecycleState.resumed:
//       _subscription = controller.barcodes.listen(
//         widget.onDetect,
//         onError: widget.onDetectError,
//         cancelOnError: false,
//       );
//
//       unawaited(controller.start());
//     case AppLifecycleState.inactive:
//       unawaited(_subscription?.cancel());
//       _subscription = null;
//       unawaited(controller.stop());
//   }
}

class PhotoEditPage extends StatefulWidget {
  final PhotoCapture? photo;
  final VoidCallback? onCancelTap;

  const PhotoEditPage({super.key, this.photo, this.onCancelTap});

  @override
  State<PhotoEditPage> createState() => _PhotoEditPageState();
}

class _PhotoEditPageState extends State<PhotoEditPage> {
  PhotoCapture? _photo;

  String? get _filePath => _photo?.filePath;

  bool get hasFilePath => _filePath != null && _filePath!.isNotEmpty;

  // 矩形裁剪区域
  Rect _cropRect = Rect.zero;

  Offset _startDragPoint = Offset.zero;
  final double _splitLinePosition = 0.5;
  final GlobalKey _imageKey = GlobalKey();

  ui.Image? _image;

  _CornerType _draggedCorner = _CornerType.none;

  double imageScale = 0;
  Offset imageOffset = Offset.zero;

  @override
  void initState() {
    super.initState();
    _photo = widget.photo;
    // _decodeImage();
    loadImageFromFile();
  }

  // void _decodeImage() {
  //   if (hasFilePath) {
  //     // 解码
  //     img.Image? image = img.decodeImage(File(_filePath!).readAsBytesSync());
  //     setState(() => _image = image);
  //   }
  // }

  Future<ui.Image?> loadImageFromFile() async {
    if (hasFilePath) {
      try {
        // 1. 读取文件字节数据
        final Uint8List bytes = File(_filePath!).readAsBytesSync();

        // 2. 解码图片
        final ui.Codec codec = await ui.instantiateImageCodec(bytes);

        // 3. 获取图片帧
        final ui.FrameInfo frameInfo = await codec.getNextFrame();

        setState(() {
          _image = frameInfo.image;
          if (_image != null) {
            _initializeCropRect();
          }
        });
        print('⚠️ 图片加载成功, width: ${_image?.width}, height: ${_image?.height},');

        return frameInfo.image;
      } catch (e) {
        print('⚠️ 图片加载失败: $e');
        return null;
      }
    }
    return null;
  }

  // 图片加载完成后初始化裁剪区域
  void _initializeCropRect() {
    final imageWidth = _image!.width.toDouble();
    final imageHeight = _image!.height.toDouble();

    // 默认占图片80%区域，居中显示
    const scaleFactor = 0.8;
    final defaultWidth = imageWidth * scaleFactor;
    final defaultHeight = imageHeight * scaleFactor;

    setState(() {
      // 初始化裁剪区域（基于原始图片坐标系）
      _cropRect = Rect.fromCenter(
        center: Offset(imageWidth / 2, imageHeight / 2),
        width: defaultWidth,
        height: defaultHeight,
      );
    });
  }

  // 坐标转换方法（关键修复）
  Offset _convertToImageCoordinates(Offset localPosition) {
    // 将控件坐标转换为绘制区域内的相对坐标
    final imagePos = Offset(
      (localPosition.dx - imageOffset.dx) / imageScale,
      (localPosition.dy - imageOffset.dy) / imageScale,
    );

    // 添加边界约束
    return Offset(
      imagePos.dx.clamp(0, _image!.width.toDouble()),
      imagePos.dy.clamp(0, _image!.height.toDouble()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _buildSafeImagePreview();
  }

  Widget _buildSafeImagePreview() {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Container(
          width: constraints.maxWidth,
          height: constraints.maxHeight,
          color: Colors.black,
          child: _image != null ? _buildInteractiveImage() : const Center(child: CircularProgressIndicator()),
        );
      },
    );
  }

  Widget _buildInteractiveImage() {
    return Center(
        child: Stack(
      children: [
        _buildImageCanvas(),
        _buildCropControls(),
        Positioned(
            right: 300,
            bottom: 30,
            width: 50,
            height: 50,
            child: GestureDetector(
              onTap: () {
                _processImage();
              },
              child: Container(
                color: Colors.lightBlueAccent,
                child: Text('切割'),
              ),
            )),
        Positioned(
            right: 200,
            bottom: 30,
            width: 50,
            height: 50,
            child: GestureDetector(
              onTap: () {
                widget.onCancelTap?.call();
                Navigator.pop(context);
              },
              child: Container(
                color: Colors.red,
                child: Text('取消'),
              ),
            )),
        Positioned(
            right: 100,
            bottom: 30,
            width: 50,
            height: 50,
            child: GestureDetector(
              onTap: () {
                setState(() {
                  // _photo = null;
                });
              },
              child: Container(
                color: Colors.orange,
                child: Text('下一步'),
              ),
            )),
      ],
    ));
  }

  Widget _buildImageCanvas() {
    return LayoutBuilder(builder: (context, constraints) {
      imageScale = _calculateImageScale();
      imageOffset = Offset(
        (constraints.maxWidth - _image!.width * imageScale) / 2,
        (constraints.maxHeight - _image!.height * imageScale) / 2,
      );
      return AspectRatio(
        key: _imageKey,
        aspectRatio: _image!.width / _image!.height,
        child: CustomPaint(
          painter: ImagePainter(
            _image!,
            _cropRect,
            _splitLinePosition,
            _calculateImageScale(),
            imageOffset,
          ),
        ),
      );
    });
  }

  // 2. 修改碰撞检测方法
  _CornerType _detectCornerType(Offset localPosition) {
    final imagePos = _convertToImageCoordinates(localPosition);
    print('--😆😆-检测坐标转换 | 控件坐标: $localPosition → 图片坐标: $imagePos');
    print('--😆😆-检测坐标转换 | _cropRect: $_cropRect');
    // 动态计算有效点击范围
    final effectiveRadius = 30.0 / imageScale; // 根据缩放比例调整
    final corners = {
      _CornerType.topLeft: _cropRect.topLeft,
      _CornerType.topRight: _cropRect.topRight,
      _CornerType.bottomLeft: _cropRect.bottomLeft,
      _CornerType.bottomRight: _cropRect.bottomRight,
    };

    for (final entry in corners.entries) {
      if ((imagePos - entry.value).distance < effectiveRadius) {
        print('✅ 命中顶点: ${entry.key}');
        return entry.key;
      }
    }
    print('❌ 未命中任何顶点');
    return _CornerType.none;
  }

  // 添加坐标转换方法
  double _calculateImageScale() {
    final mediaQuery = MediaQuery.of(context);
    final screenWidth = mediaQuery.size.width;
    final screenHeight = mediaQuery.size.height;
    print(
        '--😆😆_image!.width:${_image!.width}, _image!.height:${_image!.height}, screenWidth:$screenWidth, screenHeight: $screenHeight😆😆---');
    return min(
      screenWidth / _image!.width,
      screenHeight / _image!.height,
    );
  }

  Widget _buildCropControls() {
    return GestureDetector(
      onPanStart: _onPanStart,
      onPanUpdate: _onPanUpdate,
      behavior: HitTestBehavior.translucent,
    );
  }

  // 3. 修改拖动起始记录
  void _onPanStart(DragStartDetails details) {
    final renderBox = _imageKey.currentContext?.findRenderObject() as RenderBox;
    final localPosition = renderBox.globalToLocal(details.globalPosition);
    setState(() {
      _draggedCorner = _detectCornerType(localPosition);
      print(
          '---😆😆_onPanStart, localPosition:$localPosition, _draggedCorner:$_draggedCorner,_cropRect:$_cropRect😆😆---');
      _startDragPoint = localPosition;
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_draggedCorner == _CornerType.none) return;
    final renderBox = _imageKey.currentContext?.findRenderObject() as RenderBox;
    final localPosition = renderBox.globalToLocal(details.globalPosition);
    setState(() {
      _cropRect = _calculateNewRect(localPosition);
      print(
          '---😆😆当前有效区域_onPanUpdate, localPosition:$localPosition, _draggedCorner:$_draggedCorner,_cropRect:$_cropRect😆😆---');
    });
  }

  // 4. 重构矩形计算逻辑
  Rect _calculateNewRect(Offset currentPosition) {
    // 根据拖动方向计算新矩形
    final imagePos = _convertToImageCoordinates(currentPosition);
    final startImagePos = _convertToImageCoordinates(_startDragPoint);
    final delta = imagePos - startImagePos;

    final maxWidth = _image!.width.toDouble();
    final maxHeight = _image!.height.toDouble();
    const minSize = 100.0; // 最小尺寸限制

    Rect newRect = _cropRect;
    switch (_draggedCorner) {
      case _CornerType.topLeft:
        newRect = Rect.fromLTRB(
          (_cropRect.left + delta.dx).clamp(0, _cropRect.right - minSize),
          (_cropRect.top + delta.dy).clamp(0, _cropRect.bottom - minSize),
          _cropRect.right,
          _cropRect.bottom,
        );
        break;
      case _CornerType.topRight:
        newRect = Rect.fromLTRB(
          _cropRect.left,
          (_cropRect.top + delta.dy).clamp(0, _cropRect.bottom - minSize),
          (_cropRect.right + delta.dx).clamp(_cropRect.left + minSize, maxWidth),
          _cropRect.bottom,
        );
        break;
      case _CornerType.bottomLeft:
        newRect = Rect.fromLTRB(
          (_cropRect.left + delta.dx).clamp(0, _cropRect.right - minSize),
          _cropRect.top,
          _cropRect.right,
          (_cropRect.bottom + delta.dy).clamp(_cropRect.top + minSize, maxHeight),
        );
        break;
      case _CornerType.bottomRight:
        newRect = Rect.fromLTRB(
          _cropRect.left,
          _cropRect.top,
          (_cropRect.right + delta.dx).clamp(_cropRect.left + minSize, maxWidth),
          (_cropRect.bottom + delta.dy).clamp(_cropRect.top + minSize, maxHeight),
        );
        break;
      default:
        return _cropRect;
    }

    // 更新基准点为当前屏幕坐标（避免累积误差）
    _startDragPoint = currentPosition;
    return newRect;
  }

  // 在状态类中添加图片处理逻辑
  Future<void> _processImage() async {
    if (_image == null || _cropRect.isEmpty) return;

    // 1. 裁剪整个矩形区域
    final fullCropped = await _cropImage(_cropRect);

    // 2. 计算分割位置
    final splitX = _cropRect.left + _cropRect.width * _splitLinePosition;

    // 3. 分割左右图片
    final leftRect = Rect.fromLTRB(
      _cropRect.left,
      _cropRect.top,
      splitX,
      _cropRect.bottom,
    );

    final rightRect = Rect.fromLTRB(
      splitX,
      _cropRect.top,
      _cropRect.right,
      _cropRect.bottom,
    );

    final leftImage = await _cropImage(leftRect);
    final rightImage = await _cropImage(rightRect);

    // 显示结果
    showDialog(
      context: context,
      builder: (context) => ResultPreview(leftImage, rightImage),
    );
  }

// 核心裁剪方法
  Future<ui.Image> _cropImage(Rect rect) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    // 计算实际绘制参数
    final srcRect = Rect.fromLTWH(
      rect.left,
      rect.top,
      rect.width,
      rect.height,
    );

    final dstRect = Rect.fromLTWH(
      0,
      0,
      rect.width,
      rect.height,
    );

    // 绘制裁剪区域
    canvas.drawImageRect(
      _image!,
      srcRect,
      dstRect,
      Paint(),
    );

    final picture = recorder.endRecording();
    return await picture.toImage(
      rect.width.toInt(),
      rect.height.toInt(),
    );
  }

/*
   if (hasFilePath) {
      return Container(
        width: double.infinity,
        height: double.infinity,
        child: Stack(
          children: [
            Image.file(
              File(_filePath!),
              width: double.infinity,
              height: double.infinity,
              fit: BoxFit.cover,
            ),
            Positioned(
                right: 200,
                bottom: 30,
                width: 50,
                height: 50,
                child: GestureDetector(
                  onTap: () {
                    _processImage();
                  },
                  child: Container(
                    color: Colors.lightBlueAccent,
                    child: Text('切割'),
                  ),
                )),
            Positioned(
                right: 200,
                bottom: 30,
                width: 50,
                height: 50,
                child: GestureDetector(
                  onTap: () {
                    widget.onCancelTap?.call();
                    Navigator.pop(context);
                  },
                  child: Container(
                    color: Colors.red,
                    child: Text('取消'),
                  ),
                )),
            Positioned(
                right: 100,
                bottom: 30,
                width: 50,
                height: 50,
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      // _photo = null;
                    });
                  },
                  child: Container(
                    color: Colors.orange,
                    child: Text('下一步'),
                  ),
                )),
          ],
        ),
      );
    }
    return SizedBox();
   */
}

class ImagePainter extends CustomPainter {
  final ui.Image image;
  final Rect cropRect;
  final double splitPosition;
  final double imageScale;
  final Offset imageOffset; // 新增关键参数

  ImagePainter(
    this.image,
    this.cropRect,
    this.splitPosition,
    this.imageScale,
    this.imageOffset, // 接收外部计算的偏移量
  );

  @override
  void paint(Canvas canvas, Size size) {
    // 绘制参数计算
    final scaledWidth = image.width * imageScale;
    final scaledHeight = image.height * imageScale;

    // 使用外部传入的偏移量
    final imageRect = Rect.fromLTWH(
      imageOffset.dx,
      imageOffset.dy,
      scaledWidth,
      scaledHeight,
    );

    // 绘制图片
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      imageRect,
      Paint(),
    );

    // 绘制分割线（基于实际显示区域）
    final splitX = imageRect.left + scaledWidth * splitPosition;
    final dashPaint = Paint()
      ..color = Color(0xff2388FF)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    _drawDashedLine(
      canvas: canvas,
      x: splitX,
      startY: imageRect.top,
      endY: imageRect.bottom,
      paint: dashPaint,
      dashWidth: 20,
      dashSpace: 10,
    );

    // 转换裁剪区域坐标（优化计算方式）
    final displayedCropRect = Rect.fromLTWH(
      imageRect.left + cropRect.left * imageScale,
      imageRect.top + cropRect.top * imageScale,
      cropRect.width * imageScale,
      cropRect.height * imageScale,
    );

    // 绘制裁剪框
    final borderPaint = Paint()
      ..color = Colors.blueAccent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRect(displayedCropRect, borderPaint);

    // 优化手柄绘制
    _drawInteractiveHandles(canvas, displayedCropRect);
  }

  void _drawInteractiveHandles(Canvas canvas, Rect rect) {
    const innerRadius = 10.0; // 内圈半径
    const outerRadius = 11.0; // 外圈半径（点击区域）
    const borderWidth = 2.0; // 外圈边框粗细

    // 预定义画笔
    final innerPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final outerPaint = Paint()
      ..color = Color(0xFF2388FF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth
      ..isAntiAlias = true;

    // 绘制四个可交互顶点
    final handles = [
      rect.topLeft,
      rect.topRight,
      rect.bottomLeft,
      rect.bottomRight,
    ];

    for (final point in handles) {
      // 外圈（点击区域+边框）
      canvas.drawCircle(point, outerRadius, outerPaint);

      // 内圈（操作手柄）
      canvas.drawCircle(point, innerRadius, innerPaint);
    }
  }

  // 将虚线绘制逻辑封装为独立方法
  void _drawDashedLine({
    required Canvas canvas,
    required double x,
    required double startY,
    required double endY,
    required Paint paint,
    double dashWidth = 10.0,
    double dashSpace = 5.0,
  }) {
    final path = Path();
    bool draw = true;
    double currentY = startY;

    while (currentY < endY) {
      if (draw) {
        path.moveTo(x, currentY);
        path.lineTo(x, currentY + dashWidth);
      }
      currentY += draw ? dashWidth : dashSpace;
      draw = !draw;
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant ImagePainter oldDelegate) =>
      oldDelegate.image != image ||
      oldDelegate.cropRect != cropRect ||
      oldDelegate.splitPosition != splitPosition ||
      oldDelegate.imageScale != imageScale ||
      oldDelegate.imageOffset != imageOffset; // 新增比较条件
}

class CameraDottedLinePainter extends CustomPainter {
  final double startY;
  final double endY;
  final double splitPosition;

  CameraDottedLinePainter(
    this.startY,
    this.endY,
    this.splitPosition,
  );

  @override
  void paint(Canvas canvas, Size size) {
    // 绘制分割线（基于实际显示区域）
    final splitX = size.width + size.width * splitPosition;
    final dashPaint = Paint()
      ..color = Color(0xff2388FF)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    _drawDashedLine(
      canvas: canvas,
      x: splitX,
      startY: startY,
      endY: endY,
      paint: dashPaint,
      dashWidth: 20,
      dashSpace: 10,
    );
  }

  // 将虚线绘制逻辑封装为独立方法
  void _drawDashedLine({
    required Canvas canvas,
    required double x,
    required double startY,
    required double endY,
    required Paint paint,
    double dashWidth = 10.0,
    double dashSpace = 5.0,
  }) {
    final path = Path();
    bool draw = true;
    double currentY = startY;

    while (currentY < endY) {
      if (draw) {
        path.moveTo(x, currentY);
        path.lineTo(x, currentY + dashWidth);
      }
      currentY += draw ? dashWidth : dashSpace;
      draw = !draw;
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CameraDottedLinePainter oldDelegate) =>
      oldDelegate.startY != startY || oldDelegate.splitPosition != splitPosition || oldDelegate.endY != endY;
}

class ResultPreview extends StatefulWidget {
  final ui.Image leftImage;
  final ui.Image rightImage;

  const ResultPreview(this.leftImage, this.rightImage, {super.key});

  @override
  State<ResultPreview> createState() => _ResultPreviewState();
}

class _ResultPreviewState extends State<ResultPreview> {
  late ui.Image? leftImage;
  late ui.Image? rightImage;

  double leftOpacity = 1;
  double rightOpacity = 1;

  @override
  void initState() {
    super.initState();
    leftImage = widget.leftImage;
    rightImage = widget.rightImage;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      content: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leftImage != null)
            _buildImage(leftImage!, leftOpacity, () {
              setState(() {
                leftOpacity = 0;
              });
            }),
          const SizedBox(width: 10),
          if (rightImage != null)
            _buildImage(rightImage!, rightOpacity, () {
              setState(() {
                rightOpacity = 0;
              });
            }),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            _save();
          },
          child: const Text('确定'),
        )
      ],
    );
  }

  Widget _buildImage(ui.Image leftImage, double opacity, VoidCallback onTap) {
    return AnimatedOpacity(
      opacity: opacity,
      duration: Duration(milliseconds: 200),
      child: Stack(
        children: [
          RawImage(image: leftImage),
          Positioned(
              top: 20,
              right: 20,
              child: GestureDetector(
                onTap: () {
                  if (opacity == 0) return;
                  onTap.call();
                },
                child: Container(
                  width: 30,
                  height: 30,
                  color: Colors.red,
                  child: Text('删除'),
                ),
              )),
        ],
      ),
    );
  }

  void _save() async {
    if (leftOpacity == 1) {
      if (leftImage == null) return;
      final result =
          await saveImageToLocal(leftImage!, fileName: 'left_image_${DateTime.now().millisecondsSinceEpoch}.png');

      if (result != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('图片已保存至: ${result.path}')));
      }
    }

    if (rightOpacity == 1) {
      if (rightImage == null) return;
      final result =
          await saveImageToLocal(rightImage!, fileName: 'right_image_${DateTime.now().millisecondsSinceEpoch}.png');

      if (result != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('图片已保存至: ${result.path}')));
      }
    }

    Navigator.pop(context);
  }

  // 保存图片到本地
  Future<File?> saveImageToLocal(ui.Image flutterImage, {required String fileName}) async {
    try {
      // 1. 转换ui.Image为字节数据
      final byteData = await flutterImage.toByteData(format: ui.ImageByteFormat.png);
      final buffer = byteData!.buffer.asUint8List();

      // 2. 获取存储路径
      final directory = await getApplicationDocumentsDirectory();
      final filePath = '${directory.path}/$fileName';

      // 3. 写入文件
      final File file = File(filePath);
      await file.writeAsBytes(buffer);

      print('✅ 图片保存成功: $filePath');
      return file;
    } catch (e) {
      print('❌ 保存失败: $e');
      return null;
    }
  }
}

/*
    return InteractiveViewer(
      minScale: 0.5,
      maxScale: 5.0,
      onInteractionStart: (ScaleStartDetails details) {
        setState(() {
          _isDragging = true;
        });
      },
      onInteractionUpdate: _handleInteractionUpdate,
      onInteractionEnd: (ScaleEndDetails details) {
        setState(() {
          _isDragging = false;
        });
      },
      child: Center(
          child: Stack(
        children: [
          _buildImageCanvas(),
          _buildCropControls(),
          Positioned(
              right: 200,
              bottom: 30,
              width: 50,
              height: 50,
              child: GestureDetector(
                onTap: () {
                  _processImage();
                },
                child: Container(
                  color: Colors.lightBlueAccent,
                  child: Text('切割'),
                ),
              )),
          Positioned(
              right: 200,
              bottom: 30,
              width: 50,
              height: 50,
              child: GestureDetector(
                onTap: () {
                  widget.onCancelTap?.call();
                  Navigator.pop(context);
                },
                child: Container(
                  color: Colors.red,
                  child: Text('取消'),
                ),
              )),
          Positioned(
              right: 100,
              bottom: 30,
              width: 50,
              height: 50,
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    // _photo = null;
                  });
                },
                child: Container(
                  color: Colors.orange,
                  child: Text('下一步'),
                ),
              )),
        ],
      )),
    );
 */

// 1. 在状态类中添加顶点类型枚举
enum _CornerType { topLeft, topRight, bottomLeft, bottomRight, none }
