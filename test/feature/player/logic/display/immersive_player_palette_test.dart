import 'dart:typed_data';
import 'dart:ui';

import 'package:bilimusic/feature/player/logic/display/immersive_player_palette.dart';
import 'package:flutter/painting.dart' show HSLColor;
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('black artwork stays dark even with a large gold logo and caption', () {
    final ImmersivePlayerPalette palette = _sample((int x, int y) {
      final bool logo = x >= 13 && x < 83 && y >= 9 && y < 69;
      final bool caption = x >= 16 && x < 80 && y >= 79 && y < 92;
      return logo || caption
          ? const Color(0xFFFFCF30)
          : const Color(0xFF000000);
    });

    expect(palette.edge, const Color(0xFF000000));
    expect(palette.ambient.computeLuminance(), lessThan(0.013));
  });

  test('colored edges retain their color behind the playback controls', () {
    for (final Color background in <Color>[
      const Color(0xFF398CDC),
      const Color(0xFFD53D60),
      const Color(0xFFE6BA22),
    ]) {
      final ImmersivePlayerPalette palette = _sample((int x, int y) {
        return x >= 20 && x < 76 && y < 78
            ? const Color(0xFFF5F5F5)
            : background;
      });

      final HSLColor base = HSLColor.fromColor(palette.edge);
      final HSLColor ambient = HSLColor.fromColor(palette.ambient);
      expect(base.hue, closeTo(HSLColor.fromColor(background).hue, 3));
      expect(base.saturation, greaterThan(0.3));
      expect(base.lightness, greaterThan(ambient.lightness * 0.8));
      for (final Color color in <Color>[palette.edge, palette.ambient]) {
        final double contrast = 1.05 / (color.computeLuminance() + 0.05);
        expect(contrast, greaterThanOrEqualTo(6.7));
      }
    }
  });

  test('red lower edge stays vivid against cooler side colors', () {
    final ImmersivePlayerPalette palette = _sample((int x, int y) {
      if (y >= 78) return const Color(0xFFB11825);
      if (x < 12 || x >= 84) return const Color(0xFF4878A5);
      return const Color(0xFFAC7E69);
    });

    expect(palette.edge.r, greaterThan(0.34));
    expect(palette.edge.r - palette.edge.b, greaterThan(0.13));
  });

  test(
    'samples the visible center crop rather than the source image edges',
    () {
      Color cover(int x, int y) =>
          x < 24 || x >= 72 ? const Color(0xFFEFBA28) : const Color(0xFF295FA3);

      final ImmersivePlayerPalette portrait = _sample(cover, aspectRatio: 0.5);
      final ImmersivePlayerPalette square = _sample(cover);

      expect(portrait.ambient.b, greaterThan(portrait.ambient.r));
      expect(square.ambient.r, greaterThan(square.ambient.b));
    },
  );

  test('falls back when an artwork region cannot be sampled', () {
    expect(
      sampleImmersivePlayerPalette(ByteData(0), 0, 0, 1),
      fallbackImmersivePlayerPalette,
    );
  });
}

ImmersivePlayerPalette _sample(
  Color Function(int x, int y) paint, {
  double aspectRatio = 1,
}) {
  const int extent = 96;
  final ByteData pixels = ByteData(extent * extent * 4);
  for (int y = 0; y < extent; y++) {
    for (int x = 0; x < extent; x++) {
      final int argb = paint(x, y).toARGB32();
      final int offset = (y * extent + x) * 4;
      pixels.setUint32(offset, ((argb & 0xFFFFFF) << 8) | (argb >> 24));
    }
  }
  return sampleImmersivePlayerPalette(pixels, extent, extent, aspectRatio);
}
