import 'package:bilimusic/common/components/bar_icon_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kubai_icons/line.dart';

void main() {
  testWidgets('toolbar motion follows the whole enabled hit target', (
    tester,
  ) async {
    int taps = 0;
    Future<void> showButton({required bool enabled}) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: BarIconButton(
              width: 48,
              height: 48,
              icon: const KubaiLineIcon(KubaiLineIcons.settings),
              onPressed: enabled ? () => taps++ : null,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await showButton(enabled: true);
    final Offset edge =
        tester.getTopLeft(find.byType(BarIconButton)) + const Offset(4, 4);
    expect(tester.getRect(find.byType(KubaiLineIcon)).contains(edge), isFalse);
    await tester.tapAt(edge);
    await tester.pump(const Duration(milliseconds: 200));
    expect(taps, 1);
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pumpAndSettle();

    await showButton(enabled: false);
    await tester.tapAt(edge);
    await tester.pump();
    expect(taps, 1);
    expect(tester.hasRunningAnimations, isFalse);
  });
}
