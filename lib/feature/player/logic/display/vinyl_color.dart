import 'dart:math' as math;
import 'dart:typed_data';

import 'package:bilimusic/feature/player/logic/display/immersive_player_palette.dart';
import 'package:flutter/painting.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'vinyl_color.g.dart';

@riverpod
Future<Color?> vinylColor(Ref ref, String coverUrl) =>
    sampleCoverFrame(coverUrl, sampleVinylColor);

Color? sampleVinylColor(ByteData rgba, int width, int height) {
  final size = math.min(width, height);
  if (size <= 0 || rgba.lengthInBytes < width * height * 4) return null;
  final bins = List.generate(36, (_) => _HueGroup());
  final grid = math.min(size, 64);
  var total = 0;
  for (var row = 0; row < grid; row++) {
    final dy = (row + .5) / grid - .5;
    final y = (height / 2 + dy * size).floor();
    for (var col = 0; col < grid; col++) {
      final dx = (col + .5) / grid - .5;
      if (dx * dx + dy * dy > .25) continue;
      final x = (width / 2 + dx * size).floor();
      final offset = (y * width + x) * 4;
      if (rgba.getUint8(offset + 3) < 200) continue;
      final r = rgba.getUint8(offset);
      final g = rgba.getUint8(offset + 1);
      final b = rgba.getUint8(offset + 2);
      final tone = HSLColor.fromColor(Color.fromARGB(255, r, g, b));
      if (tone.lightness < .08 ||
          tone.lightness > .92 ||
          tone.saturation < .12) {
        continue;
      }
      total++;
      final index = (tone.hue / 10).round();
      for (var i = index - 1; i <= index + 1; i++) {
        final bin = bins[i % bins.length];
        bin.count++;
        bin.red += r;
        bin.green += g;
        bin.blue += b;
      }
    }
  }
  Color? dominant;
  var best = 0.0;
  for (final bin in bins) {
    if (bin.count == 0) continue;
    final color = bin.average;
    final tone = HSLColor.fromColor(color);
    final score =
        .7 * bin.count / total +
        .2 * tone.saturation +
        .1 * (1 - (tone.lightness - .5).abs() * 2);
    if (score > best) {
      best = score;
      dominant = color;
    }
  }
  return dominant;
}

class _HueGroup {
  int count = 0;
  int red = 0;
  int green = 0;
  int blue = 0;

  Color get average =>
      Color.fromARGB(255, red ~/ count, green ~/ count, blue ~/ count);
}
