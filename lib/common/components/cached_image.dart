import 'package:bilimusic/core/cache/cache_util.dart';
import 'package:bilimusic/core/layout/app_layout.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:kubai_icons/line.dart';

class CommonCachedImage extends StatelessWidget {
  const CommonCachedImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.placeholder,
    this.errorWidget,
    this.backgroundColor,
    this.backgroundGradient,
    this.fallbackIcon = KubaiLineIcons.image,
    this.iconColor,
    this.iconSize,
    this.thumbnailHeight,
    this.memCacheWidth,
    this.memCacheHeight,
    this.maxDiskCacheWidth,
    this.maxDiskCacheHeight,
  });

  static const int _defaultMinCacheExtent = 240;
  static const int _minDesktopThumbnailCacheExtent = 48;
  static const int _minThumbnailCacheExtent = 96;
  static const int _defaultMaxCacheExtent = 720;

  final String? imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final Widget? placeholder;
  final Widget? errorWidget;
  final Color? backgroundColor;
  final Gradient? backgroundGradient;
  final KubaiLineIconData fallbackIcon;
  final Color? iconColor;
  final double? iconSize;
  final double? thumbnailHeight;
  final int? memCacheWidth;
  final int? memCacheHeight;
  final int? maxDiskCacheWidth;
  final int? maxDiskCacheHeight;

  @override
  Widget build(BuildContext context) {
    final String resolvedUrl = imageUrl?.trim() ?? '';
    final Widget loadingState = placeholder ?? _buildDefaultFallback();
    final Widget failureState =
        errorWidget ?? placeholder ?? _buildDefaultFallback();
    final double devicePixelRatio = MediaQuery.devicePixelRatioOf(context);
    final int? widthExtent = _resolveCacheExtent(width, devicePixelRatio);
    final int? heightExtent = _resolveCacheExtent(height, devicePixelRatio);
    final int? thumbnailExtent = _resolveCacheExtent(
      thumbnailHeight,
      devicePixelRatio,
      minimum: AppLayout.isDesktopPlatform
          ? _minDesktopThumbnailCacheExtent
          : _minThumbnailCacheExtent,
    );

    Widget child;
    if (resolvedUrl.isEmpty) {
      child = failureState;
    } else {
      child = CachedNetworkImage(
        cacheManager: CacheUtil.imageCacheManager,
        imageUrl: resolvedUrl,
        width: width,
        height: height,
        fit: fit,
        memCacheWidth:
            memCacheWidth ?? (thumbnailExtent == null ? widthExtent : null),
        memCacheHeight: memCacheHeight ?? thumbnailExtent ?? heightExtent,
        maxWidthDiskCache: maxDiskCacheWidth ?? widthExtent,
        maxHeightDiskCache: maxDiskCacheHeight ?? heightExtent,
        filterQuality: FilterQuality.medium,
        placeholder: (BuildContext context, String url) => loadingState,
        errorWidget: (BuildContext context, String url, Object error) =>
            failureState,
      );
    }

    if (borderRadius != null) {
      child = ClipRRect(borderRadius: borderRadius!, child: child);
    }

    if (width != null || height != null) {
      child = SizedBox(width: width, height: height, child: child);
    }

    return child;
  }

  int? _resolveCacheExtent(
    double? logicalExtent,
    double devicePixelRatio, {
    int minimum = _defaultMinCacheExtent,
  }) {
    if (logicalExtent == null ||
        !logicalExtent.isFinite ||
        logicalExtent <= 0) {
      return null;
    }

    final int physicalExtent = (logicalExtent * devicePixelRatio).ceil();
    return physicalExtent.clamp(minimum, _defaultMaxCacheExtent);
  }

  Widget _buildDefaultFallback() {
    final Color resolvedIconColor = iconColor ?? const Color(0xFF7A8CA5);
    final double resolvedIconSize = iconSize ?? 24;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: backgroundGradient == null
            ? backgroundColor ?? const Color(0xFFF3F6FB)
            : null,
        gradient: backgroundGradient,
      ),
      child: Center(
        child: KubaiLineIcon(
          fallbackIcon,
          interactive: false,
          color: resolvedIconColor,
          size: resolvedIconSize,
        ),
      ),
    );
  }
}
