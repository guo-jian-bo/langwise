import 'package:flutter/material.dart';

/// Web 端的 CachedImage stub 实现
/// 由于 resource_cache_package 不支持 Web，这里提供一个简单的网络图片实现
class CachedImage extends StatelessWidget {
  final String url;
  final Widget? errorWidget;
  final Widget? placeholder;
  final double? width;
  final double? height;
  final BoxFit? fit;
  final Duration? fadeInDuration;

  const CachedImage({
    super.key,
    required this.url,
    this.errorWidget,
    this.placeholder,
    this.width,
    this.height,
    this.fit,
    this.fadeInDuration,
  });

  @override
  Widget build(BuildContext context) {
    return Image.network(
      url,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (context, error, stackTrace) {
        return errorWidget ?? const Icon(Icons.broken_image);
      },
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return placeholder ?? const Center(child: CircularProgressIndicator());
      },
    );
  }
}
