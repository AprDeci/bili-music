import 'package:bilimusic/common/icons/track_metadata_icon.dart';
import 'package:bilimusic/feature/favorites/logic/favorites_view_mode_logic.dart';
import 'package:bilimusic/feature/favorites/ui/components/favorites_metadata_toolbar_buttons.dart';
import 'package:bilimusic/feature/metadata/domain/metadata_backfill_state.dart';
import 'package:bilimusic/feature/metadata/logic/metadata_backfill_controller.dart';
import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kubai_icons/line.dart';

import '../../../../support/line_icon_finder.dart';

void main() {
  for (final FavoriteListViewMode mode in FavoriteListViewMode.values) {
    testWidgets('toolbar shows the current view mode for $mode', (
      tester,
    ) async {
      int calls = 0;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            metadataBackfillControllerProvider.overrideWithValue(
              const MetadataBackfillState(),
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: Row(
                children: [
                  MetadataViewModeButton(
                    viewMode: mode,
                    onPressed: () => calls++,
                  ),
                  const MetadataBackfillButton(items: []),
                ],
              ),
            ),
          ),
        ),
      );
      final List<KubaiLineIcon> icons = tester
          .widgetList<KubaiLineIcon>(find.byType(KubaiLineIcon))
          .toList();
      expect(icons, hasLength(2));
      expect(
        find.byType(TrackMetadataIcon),
        mode == FavoriteListViewMode.metadata ? findsOneWidget : findsNothing,
      );
      if (mode == FavoriteListViewMode.video) {
        expect(icons.first.icon, KubaiLineIcons.squarePlay);
      }
      expect(icons.last.icon, KubaiLineIcons.wandSparkles);
      expect(
        find.byTooltip(
          mode == FavoriteListViewMode.metadata ? '切换到视频视图' : '切换到元信息视图',
        ),
        findsOneWidget,
      );
      await tester.tap(find.byType(MetadataViewModeButton));
      expect(calls, 1);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'metadata draws both fields on entry and respects reduced motion',
    (tester) async {
      Future<void> show(
        FavoriteListViewMode mode, {
        bool reduced = false,
      }) async {
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: reduced),
              child: Material(
                child: Center(
                  child: MetadataViewModeButton(
                    viewMode: mode,
                    buttonSize: 56,
                    iconSize: 32,
                    onPressed: () {},
                  ),
                ),
              ),
            ),
          ),
        );
      }

      final icon = find.byType(TrackMetadataIcon);
      void expectDetails() {
        expect(
          icon,
          paints
            ..something(
              (method, args) =>
                  method == #drawOval &&
                  args.first == const Rect.fromLTRB(11.5, 14.2, 16, 17.8),
            )
            ..line(p1: const Offset(8, 7), p2: const Offset(16, 7))
            ..line(p1: const Offset(8, 12), p2: const Offset(10, 12)),
        );
      }

      await show(FavoriteListViewMode.video);
      await tester.pumpAndSettle();
      await show(FavoriteListViewMode.metadata);
      expect(tester.getSize(icon), const Size.square(32));
      await tester.pump(const Duration(milliseconds: 100));
      expect(icon, paints..line(p1: const Offset(8, 7)));
      expect(icon, isNot(paints..line(p1: const Offset(8, 12))));
      await tester.pumpAndSettle();
      expectDetails();
      await show(FavoriteListViewMode.metadata);
      expect(tester.hasRunningAnimations, isFalse);
      await show(FavoriteListViewMode.video);
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pump(const Duration(milliseconds: 210));
      final video = tester.widget<KubaiLineIcon>(find.byType(KubaiLineIcon));
      expect(video.icon, KubaiLineIcons.squarePlay);
      expect(video.progress, closeTo(0.5, 0.01));
      await tester.pumpAndSettle();
      await show(FavoriteListViewMode.metadata, reduced: true);
      expectDetails();
      expect(tester.hasRunningAnimations, isFalse);
    },
  );

  testWidgets('backfill passes the collection playback context unchanged', (
    tester,
  ) async {
    const PlayableItem item = PlayableItem(
      aid: 1,
      bvid: 'BV1',
      title: 'Title',
      author: 'Author',
      coverUrl: '',
      collectionId: 'target',
    );
    final backfill = _FakeBackfillController(const MetadataBackfillState());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          metadataBackfillControllerProvider.overrideWith(() => backfill),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: Center(child: MetadataBackfillButton(items: [item])),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(MetadataBackfillButton));
    await tester.pumpAndSettle();
    expect(backfill.items, [item]);
    await tester.tap(findLineIcon(KubaiLineIcons.x));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows scanning title and live counts', (
    WidgetTester tester,
  ) async {
    await _pumpPopup(
      tester,
      state: const MetadataBackfillState(
        isRunning: true,
        processed: 2,
        total: 5,
        matched: 1,
      ),
    );

    expect(find.text('正在扫描'), findsOneWidget);
    expect(find.text('已找到 26，待更新 3，已更新 1'), findsOneWidget);
  });

  testWidgets('shows completed title when idle', (WidgetTester tester) async {
    await _pumpPopup(
      tester,
      state: const MetadataBackfillState(processed: 5, total: 5, matched: 4),
    );

    expect(find.text('扫描完成'), findsOneWidget);
    expect(find.text('已找到 26，待更新 0，已更新 4'), findsOneWidget);
  });

  testWidgets('renders without overflow', (WidgetTester tester) async {
    await _pumpPopup(tester, state: const MetadataBackfillState());

    expect(find.text('扫描完成'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Future<void> _pumpPopup(
  WidgetTester tester, {
  required MetadataBackfillState state,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        metadataBackfillControllerProvider.overrideWith(
          () => _FakeBackfillController(state),
        ),
      ],
      child: MaterialApp(
        home: Scaffold(body: Center(child: MetadataScanPopup(foundCount: 26))),
      ),
    ),
  );
  await tester.pump();
}

class _FakeBackfillController extends MetadataBackfillController {
  _FakeBackfillController(this._initial);

  final MetadataBackfillState _initial;
  List<PlayableItem> items = [];

  @override
  MetadataBackfillState build() => _initial;

  @override
  Future<int> backfillMissing(Iterable<PlayableItem> items) async {
    this.items = items.toList();
    return this.items.length;
  }
}
