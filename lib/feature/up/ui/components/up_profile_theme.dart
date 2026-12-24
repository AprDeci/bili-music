import 'package:bilimusic/feature/player/logic/display/player_cover_color_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class UpProfileTheme extends ConsumerWidget {
  const UpProfileTheme({
    super.key,
    required this.avatarUrl,
    required this.child,
  });

  final String? avatarUrl;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final String url = avatarUrl?.trim() ?? '';
    final List<Color>? palette = url.isEmpty
        ? null
        : ref.watch(artworkPaletteProvider(url)).asData?.value;
    final ColorScheme colors = palette == null || palette.isEmpty
        ? theme.colorScheme
        : _profileColors(palette, theme.brightness);

    return AnimatedTheme(
      data: theme.copyWith(
        colorScheme: colors,
        scaffoldBackgroundColor: colors.surface,
      ),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
      child: child,
    );
  }

  ColorScheme _profileColors(List<Color> palette, Brightness brightness) {
    final bool dark = brightness == Brightness.dark;
    final Color seed = palette.first;
    final Color transition = palette.length > 1 ? palette[1] : seed;

    Color tone(Color color, double lightness, double saturation) {
      final HSLColor hsl = HSLColor.fromColor(color);
      return hsl
          .withSaturation(hsl.saturation.clamp(0.0, saturation))
          .withLightness(lightness)
          .toColor();
    }

    final Color background = tone(seed, dark ? .125 : .945, dark ? .28 : .44);
    final Color bridge = tone(transition, dark ? .26 : .83, .48);
    return ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
    ).copyWith(
      surface: background,
      surfaceContainerHigh: Color.lerp(background, bridge, .72),
    );
  }
}
