import 'dart:typed_data';
import 'dart:ui';

import 'package:bilimusic/feature/player/logic/display/immersive_player_palette.dart';
import 'package:flutter/painting.dart' show HSLColor;
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('active lyrics stay white on neutral or nearly black covers', () {
    for (final Color edge in const <Color>[
      Color(0xFF000000),
      Color(0xFF100208),
      Color(0xFF555555),
    ]) {
      expect(_sample((x, y) => edge).lyricActiveColor, const Color(0xFFFFFFFF));
    }
    expect(
      fallbackImmersivePlayerPalette.lyricActiveColor,
      const Color(0xFFFFFFFF),
    );
  });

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
      expect(base.lightness, greaterThan(0.40));
    }
  });

  test('red lower edge stays vivid against cooler side colors', () {
    final ImmersivePlayerPalette palette = _sample((int x, int y) {
      if (y >= 78) return const Color(0xFF751415);
      if (x < 12 || x >= 84) return const Color(0xFF4878A5);
      return const Color(0xFFAC7E69);
    });

    expect(palette.edge.r, closeTo(0x6D / 255, 0.05));
    expect(palette.edge.g, closeTo(0x17 / 255, 0.04));
    expect(palette.edge.b, closeTo(0x16 / 255, 0.04));
    final Color active = palette.lyricActiveColor;
    expect(active.r, 1);
    expect(active.g, closeTo(0x77 / 255, 0.02));
    expect(active.b, closeTo(0x79 / 255, 0.02));
  });

  test('pale cyan artwork stays cyan beneath the playback controls', () {
    const Color sky = Color(0xFFA0C5CD);
    final ImmersivePlayerPalette palette = _sample((int x, int y) {
      if (x >= 28 && x < 68 && y >= 42 && y < 64) {
        return const Color(0xFFF5F9F9);
      }
      if (x >= 40 && x < 56 && y >= 80 && y < 94) {
        return const Color(0xFF7D8E87);
      }
      return sky;
    });

    final HSLColor bottom = HSLColor.fromColor(palette.edge);
    expect(bottom.hue, closeTo(HSLColor.fromColor(sky).hue, 7));
    expect(bottom.saturation, greaterThan(0.30));
    final HSLColor active = HSLColor.fromColor(palette.lyricActiveColor);
    expect(active.hue, closeTo(bottom.hue, 1));
    expect(active.lightness, closeTo(0.85, 0.02));
    expect(active.saturation, greaterThan(0.9));
    expect(palette.edge.r, closeTo(0x67 / 255, 0.04));
    expect(palette.edge.g, closeTo(0xB0 / 255, 0.04));
    expect(palette.edge.b, closeTo(0xBE / 255, 0.04));
    expect(palette.edge.computeLuminance(), inInclusiveRange(0.30, 0.42));
    expect(
      palette.edge.computeLuminance(),
      greaterThan(palette.ambient.computeLuminance()),
    );
  });

  test('white artwork does not trigger the light color boost', () {
    final ImmersivePlayerPalette palette = _sample(
      (int x, int y) => const Color(0xFFF5F5F5),
    );

    expect(palette.edge.computeLuminance(), lessThan(0.105));
  });

  test(
    'samples the visible center crop rather than the source image edges',
    () {
      Color cover(int x, int y) =>
          x < 27 || x >= 69 ? const Color(0xFFEFBA28) : const Color(0xFF295FA3);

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
