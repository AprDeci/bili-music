import 'package:bilimusic/core/layout/shell_content_insets.dart';
import 'package:bilimusic/core/theme/app_theme.dart';
import 'package:bilimusic/core/theme/theme_catalog.dart';
import 'package:bilimusic/feature/favorites/domain/favorite_collection.dart';
import 'package:bilimusic/feature/favorites/domain/favorite_entry.dart';
import 'package:bilimusic/feature/favorites/domain/favorite_membership.dart';
import 'package:bilimusic/feature/favorites/domain/favorites_state.dart';
import 'package:bilimusic/feature/favorites/logic/favorite_collection_entries.dart';
import 'package:bilimusic/feature/favorites/logic/favorite_entry_metadata.dart';
import 'package:bilimusic/feature/favorites/logic/favorites_controller.dart';
import 'package:bilimusic/feature/favorites/logic/favorites_view_mode_logic.dart';
import 'package:bilimusic/feature/favorites/ui/favorite_collection_page.dart';
import 'package:bilimusic/feature/favorites/ui/favorite_duplicates_page.dart';
import 'package:bilimusic/feature/metadata/domain/metadata.dart';
import 'package:bilimusic/feature/player/domain/player_state.dart';
import 'package:bilimusic/feature/player/logic/chapters/chapter_cache_provider.dart';
import 'package:bilimusic/feature/player/logic/player_controller.dart';
import 'package:bilimusic/feature/statistics/logic/statistics_tracker.dart';
import 'package:bilimusic/feature/statistics/domain/song_statistics.dart';
import 'package:bilimusic/router/routers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

final _now = DateTime(2026);
final _collection = FavoriteCollection(
  id: 'local',
  name: '华语精选',
  createdAt: _now,
  updatedAt: _now,
);
final _songs = [
  ('晴天', '官方 MV', '周杰伦音乐频道', '04:29'),
  ('晴天', '高音质完整版', '华语音乐精选', '04:30'),
  ('晴天', '无损音质', '每晚一首歌', '04:28'),
  ('七里香', '官方 MV', '周杰伦音乐频道', '04:59'),
  ('七里香', '歌词版', '音乐放映室', '05:26'),
  ('花海', '无损音质', '听见音乐', '04:24'),
  ('稻香', '官方 MV', '周杰伦音乐频道', '03:43'),
];
final _entries = [
  for (final (i, s) in _songs.indexed)
    FavoriteEntry(
      itemId: 'bvid:BV$i',
      aid: i + 1,
      bvid: 'BV$i',
      title: '周杰伦《${s.$1}》${s.$2}',
      author: s.$3,
      coverUrl: '',
      durationText: s.$4,
      createdAt: _now,
      updatedAt: _now,
    ),
];
final _metadata = {
  for (final (i, e) in _entries.indexed)
    e.contentId: Metadata(
      stableId: e.itemId,
      title: _songs[i].$1,
      artist: '周杰伦',
    ),
};

class _Favorites extends FavoritesController {
  _Favorites({FavoriteCollection? collection})
    : collection = collection ?? _collection;

  final FavoriteCollection collection;

  @override
  Future<RemoteCollectionSyncResult> syncRemoteCollectionIfStale(
    String collectionId, {
    bool force = false,
  }) async => RemoteCollectionSyncResult.incomplete;

  final removed = <String>[];
  @override
  FavoritesState build() => FavoritesState(
    collections: [collection],
    memberships: [
      for (final e in _entries)
        FavoriteMembership.create(collectionId: 'local', itemId: e.itemId),
    ],
  );
  @override
  Future<bool> removeFromCollection({
    required String collectionId,
    required String itemId,
  }) async {
    removed.add(itemId);
    return removed.length == 1;
  }
}

class _Stats extends Fake implements StatisticsTracker {
  @override
  SongStatistics? read(String stableId) => null;
}

class _Player extends PlayerController {
  @override
  PlayerState build() =>
      PlayerState(queue: _entries.map((e) => e.toPlayableItem()).toList());
  @override
  Future<void> skipToQueueIndex(int index, {bool autoplay = true}) async {
    state = state.copyWith(currentItem: state.queue[index], isPlaying: true);
  }
}

