import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:bilimusic/core/cache/cache_util.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/painting.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'immersive_player_palette.g.dart';

typedef ImmersivePlayerPalette = ({Color edge, Color ambient});

extension ImmersiveLyricColor on ImmersivePlayerPalette {
  Color get lyricActiveColor {
    final HSLColor tone = HSLColor.fromColor(edge);
    if (tone.saturation < 0.15 || tone.lightness < 0.08) {
      return const Color(0xFFFFFFFF);
    }
    return tone
        .withSaturation(1)
        .withLightness(0.65 + tone.lightness / 3)
        .toColor();
  }
}

const ImmersivePlayerPalette fallbackImmersivePlayerPalette = (
  edge: Color(0xFF535E68),
  ambient: Color(0xFF626B74),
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

  return await sampleCoverFrame(
        coverUrl,
        (pixels, width, height) =>
            sampleImmersivePlayerPalette(pixels, width, height, aspectRatio),
      ) ??
      fallbackImmersivePlayerPalette;
}

Future<T?> sampleCoverFrame<T>(
  String coverUrl,
  T? Function(ByteData, int, int) sample,
) async {
  if (coverUrl.isEmpty) return null;
  try {
    final ImageInfo frame = await _loadPaletteFrame(coverUrl);
    try {
      final ui.Image image = frame.image;
      final ByteData? pixels = await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      return pixels == null ? null : sample(pixels, image.width, image.height);
    } finally {
      frame.dispose();
    }
  } on Object {
    return null;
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

  const int grid = 23;
  final List<int> reds = [];
  final List<int> greens = [];
  final List<int> blues = [];
  for (int row = grid - 6; row < grid; row++) {
    final int y = (crop.top + crop.height * (row + 0.5) / grid).floor();
    for (int column = 0; column < grid; column++) {
      final int x = (crop.left + crop.width * (column + 0.5) / grid).floor();
      final int offset = (y * width + x) * 4;
      if (rgba.getUint8(offset + 3) < 128) continue;
      reds.add(rgba.getUint8(offset));
      greens.add(rgba.getUint8(offset + 1));
      blues.add(rgba.getUint8(offset + 2));
    }
  }

  if (reds.isEmpty) return fallbackImmersivePlayerPalette;
  int median(List<int> values) {
    values.sort();
    final int mid = values.length ~/ 2;
    return (values[mid] + values[(values.length - 1) ~/ 2]) ~/ 2;
  }

  final Color sample = Color.fromARGB(
    255,
    median(reds),
    median(greens),
    median(blues),
  );
  return _backdropFromEdge(HSLColor.fromColor(sample));
}

ImmersivePlayerPalette _backdropFromEdge(HSLColor tone) {
  final double saturation = (tone.saturation * 1.28).clamp(0.0, 0.66);
  final double lightness = (tone.lightness * (1 - 0.27 * tone.lightness)).clamp(
    0.0,
    0.34 + tone.saturation.clamp(0.0, 0.24),
  );
  final HSLColor edge = tone
      .withSaturation(saturation)
      .withLightness(lightness);
  final HSLColor ambient = edge
      .withSaturation(saturation * 0.62)
      .withLightness(lightness * 0.80 + 0.07);
  return (edge: edge.toColor(), ambient: ambient.toColor());
}
