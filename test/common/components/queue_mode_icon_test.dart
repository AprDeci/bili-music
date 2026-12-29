import 'package:bilimusic/common/components/queue_mode_icon.dart';
import 'package:bilimusic/feature/player/domain/player_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kubai_icons/line.dart';

void main() {
  testWidgets('queue mode animates once per change, not on rebuild', (
    tester,
  ) async {
    Future<void> showMode(PlayerQueueMode mode) async {
      await tester.pumpWidget(
        MaterialApp(home: Center(child: queueModeIcon(mode))),
      );
    }

    await showMode(PlayerQueueMode.sequence);
    await tester.pumpAndSettle();
    final icon = find.byType(KubaiLineIcon);
    expect(tester.getSize(icon), const Size.square(22));
    expect(tester.widget<KubaiLineIcon>(icon).icon, KubaiLineIcons.repeat);

    for (final (mode, expected) in [
      (PlayerQueueMode.singleRepeat, KubaiLineIcons.repeat1),
      (PlayerQueueMode.shuffle, KubaiLineIcons.shuffle),
      (PlayerQueueMode.sequence, KubaiLineIcons.repeat),
    ]) {
      await showMode(mode);
      expect(tester.widget<KubaiLineIcon>(icon).icon, expected);
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
      await showMode(mode);
      expect(tester.hasRunningAnimations, isFalse);
    }
  });
}
