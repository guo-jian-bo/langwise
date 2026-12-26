import 'package:cached_network_image_ce/cached_network_image.dart';
import 'package:flutter/material.dart';

import 'resource_cache_manager.dart';
import '../../enums/resource_type.dart';

class CachedImage extends StatelessWidget {
  const CachedImage({
    super.key,
    required this.url,
    this.cacheKey,
    this.width,
    this.height,
    this.fit,
    this.alignment = Alignment.center,
    this.placeholder,
    this.placeholderBuilder,
    this.errorWidget,
    this.errorBuilder,
    this.fadeInDuration = const Duration(milliseconds: 100),
    this.headers,
    this.color,
    this.colorBlendMode,
    this.repeat = ImageRepeat.noRepeat,
    this.scale = 1.0,
    this.frameBuilder,
    this.semanticLabel,
    this.excludeFromSemantics = false,
    this.filterQuality = FilterQuality.medium,
    this.centerSlice,
    this.matchTextDirection = false,
    this.gaplessPlayback = false,
    this.isAntiAlias = false,
    this.useCache = true,
  });

  final String url;
  final String? cacheKey;

  final double? width;
  final double? height;
  final BoxFit? fit;
  final Alignment alignment;

  final Widget? placeholder;
  final Widget Function(BuildContext context, double? progress)? placeholderBuilder;

  final Widget? errorWidget;
  final Widget Function(BuildContext context, Object error)? errorBuilder;

  final Duration fadeInDuration;
  final Map<String, String>? headers;

  final Color? color;
  final BlendMode? colorBlendMode;
  final ImageRepeat repeat;
  final double scale;
  final ImageFrameBuilder? frameBuilder;
  final String? semanticLabel;
  final bool excludeFromSemantics;
  final FilterQuality filterQuality;
  final Rect? centerSlice;
  final bool matchTextDirection;
  final bool gaplessPlayback;
  final bool isAntiAlias;
  final bool useCache;

  Widget _defaultPlaceholder() {
    return SizedBox(
      width: width,
      height: height,
      child: const Center(child: CircularProgressIndicator()),
    );
  }

  Widget _defaultErrorWidget() {
    return SizedBox(
      width: width,
      height: height,
      child: Center(
        child: Icon(
          Icons.broken_image_outlined,
          size: (width ?? 40) * 0.8,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final effectiveKey = cacheKey ?? ResourceCacheManager.instance.extractKey(url);
    final normalizedKey = _normalizeKey(effectiveKey);

    if (!useCache) {
      return Image.network(
        url,
        headers: headers,
        width: width,
        height: height,
        fit: fit,
        alignment: alignment,
        color: color,
        colorBlendMode: colorBlendMode,
        repeat: repeat,
        scale: scale,
        frameBuilder: frameBuilder,
        semanticLabel: semanticLabel,
        excludeFromSemantics: excludeFromSemantics,
        filterQuality: filterQuality,
        centerSlice: centerSlice,
        matchTextDirection: matchTextDirection,
        gaplessPlayback: gaplessPlayback,
        isAntiAlias: isAntiAlias,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          final expected = loadingProgress.expectedTotalBytes;
          final loaded = loadingProgress.cumulativeBytesLoaded;
          final progress = (expected != null && expected > 0) ? loaded / expected : null;
          if (placeholderBuilder != null) {
            return placeholderBuilder!(context, progress);
          }
          return placeholder ?? _defaultPlaceholder();
        },
        errorBuilder: (context, error, stackTrace) {
          if (errorBuilder != null) {
            return errorBuilder!(context, error);
          }
          return errorWidget ?? _defaultErrorWidget();
        },
      );
    }

    final placeholderBuilderForCni = placeholderBuilder == null
        ? null
        : (BuildContext context, String url) => placeholderBuilder!(context, null);

    final progressBuilderForCni = placeholderBuilder == null
        ? null
        : (BuildContext context, String url, DownloadProgress progress) =>
            placeholderBuilder!(context, progress.progress);

    return CachedNetworkImage(
      imageUrl: url,
      cacheKey: normalizedKey.isEmpty ? null : normalizedKey,
      cacheManager: ResourceCacheManager.instance.cacheManager,
      httpHeaders: headers,
      placeholder: placeholderBuilderForCni ??
          (BuildContext context, String url) => placeholder ?? _defaultPlaceholder(),
      progressIndicatorBuilder: progressBuilderForCni,
      errorBuilder: (context, error, stackTrace) {
        if (errorBuilder != null) {
          return errorBuilder!(context, error);
        }
        return errorWidget ?? _defaultErrorWidget();
      },
      imageBuilder: (context, imageProvider) {
        ResourceCacheManager.instance.touch(normalizedKey, ResourceType.image);
        return Image(
          image: imageProvider,
          width: width,
          height: height,
          fit: fit,
          alignment: alignment,
          color: color,
          colorBlendMode: colorBlendMode,
          repeat: repeat,
          frameBuilder: frameBuilder,
          semanticLabel: semanticLabel,
          excludeFromSemantics: excludeFromSemantics,
          filterQuality: filterQuality,
          centerSlice: centerSlice,
          matchTextDirection: matchTextDirection,
          gaplessPlayback: gaplessPlayback,
          isAntiAlias: isAntiAlias,
        );
      },
      scale: scale,
      fadeInDuration: fadeInDuration,
      fadeOutDuration: Duration.zero,
    );
  }

  String _normalizeKey(String key) {
    if (key.isEmpty) return '';
    final dotIndex = key.lastIndexOf('.');
    if (dotIndex > 0) return key.substring(0, dotIndex);
    return key;
  }
}
