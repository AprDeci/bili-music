import 'dart:async';

import 'package:bilimusic/feature/favorites/domain/favorite_collection.dart';
import 'package:bilimusic/feature/favorites/domain/favorite_entry.dart';
import 'package:bilimusic/feature/favorites/domain/favorites_state.dart';
import 'package:bilimusic/feature/favorites/logic/favorite_collection_entries.dart';
import 'package:bilimusic/feature/favorites/logic/favorites_controller.dart';
import 'package:bilimusic/feature/favorites/ui/favorite_collection_page.dart';
import 'package:bilimusic/feature/favorites/domain/favorited_season.dart';
import 'package:bilimusic/feature/favorites/logic/favorited_season_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('entry load can be retried without hiding cached results', (
    WidgetTester tester,
  ) async {
    final DateTime now = DateTime(2026);
    final collection = FavoriteCollection(
      id: 'local:1',
      name: '测试歌单',
      createdAt: now,
      updatedAt: now,
    );
    final provider = favoriteCollectionEntriesProvider(collection.id);
    var pending = Completer<List<FavoriteEntry>>();
    final container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        favoritesControllerProvider.overrideWithValue(
          FavoritesState(collections: [collection]),
        ),
        provider.overrideWith((ref) => pending.future),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: FavoriteCollectionPage(collectionId: collection.id),
        ),
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('这个歌单还是空的'), findsNothing);

    pending.completeError(StateError('read failed'));
    await tester.pumpAndSettle();
    expect(find.text('加载歌单失败'), findsOneWidget);

    pending = Completer<List<FavoriteEntry>>();
    await tester.tap(find.text('重试'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    pending.complete([]);
    await tester.pumpAndSettle();
    expect(find.text('这个歌单还是空的'), findsOneWidget);
    expect(
      find.image(const AssetImage('assets/empty/playlist.webp')),
      findsOneWidget,
    );

    pending = Completer<List<FavoriteEntry>>();
    container.invalidate(provider);
    await tester.pump();
    expect(find.text('这个歌单还是空的'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    pending.complete([]);
    await tester.pumpAndSettle();
  });

  testWidgets('liked collection shows songs and collections tabs', (
    WidgetTester tester,
  ) async {
    final DateTime now = DateTime(2026);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          favoritesControllerProvider.overrideWithValue(
            FavoritesState(
              collections: <FavoriteCollection>[
                FavoriteCollection.liked(now: now),
              ],
            ),
          ),
          favoriteCollectionEntriesProvider(
            FavoriteCollection.likedCollectionId,
          ).overrideWith((ref) async => const <FavoriteEntry>[]),
          favoritedSeasonControllerProvider.overrideWithValue(<FavoritedSeason>[
            FavoritedSeason(
              seasonId: 1,
              mid: 2,
              title: '测试合集',
              coverUrl: '',
              total: 3,
              favoritedAtEpochMs: 1,
              updatedAtEpochMs: 1,
              lastSyncedAtEpochMs: 1,
            ),
          ]),
        ],
        child: const MaterialApp(
          home: FavoriteCollectionPage(
            collectionId: FavoriteCollection.likedCollectionId,
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(
      find.image(const AssetImage('assets/empty/favorites.webp')),
      findsOneWidget,
    );
    expect(find.widgetWithText(Tab, '歌曲'), findsOneWidget);
    expect(find.text('合集'), findsOneWidget);

    await tester.tap(find.text('合集'));
    await tester.pumpAndSettle();

    expect(find.text('测试合集'), findsOneWidget);
    expect(find.text('共 3 个视频'), findsOneWidget);
  });
}
