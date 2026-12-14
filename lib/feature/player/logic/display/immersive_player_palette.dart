import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:bilimusic/core/cache/cache_util.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/painting.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'immersive_player_palette.g.dart';

typedef ImmersivePlayerPalette = ({Color edge, Color ambient});

const ImmersivePlayerPalette fallbackImmersivePlayerPalette = (
  edge: Color(0xFF080808),
  ambient: Color(0xFF141414),
);

@riverpod
Future<ImmersivePlayerPalette> immersivePlayerPalette(
  Ref ref,
  String coverUrl,
  double aspectRatio,
) async {
  if (coverUrl.isEmpty || !aspectRatio.isFinite || aspectRatio <= 0) {
    return fallbackImmersivePlayerPalette;
  }

  try {
    final ImageInfo frame = await _loadPaletteFrame(coverUrl);
    try {
      final ui.Image image = frame.image;
      final ByteData? pixels = await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      return pixels == null
          ? fallbackImmersivePlayerPalette
          : sampleImmersivePlayerPalette(
              pixels,
              image.width,
              image.height,
              aspectRatio,
            );
    } finally {
      frame.dispose();
    }
  } on Object {
    return fallbackImmersivePlayerPalette;
  }
}

Future<ImageInfo> _loadPaletteFrame(String coverUrl) async {
  const int sampleExtent = 96;
  final ImageStream stream = CachedNetworkImageProvider(
    coverUrl,
    cacheManager: CacheUtil.imageCacheManager,
    maxWidth: sampleExtent,
    maxHeight: sampleExtent,
  ).resolve(ImageConfiguration.empty);
  final Completer<ImageInfo> firstFrame = Completer<ImageInfo>();
  final ImageStreamListener listener = ImageStreamListener(
    (ImageInfo frame, bool _) {
      if (firstFrame.isCompleted) {
        frame.dispose();
      } else {
        firstFrame.complete(frame);
      }
    },
    onError: (Object error, StackTrace? stackTrace) {
      if (!firstFrame.isCompleted) firstFrame.completeError(error, stackTrace);
    },
  );
  try {
    stream.addListener(listener);
    return await firstFrame.future.timeout(const Duration(seconds: 5));
  } finally {
    stream.removeListener(listener);
  }
}

ImmersivePlayerPalette sampleImmersivePlayerPalette(
  ByteData rgba,
  int width,
  int height,
  double aspectRatio,
) {
  if (width <= 0 ||
      height <= 0 ||
      rgba.lengthInBytes < width * height * 4 ||
      !aspectRatio.isFinite ||
      aspectRatio <= 0) {
    return fallbackImmersivePlayerPalette;
  }
  final Size imageSize = Size(width.toDouble(), height.toDouble());
  final Rect crop = Alignment.center.inscribe(
    applyBoxFit(BoxFit.cover, imageSize, Size(aspectRatio, 1)).source,
    Offset.zero & imageSize,
  );

  const int grid = 24;
  final _WeightedColor edges = _WeightedColor();
  final _WeightedColor shadows = _WeightedColor();
  for (int row = 0; row < grid; row++) {
    final int y = (crop.top + crop.height * (row + 0.5) / grid).floor();
    for (int column = 0; column < grid; column++) {
      final bool bottom = row >= grid - 4;
      final bool side = column < 3 || column >= grid - 3;
      if (!bottom && (!side || row < grid ~/ 3)) continue;

      final int x = (crop.left + crop.width * (column + 0.5) / grid).floor();
      final int offset = (y * width + x) * 4;
      final int red = rgba.getUint8(offset);
      final int green = rgba.getUint8(offset + 1);
      final int blue = rgba.getUint8(offset + 2);
      final int weight = bottom ? 2 : 1;
      edges.add(red, green, blue, weight);
      if (red < 48 && green < 48 && blue < 48) {
        shadows.add(red, green, blue, weight);
      }
    }
  }

  final bool mostlyDark = shadows.weight >= edges.weight * 0.55;
  final Color edge = mostlyDark ? shadows.average : edges.average;
  final Color seed = mostlyDark ? Color.lerp(edge, edges.average, 0.15)! : edge;
  final HSLColor tone = HSLColor.fromColor(seed);
  final HSLColor backdropTone = tone.withSaturation(
    tone.saturation.clamp(0.0, mostlyDark ? 0.18 : 0.68),
  );
  final double ambientLightness = mostlyDark
      ? (tone.lightness * 0.55).clamp(0.05, 0.11)
      : _readableLightness(
          backdropTone,
          (tone.lightness * 0.74).clamp(0.06, 0.27),
        );

  return (
    edge: mostlyDark
        ? edge
        : backdropTone.withLightness(ambientLightness * 0.94).toColor(),
    ambient: backdropTone.withLightness(ambientLightness).toColor(),
  );
}

double _readableLightness(HSLColor tone, double lightness) {
  const double maxLuminance = 0.105;
  if (tone.withLightness(lightness).toColor().computeLuminance() <=
      maxLuminance) {
    return lightness;
  }

  double low = 0;
  double high = lightness;
  for (int i = 0; i < 8; i++) {
    final double mid = (low + high) / 2;
    if (tone.withLightness(mid).toColor().computeLuminance() <= maxLuminance) {
      low = mid;
    } else {
      high = mid;
    }
  }
  return low;
}

class _WeightedColor {
  int weight = 0;
  int _red = 0;
  int _green = 0;
  int _blue = 0;

  void add(int red, int green, int blue, int weight) {
    this.weight += weight;
    _red += red * weight;
    _green += green * weight;
    _blue += blue * weight;
  }

  Color get average => Color.fromARGB(
    255,
    (_red / weight).round(),
    (_green / weight).round(),
    (_blue / weight).round(),
  );
}
