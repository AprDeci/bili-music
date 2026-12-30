import 'package:bilimusic/common/bm_icons.dart';
import 'package:bilimusic/common/components/badged_icon_button.dart';
import 'package:bilimusic/common/icons/bm_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('original glyphs animate on touch and return to rest', (
    tester,
  ) async {
    const icons = [
      BmIcon.bilier(),
      BmIcon.desktopLyrics(),
      BmIcon.translate(),
      BmIcon.importRight(),
    ];
    const glyphs = [
      BmIcons.bilier,
      BmIcons.desktopLyrics,
      BmIcons.translate,
      BmIcons.importright,
    ];
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(child: Row(children: icons)),
      ),
    );
    for (int i = 0; i < icons.length; i++) {
      final icon = find.byWidget(icons[i]);
      expect(find.byIcon(glyphs[i]), findsOneWidget);
      await tester.tap(icon);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.hasRunningAnimations, isTrue);
      expect(
        find.descendant(of: icon, matching: find.byType(Transform)),
        findsWidgets,
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(glyphs[i]), findsOneWidget);
      expect(
        find.descendant(of: icon, matching: find.byType(Transform)),
        findsNothing,
      );
    }
  });

  testWidgets('playlist folder uses the toolbar theme and a rotating plus', (
    tester,
  ) async {
    await tester.pumpWidget(
      const Center(
        child: IconTheme(
          data: IconThemeData(size: 20, color: Colors.green),
          child: BmIcon.folderPlus(),
        ),
      ),
    );
    final icon = find.byType(BmIcon);
    expect(tester.getSize(icon), const Size.square(20));
    expect(
      icon,
      paints
        ..path(style: PaintingStyle.stroke, color: Colors.green, strokeWidth: 2)
        ..translate(x: 19, y: 19)
        ..line(p1: const Offset(-3, 0), p2: const Offset(3, 0))
        ..line(p1: const Offset(0, -3), p2: const Offset(0, 3)),
    );
    await tester.tap(icon);
    await tester.pump();
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pumpAndSettle();
  });

  testWidgets('part triangles are outlines with and without a number', (
    tester,
  ) async {
    for (final badge in [false, true]) {
      await tester.pumpWidget(
        Center(
          child: IconTheme(
            data: const IconThemeData(size: 22, color: Colors.green),
            child: BmIcon.parts(badge: badge),
          ),
        ),
      );
      final icon = find.byType(BmIcon);
      expect(tester.getSize(icon), const Size.square(22));
      expect(
        icon,
        paints
          ..line(p1: const Offset(3, 5), p2: Offset(badge ? 11 : 21, 5))
          ..path(
            style: PaintingStyle.stroke,
            color: Colors.green,
            includes: const [Offset(17, 15)],
          ),
      );
    }
  });

  testWidgets('disabled part button hides the number and closes the gap', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: BadgedIconButton(
            noBadgeIcon: BmIcon.parts(),
            badgeIcon: BmIcon.parts(badge: true),
            badge: 'P123',
            onPressed: null,
          ),
        ),
      ),
    );
    expect(find.text('P123'), findsNothing);
    expect(find.byType(BmIcon), paints..line(p2: const Offset(21, 5)));
    await tester.tap(find.byType(BadgedIconButton));
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('badge motion respects reduced motion and does not steal taps', (
    tester,
  ) async {
    int taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Center(
            child: BadgedIconButton(
              noBadgeIcon: const SizedBox(),
              badgeIcon: const BmIcon.commentBadge(),
              badge: '999+',
              onPressed: () => taps++,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('999+'), findsOneWidget);
    await tester.tap(find.byType(BmIcon));
    await tester.pump();
    expect(taps, 1);
    expect(tester.hasRunningAnimations, isFalse);
  });
}
