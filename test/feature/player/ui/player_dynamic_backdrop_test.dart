import 'package:bilimusic/feature/player/logic/display/immersive_player_palette.dart';
import 'package:bilimusic/feature/player/ui/components/player_dynamic_backdrop.dart';
import 'package:bilimusic/feature/player/ui/mobile/portrait/immersive_player_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('immersive backdrop keeps ambient color near the artwork edge', (
    WidgetTester tester,
  ) async {
    const ImmersivePlayerPalette palette = (
      edge: Color(0xFF0D151D),
      ambient: Color(0xFF132B3C),
    );
    for (final double artworkFraction in <double>[0.48, 0.55]) {
      await tester.pumpWidget(
        MaterialApp(
          home: ImmersivePlayerBackdrop(
            palette: palette,
            artworkFraction: artworkFraction,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final DecoratedBox box = tester.widget<DecoratedBox>(
        find.descendant(
          of: find.byType(ImmersivePlayerBackdrop),
          matching: find.byType(DecoratedBox),
        ),
      );
      final LinearGradient gradient =
          (box.decoration as BoxDecoration).gradient! as LinearGradient;
      expect(gradient.colors.first, palette.edge);
      expect(
        gradient.stops![gradient.colors.indexOf(palette.ambient)],
        artworkFraction,
      );
      expect(gradient.colors.last, palette.edge);
    }
  });

  testWidgets(
    'mobile backdrop keeps cover color up top and fades toward controls',
    (WidgetTester tester) async {
      final ColorScheme scheme = ColorScheme.fromSeed(seedColor: Colors.teal);
      const Color vividBlue = Color(0xFF276AA7);
      final List<Color> mobile = await _gradient(tester, scheme, vividBlue);
      final List<Color> desktop = await _gradient(
        tester,
        scheme,
        vividBlue,
        variant: PlayerBackdropVariant.desktop,
      );
      final List<Color> preview = await _gradient(
        tester,
        scheme,
        vividBlue,
        variant: PlayerBackdropVariant.preview,
      );
      expect(
        mobile.first.computeLuminance(),
        lessThan(desktop.first.computeLuminance() - 0.05),
      );
      expect(
        mobile.first.b - mobile.first.r,
        greaterThan(desktop.first.b - desktop.first.r + 0.05),
      );
      expect(
        mobile.first.computeLuminance(),
        lessThan(mobile[1].computeLuminance()),
      );
      expect(
        mobile[1].computeLuminance(),
        lessThan(mobile.last.computeLuminance()),
      );
      expect(preview, desktop);

      final List<Color> paleBlue = await _gradient(
        tester,
        scheme,
        const Color(0xFFD1E1EE),
      );
      expect(
        paleBlue.first.computeLuminance(),
        greaterThan(mobile.first.computeLuminance()),
      );
      final List<Color> gray = await _gradient(tester, scheme, Colors.grey);
      expect(HSLColor.fromColor(gray.first).saturation, lessThan(0.05));
    },
  );

  for (final Brightness brightness in Brightness.values) {
    testWidgets('mobile backdrop keeps foreground contrast in $brightness', (
      WidgetTester tester,
    ) async {
      final ColorScheme scheme = ColorScheme.fromSeed(
        seedColor: Colors.teal,
        brightness: brightness,
      );
      for (final Color seed in <Color>[
        Colors.black,
        Colors.white,
        Colors.blue,
        Colors.yellow,
        Colors.red,
      ]) {
        final List<Color> colors = await _gradient(tester, scheme, seed);
        final double text = scheme.onSurfaceVariant.computeLuminance();
        for (final (int index, Color color) in colors.indexed) {
          final double background = color.computeLuminance();
          final double contrast = brightness == Brightness.light
              ? (background + 0.05) / (text + 0.05)
              : (text + 0.05) / (background + 0.05);
          expect(
            contrast,
            greaterThanOrEqualTo(index == 0 ? 3 : 4.5),
            reason: '$seed at stop $index',
          );
        }
      }
      const Color blue = Color(0xFF2A83D2);
      const Color rose = Color(0xFFC75169);
      final List<Color> single = await _gradient(tester, scheme, blue);
      final List<Color> twoTone = await _gradient(
        tester,
        scheme,
        blue,
        transitionColor: rose,
      );
      expect(twoTone.first, single.first);
      expect(twoTone.last, scheme.surface);
      expect(twoTone[1].r, greaterThan(single[1].r + 0.02));
      final double middle = twoTone[1].computeLuminance();
      final double text = scheme.onSurfaceVariant.computeLuminance();
      expect(
        brightness == Brightness.light
            ? (middle + 0.05) / (text + 0.05)
            : (text + 0.05) / (middle + 0.05),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        await _gradient(
          tester,
          scheme,
          blue,
          transitionColor: rose,
          variant: PlayerBackdropVariant.desktop,
        ),
        await _gradient(
          tester,
          scheme,
          blue,
          variant: PlayerBackdropVariant.desktop,
        ),
      );

      final List<Color> fallback = await _gradient(tester, scheme, null);
      expect(
        fallback,
        await _gradient(
          tester,
          scheme,
          null,
          variant: PlayerBackdropVariant.preview,
        ),
      );
    });
  }
}

Future<List<Color>> _gradient(
  WidgetTester tester,
  ColorScheme scheme,
  Color? baseColor, {
  Color? transitionColor,
  PlayerBackdropVariant variant = PlayerBackdropVariant.mobile,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(colorScheme: scheme),
      home: PlayerDynamicBackdrop(
        baseColor: baseColor,
        transitionColor: transitionColor,
        variant: variant,
      ),
    ),
  );
  await tester.pumpAndSettle();
  final DecoratedBox box = tester.widget<DecoratedBox>(
    find
        .descendant(
          of: find.byType(PlayerDynamicBackdrop),
          matching: find.byType(DecoratedBox),
        )
        .first,
  );
  return ((box.decoration as BoxDecoration).gradient! as LinearGradient).colors;
}
