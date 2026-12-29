import 'package:bilimusic/common/components/group_card.dart';
import 'package:bilimusic/core/layout/app_layout.dart';
import 'package:bilimusic/feature/daily/logic/daily_controller.dart';
import 'package:bilimusic/feature/daily/ui/daily_card.dart';
import 'package:bilimusic/feature/favorites/domain/favorites_state.dart';
import 'package:bilimusic/feature/favorites/logic/favorite_entry_metadata.dart';
import 'package:bilimusic/feature/favorites/logic/favorites_controller.dart';
import 'package:bilimusic/feature/favorites/logic/favorites_view_mode_logic.dart';
import 'package:bilimusic/feature/favorites/ui/car/car_favorite_collection_page.dart';
import 'package:bilimusic/feature/favorites/ui/components/collection_kind_tag.dart';
import 'package:bilimusic/feature/favorites/ui/components/desktop/desktop_favorite_collection_items_list.dart';
import 'package:bilimusic/feature/favorites/ui/components/favorite_collection_items_list.dart';
import 'package:bilimusic/feature/favorites/ui/components/favorites_metadata_toolbar_buttons.dart';
import 'package:bilimusic/feature/favorites/ui/desktop/desktop_favorite_collection_page.dart';
import 'package:bilimusic/feature/favorites/ui/favorite_collection_page.dart';
import 'package:bilimusic/feature/fm/logic/fm_controller.dart';
import 'package:bilimusic/feature/home/ui/components/recommendation_row.dart';
import 'package:bilimusic/feature/metadata/domain/metadata_backfill_state.dart';
import 'package:bilimusic/feature/metadata/logic/metadata_backfill_controller.dart';
import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:bilimusic/feature/player/domain/player_state.dart';
import 'package:bilimusic/feature/player/logic/player_controller.dart';
import 'package:bilimusic/feature/statistics/logic/statistics_tracker.dart';
import 'package:bilimusic/router/routers.dart';
import 'package:bilimusic/router/util/player_navigation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

final _tracks = List.generate(
  30,
  (i) => PlayableItem(
    aid: i + 1,
    bvid: 'BV$i',
    title: '曲目$i',
    author: '歌手',
    coverUrl: '',
  ),
);

class _Daily extends DailyController {
  int checks = 0;
  @override
  DailyState build() => (tracks: const [], date: null, busy: true, error: null);
  @override
  void checkDay() => checks++;
  void publish() => state = (
    tracks: _tracks,
    date: DateTime(2025, 2, 7),
    busy: false,
    error: null,
  );
}

class _Tracker extends Fake implements StatisticsTracker {
  @override
  Null read(String stableId) => null;
}

class _Player extends PlayerController {
  @override
  PlayerState build() => const PlayerState();
  final starts = <int>[];
  @override
  Future<void> setQueue(
    List<PlayableItem> items, {
    int startIndex = 0,
    String? sourceLabel,
    bool autoplay = true,
  }) async {
    expect(
      items.map((item) => item.stableId),
      _tracks.map((item) => item.stableId),
    );
    expect(sourceLabel, '每日推荐');
    starts.add(startIndex);
  }
}

void main() {
  for (final width in [280.0, 360.0, 760.0, 1200.0]) {
    testWidgets('daily and FM cards align, publish and play at $width', (
      tester,
    ) async {
      final daily = _Daily();
      final player = _Player();
      final car = width == 760;
      final desktop = width == 1200;
      final router = GoRouter(
        initialLocation: '/home',
        routes: [
          GoRoute(
            path: '/home',
            builder: (_, _) => Scaffold(
              body: SizedBox(
                width: width,
                child: RecommendationRow(car: car),
              ),
            ),
          ),
          GoRoute(
            path: '/profile',
            builder: (_, _) => const Scaffold(),
            routes:
                mobileTabs.singleWhere(
                      (tab) => tab['path'] == '/profile',
                    )['routes']
                    as List<RouteBase>,
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dailyControllerProvider.overrideWith(() => daily),
            favoritesControllerProvider.overrideWithValue(
              const FavoritesState(),
            ),
            playerControllerProvider.overrideWith(() => player),
            statisticsTrackerProvider.overrideWithValue(_Tracker()),
            favoritesViewModeLogicProvider('daily')
                .overrideWithValue(FavoriteListViewMode.video),
            metadataBackfillControllerProvider.overrideWithValue(
              const MetadataBackfillState(),
            ),
            favoriteEntryMetadataProvider(_tracks.first.contentId)
                .overrideWith((_) async => null),
            fmPreviewCoverProvider(_tracks.first)
                .overrideWith((_) async => null),
          ],
          child: AppLayoutScope(
            layout: car
                ? AppLayout.car
                : desktop
                ? AppLayout.desktop
                : AppLayout.mobile,
            child: MaterialApp.router(
              routerConfig: router,
              builder: (_, child) => Material(child: child),
            ),
          ),
        ),
      );
      expect(find.text('正在挑选歌曲…'), findsOneWidget);
      expect(find.text('30 首歌曲'), findsNothing);
      final observer =
          tester.state(find.byType(DailyCard)) as WidgetsBindingObserver;
      observer.didChangeAppLifecycleState(AppLifecycleState.resumed);
      expect(daily.checks, 2);
      daily.publish();
      await tester.pumpAndSettle();
      expect(find.text('30 首歌曲'), findsOneWidget);
      expect(find.text('07'), findsOneWidget);
      final cards = find.byType(GroupCard);
      expect(tester.getSize(cards.first), tester.getSize(cards.last));
      expect(player.starts, isEmpty);
      await tester.tap(find.byTooltip('播放每日推荐'));
      await tester.pumpAndSettle();
      expect(player.starts, [0]);
      await tester.tap(find.text('每日推荐'));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/profile/favorites/daily');
      expect(
        find.byType(
          car
              ? CarFavoriteCollectionPage
              : desktop
              ? DesktopFavoriteCollectionPage
              : FavoriteCollectionPage,
        ),
        findsOneWidget,
      );
      expect(find.text('播放全部'), findsNothing);
      expect(find.byType(EditableText), findsNothing);
      expect(find.byType(MetadataViewModeButton), findsNothing);
      expect(find.byType(MetadataBackfillButton), findsNothing);
      expect(find.byTooltip('排序方式'), findsNothing);
      expect(find.byTooltip('查找重复歌曲'), findsNothing);
      if (!car) {
        expect(find.byType(CollectionKindTag), findsOneWidget);
        expect(
          find.byType(
            desktop
                ? DesktopFavoriteCollectionItemsList
                : FavoriteCollectionItemsList,
          ),
          findsOneWidget,
        );
        await tester.longPress(find.text('曲目1'));
        await tester.pumpAndSettle();
        expect(find.text('已选 1 项'), findsOneWidget);
        expect(find.byTooltip('删除'), findsNothing);
        expect(find.text('删除'), findsNothing);
        await tester.tap(
          desktop ? find.text('退出批量操作') : find.byTooltip('退出批量操作'),
        );
        await tester.pumpAndSettle();
        expect(find.byType(EditableText), findsNothing);
        expect(find.byTooltip('排序方式'), findsNothing);
      }
      markPlayerPageVisible();
      addTearDown(markPlayerPageHidden);
      await tester.tap(find.text('曲目1').last);
      await tester.pumpAndSettle();
      expect(player.starts, [0, 1]);
      expect(tester.takeException(), isNull);
    });
  }
}
