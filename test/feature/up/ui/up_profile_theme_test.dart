import 'package:bilimusic/feature/player/logic/display/player_cover_color_provider.dart';
import 'package:bilimusic/feature/up/ui/components/up_profile_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('animates avatar tones and restores the $brightness theme', (
      tester,
    ) async {
      final base = ThemeData(brightness: brightness);
      final avatar = ValueNotifier<String>('warm');
      addTearDown(avatar.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            artworkPaletteProvider('warm').overrideWith(
              (ref) async => const <Color>[Colors.orange, Colors.pink],
            ),
            artworkPaletteProvider('cool').overrideWith(
              (ref) async => const <Color>[Colors.orange, Colors.blue],
            ),
            artworkPaletteProvider('empty')
                .overrideWith((ref) async => const <Color>[]),
          ],
          child: MaterialApp(
            theme: base,
            home: ValueListenableBuilder<String>(
              valueListenable: avatar,
              builder: (context, url, _) => UpProfileTheme(
                avatarUrl: url,
                child: const Scaffold(body: Text('UP')),
              ),
            ),
          ),
        ),
      );

      ThemeData page() => Theme.of(tester.element(find.text('UP')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      final Color intermediate = page().colorScheme.surface;
      await tester.pumpAndSettle();
      final ColorScheme warm = page().colorScheme;
      expect(warm.brightness, brightness);
      expect(warm.surface, isNot(base.colorScheme.surface));
      expect(intermediate, isNot(base.colorScheme.surface));
      expect(intermediate, isNot(warm.surface));
      expect(page().scaffoldBackgroundColor, warm.surface);
      expect(warm.primary, isNot(base.colorScheme.primary));
      final double background = warm.surface.computeLuminance();
      final double foreground = warm.primary.computeLuminance();
      final double contrast = (foreground + .05) / (background + .05);
      expect(contrast > 1 ? contrast : 1 / contrast, greaterThan(3));

      avatar.value = 'cool';
      await tester.pumpAndSettle();
      expect(page().colorScheme.surface, warm.surface);
      expect(
        page().colorScheme.surfaceContainerHigh,
        isNot(warm.surfaceContainerHigh),
      );

      avatar.value = 'empty';
      await tester.pumpAndSettle();
      expect(page().colorScheme.surface, base.colorScheme.surface);
      expect(page().colorScheme.primary, base.colorScheme.primary);
    });
  }
}
