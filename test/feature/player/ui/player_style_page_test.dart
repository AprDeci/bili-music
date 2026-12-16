import 'dart:io';

import 'package:bilimusic/core/hive/hive_keys.dart';
import 'package:bilimusic/feature/player/domain/player_style.dart';
import 'package:bilimusic/feature/player/logic/display/player_style_logic.dart';
import 'package:bilimusic/feature/player/ui/mobile/player_style_page.dart';
import 'package:bilimusic/feature/setting/ui/player_settings_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

void main() {
  late Directory tempDirectory;
  late Box<String> prefs;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp('player-style-test-');
    Hive.init(tempDirectory.path);
    prefs = await Hive.openBox<String>(HiveBoxNames.prefs);
  });

  tearDown(() async {
    await Hive.close();
    await tempDirectory.delete(recursive: true);
  });

  test(
    'missing and unrecognized styles fall back without rewriting prefs',
    () async {
      final ProviderContainer container = ProviderContainer.test();
      expect(container.read(playerStyleLogicProvider), PlayerStyle.classic);
      expect(prefs.get(HiveKeys.playerStyle), isNull);

      await prefs.put(HiveKeys.playerStyle, 'unrecognized');
      final ProviderContainer reopened = ProviderContainer.test();
      expect(reopened.read(playerStyleLogicProvider), PlayerStyle.classic);
      expect(prefs.get(HiveKeys.playerStyle), 'unrecognized');
    },
  );

  test('persists a style by ID and restores it in a new container', () async {
    final ProviderContainer container = ProviderContainer.test();
    await container
        .read(playerStyleLogicProvider.notifier)
        .setStyle(PlayerStyle.immersiveCover);
    expect(prefs.get(HiveKeys.playerStyle), 'immersive_cover');
    final ProviderContainer reopened = ProviderContainer.test();
    expect(reopened.read(playerStyleLogicProvider), PlayerStyle.immersiveCover);
  });

  testWidgets('player settings opens a vertical two-column style grid', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: PlayerSettingsPage())),
    );
    await tester.tap(find.text('播放器风格'));
    await tester.pumpAndSettle();

    expect(find.byType(PlayerStylePage), findsOneWidget);
    final GridView grid = tester.widget<GridView>(find.byType(GridView));
    expect(grid.scrollDirection, Axis.vertical);
    expect(
      (grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount)
          .crossAxisCount,
      2,
    );
    final Finder preview = find.byWidgetPredicate(
      (Widget widget) => widget is Image && widget.semanticLabel == '经典风格预览',
    );
    final Finder label = find.text('经典');
    final Finder button = find.widgetWithText(FilledButton, '使用中');
    expect(preview, findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (Widget widget) =>
            widget is Image && widget.semanticLabel == '沉浸式封面风格预览',
      ),
      findsOneWidget,
    );
    expect(
      tester.getBottomLeft(preview).dy,
      lessThan(tester.getTopLeft(label).dy),
    );
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    expect(tester.takeException(), isNull);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(PlayerSettingsPage), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
}
