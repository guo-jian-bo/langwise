
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter/material.dart';

/// 缓存图片
///
/// 使用智能缓存网络图片组件来显示网络图片
/// [url] - 图片URL地址
/// [width] - 图片宽度
/// [height] - 图片高度
/// [margin] - 外边距
/// [borderRadius] - 圆角半径
/// [border] - 边框
/// [headers] - HTTP请求头
/// [fit] - 图片适配方式
/// [placeholder] - 占位组件
/// [errorWidget] - 错误显示组件
/// [autoExtractCacheKey] - 是否自动从URL中提取cacheKey（去除查询参数）
Widget netImageCached(
  String url, {
  double? width,
  double? height,
  EdgeInsetsGeometry? margin,
  BorderRadiusGeometry? borderRadius,
  Border? border,
  Map<String, String>? headers,
  BoxFit fit = BoxFit.cover,
  Alignment alignment = Alignment.center,
  final Duration fadeInDuration = const Duration(milliseconds: 100),
  final Duration fadeOutDuration = Duration.zero,
  Widget? placeholder,
  Widget? errorWidget,
  bool autoExtractCacheKey = true,
}) {
  if (url.trim().isEmpty || !url.startsWith("http")) {
    return errorWidget ?? const Icon(Icons.error);
  }

  return SmartCachedNetworkImage(
    imageUrl: url,
    httpHeaders: headers,
    fadeInDuration: fadeInDuration,
    fadeOutDuration: fadeOutDuration,
    autoExtractCacheKey: autoExtractCacheKey,
    imageBuilder: (context, imageProvider) => Container(
      height: height,
      width: width,
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        border: border,
        image: DecorationImage(
          alignment: alignment,
          image: imageProvider,
          fit: fit,
        ),
      ),
    ),
    placeholder: (context, url) {
      return placeholder ?? Container(
        alignment: Alignment.center,
        child: const CircularProgressIndicator(),
      );
    },
    errorWidget: (context, url, error) => errorWidget ?? const Icon(Icons.error),
    width: width,
    height: height,
    fit: fit,
  );
}

/// 智能缓存网络图片组件
class SmartCachedNetworkImage extends StatelessWidget {
  const SmartCachedNetworkImage({
    super.key,
    required this.imageUrl,
    this.placeholder,
    this.errorWidget,
    this.fadeInDuration = const Duration(milliseconds: 100),
    this.fadeOutDuration = const Duration(milliseconds: 100),
    this.width,
    this.height,
    this.fit,
    this.repeat = ImageRepeat.noRepeat,
    this.matchTextDirection = false,
    this.cacheManager,
    this.useOldImageOnUrlChange = false,
    this.color,
    this.filterQuality = FilterQuality.low,
    this.colorBlendMode,
    this.placeholderFadeInDuration,
    this.memoryScale = 1.0,
    this.maxWidthDiskCache,
    this.maxHeightDiskCache,
    this.imageBuilder,
    this.progressIndicatorBuilder,
    this.httpHeaders,
    this.cacheKey,
    this.autoExtractCacheKey = true, // 新增：是否自动从URL中提取cacheKey
  });

  final String imageUrl;
  final PlaceholderWidgetBuilder? placeholder;
  final LoadingErrorWidgetBuilder? errorWidget;
  final Duration fadeInDuration;
  final Duration fadeOutDuration;
  final double? width;
  final double? height;
  final BoxFit? fit;
  final ImageRepeat repeat;
  final bool matchTextDirection;
  final BaseCacheManager? cacheManager;
  final bool useOldImageOnUrlChange;
  final Color? color;
  final FilterQuality filterQuality;
  final BlendMode? colorBlendMode;
  final Duration? placeholderFadeInDuration;
  final double memoryScale;
  final int? maxWidthDiskCache;
  final int? maxHeightDiskCache;
  final ImageWidgetBuilder? imageBuilder;
  final ProgressIndicatorBuilder? progressIndicatorBuilder;
  final Map<String, String>? httpHeaders;
  final String? cacheKey;
  final bool autoExtractCacheKey; // 是否自动从URL中提取cacheKey

  /// 从URL中提取缓存键 图片key
  String _extractCacheKeyFromUrl(String url) {
    Uri uri = Uri.parse(url);
    String imgKey = uri.pathSegments.last;
    return imgKey;
  }

  @override
  Widget build(BuildContext context) {

    // 根据配置决定使用的缓存键
    final effectiveCacheKey = autoExtractCacheKey && cacheKey == null
        ? _extractCacheKeyFromUrl(imageUrl)
        : cacheKey;

    return CachedNetworkImage(
      imageUrl: imageUrl,
      imageBuilder: imageBuilder,
      placeholder: placeholder,
      progressIndicatorBuilder: progressIndicatorBuilder,
      errorWidget: errorWidget,
      fadeInDuration: fadeInDuration,
      fadeOutDuration: fadeOutDuration,
      width: width,
      height: height,
      fit: fit,
      repeat: repeat,
      matchTextDirection: matchTextDirection,
      cacheManager: cacheManager,
      useOldImageOnUrlChange: useOldImageOnUrlChange,
      color: color,
      filterQuality: filterQuality,
      colorBlendMode: colorBlendMode,
      placeholderFadeInDuration: placeholderFadeInDuration,
      maxWidthDiskCache: maxWidthDiskCache,
      maxHeightDiskCache: maxHeightDiskCache,
      httpHeaders: httpHeaders,
      cacheKey: effectiveCacheKey,
    );
  }
}