Future<void> _pumpSongs(WidgetTester tester) async {
  tester.view.physicalSize = const Size(360, 820);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final profile = mobileTabs.firstWhere((tab) => tab['path'] == '/profile');
  final router = GoRouter(
    initialLocation: '/profile/favorites/local',
    routes: [
      GoRoute(
        path: '/profile',
        builder: (_, _) => const SizedBox.shrink(),
        routes: profile['routes'] as List<RouteBase>,
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        favoritesControllerProvider.overrideWith(_Favorites.new),
        playerControllerProvider.overrideWith(_Player.new),
        statisticsTrackerProvider.overrideWithValue(_Stats()),
        favoriteCollectionEntriesProvider('local')
            .overrideWith((ref) async => _entries),
        collectionMetadataProvider('local')
            .overrideWith((ref) async => _metadata),
        favoritesViewModeLogicProvider('local')
            .overrideWithValue(FavoriteListViewMode.metadata),
        for (final e in _entries)
          itemIsCompilationProvider(e.toPlayableItem())
              .overrideWithValue(false),
        for (final e in _entries)
          favoriteEntryMetadataProvider(e.contentId)
              .overrideWith((ref) async => _metadata[e.contentId]),
      ],
      child: MaterialApp.router(
        theme: AppTheme.lightTheme(defaultThemeVariantId),
        routerConfig: router,
        builder: (_, child) => ShellContentInsets(child: child!),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'incomplete remote sync never reports an empty or actionable scan',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            favoritesControllerProvider.overrideWith(
              () => _Favorites(
                collection: _collection.copyWith(
                  source: FavoriteCollectionSource.remote,
                  remoteId: '1',
                ),
              ),
            ),
          ],
          child: const MaterialApp(
            home: FavoriteDuplicatesPage(collectionId: 'local'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('网络歌单同步未完成，请重试'), findsOneWidget);
      expect(find.text('智能选择'), findsNothing);
      expect(find.text('未发现重复歌曲'), findsNothing);
    },
  );

  testWidgets(
    'opens an independent route and returns to the filtered playlist',
    (tester) async {
      await _pumpSongs(tester);
      await tester.enterText(find.byType(TextField), '花海');
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('查找重复歌曲'));
      await tester.pumpAndSettle();

      final page = tester.element(find.byType(FavoriteDuplicatesPage));
      expect(
        GoRouterState.of(page).uri.path,
        '/profile/favorites/local/duplicates',
      );
      expect(ModalRoute.of(page), isA<PageRoute<void>>());
      expect(find.byType(Dialog), findsNothing);
      expect(find.byType(FavoriteCollectionPage), findsNothing);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(FavoriteDuplicatesPage), findsNothing);
      expect(find.text('花海'), findsWidgets);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller?.text,
        '花海',
      );
    },
  );

  testWidgets(
    'review the full collection, preview, keep one and confirm partial removal',
    (tester) async {
      await _pumpSongs(tester);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(FavoriteCollectionPage)),
      );
      final favorites =
          container.read(favoritesControllerProvider.notifier) as _Favorites;
      await tester.enterText(find.byType(TextField), '花海');
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('查找重复歌曲'));
      await tester.pumpAndSettle();
      expect(find.text('共 2 组 · 5 首'), findsOneWidget);
      expect(find.text('移除已选 (0)'), findsOneWidget);
      await tester.tap(find.byTooltip('试听').first);
      await tester.pumpAndSettle();
      expect(find.byTooltip('暂停'), findsOneWidget);
      await tester.tap(find.text('智能选择'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<Checkbox>(find.byType(Checkbox).first).onChanged,
        isNull,
      );
      await tester.tap(find.text('移除已选 (2)'));
      await tester.pumpAndSettle();
      expect(favorites.removed, isEmpty);
      await tester.tap(find.text('确认移除'));
      await tester.pumpAndSettle();
      expect(favorites.removed, [_entries[1].itemId, _entries[2].itemId]);
      expect(find.textContaining('仅移除 1 / 2'), findsOneWidget);
    },
  );
}
