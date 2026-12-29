import 'package:bilimusic/core/hive/hive_keys.dart';
import 'package:bilimusic/core/settings/app_settings_store.dart';
import 'package:bilimusic/feature/daily/logic/daily_controller.dart';
import 'package:bilimusic/feature/favorites/domain/favorite_collection.dart';
import 'package:bilimusic/feature/favorites/domain/favorite_entry.dart';
import 'package:bilimusic/feature/favorites/domain/favorite_membership.dart';
import 'package:bilimusic/feature/favorites/logic/favorite_sort.dart';
import 'package:bilimusic/feature/favorites/logic/favorites_controller.dart';
import 'package:bilimusic/feature/favorites/logic/favorites_view_mode_logic.dart';
import 'package:bilimusic/feature/metadata/data/metadata_cache_repository.dart';
import 'package:bilimusic/feature/metadata/domain/metadata.dart';
import 'package:bilimusic/feature/metadata/logic/metadata_backfill_controller.dart';
import 'package:bilimusic/feature/player/logic/chapters/chapter_cache_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce/hive.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'favorite_collection_entries.g.dart';

@riverpod
FavoriteCollection? favoriteCollectionDetail(Ref ref, String collectionId) {
  if (collectionId == FavoriteCollection.dailyCollectionId) {
    final daily = ref.watch(dailyControllerProvider);
    final date = daily.date ?? DateTime.now();
    return FavoriteCollection(
      id: collectionId,
      name: '每日推荐',
      isSystem: true,
      itemCount: daily.tracks.length,
      createdAt: date,
      updatedAt: date,
    );
  }
  return ref.watch(
    favoritesControllerProvider.select(
      (state) =>
          state.collections.where((c) => c.id == collectionId).firstOrNull,
    ),
  );
}

@riverpod
Future<List<FavoriteEntry>> favoriteCollectionEntries(
  Ref ref,
  String collectionId,
) async {
  if (collectionId == FavoriteCollection.dailyCollectionId) {
    final daily = ref.watch(dailyControllerProvider);
    return List<FavoriteEntry>.unmodifiable(
      daily.tracks.map(
        (track) => FavoriteEntry.fromPlayableItem(track, now: daily.date),
      ),
    );
  }
  final memberships = ref
      .watch(favoritesControllerProvider)
      .membershipsForCollection(collectionId);
  final controller = ref.read(favoritesControllerProvider.notifier);
  final entries = <FavoriteEntry>[];
  const batchSize = 32;
  for (int offset = 0; offset < memberships.length; offset += batchSize) {
    final batch = await Future.wait(
      memberships
          .skip(offset)
          .take(batchSize)
          .map((membership) => controller.readEntry(membership.itemId)),
    );
    if (!ref.mounted) break;
    entries.addAll(batch.whereType<FavoriteEntry>());
  }
  return List<FavoriteEntry>.unmodifiable(entries);
}

@riverpod
class CollectionSort extends _$CollectionSort {
  @override
  FavoriteSort build(String collectionId) => Hive.isBoxOpen(HiveBoxNames.prefs)
      ? readFavoriteSort(ref.read(appSettingsStoreProvider), collectionId)
      : FavoriteSort.original;

  Future<void> choose(FavoriteSort sort) async {
    await saveFavoriteSort(
      ref.read(appSettingsStoreProvider),
      collectionId,
      sort,
    );
    if (ref.mounted) state = sort;
  }
}

@riverpod
Future<Map<String, Metadata>> collectionMetadata(
  Ref ref,
  String collectionId,
) async {
  ref.watch(metadataBackfillControllerProvider.select((s) => s.isRunning));
  final cache = ref.read(metadataCacheRepositoryProvider);
  final chapters = ref.read(chapterCacheRepositoryProvider);
  final items = await ref.watch(
    favoriteCollectionEntriesProvider(collectionId).future,
  );
  final result = <String, Metadata>{};
  for (var i = 0; i < items.length && ref.mounted; i += 32) {
    await Future.wait(
      items.skip(i).take(32).map((item) async {
        if (chapters.isCompilation(item.toPlayableItem())) return;
        final value = await cache.getCachedMetadataByContentId(item.contentId);
        if (value != null) {
          result[item.contentId] = Metadata(
            stableId: value.stableId,
            title: value.title,
            artist: value.artist,
          );
        }
      }),
    );
  }
  return result;
}

@riverpod
AsyncValue<List<FavoriteEntry>> sortedCollectionEntries(
  Ref ref,
  String collectionId,
) {
  final entries = ref.watch(favoriteCollectionEntriesProvider(collectionId));
  final sort = ref.watch(collectionSortProvider(collectionId));
  if (sort == FavoriteSort.original) {
    return entries;
  }
  final useMetadata =
      ref.watch(effectiveFavoritesViewModeProvider(collectionId)) ==
      FavoriteListViewMode.metadata;
  final metadata = useMetadata
      ? ref.watch(collectionMetadataProvider(collectionId)).value
      : null;
  return entries.whenData(
    (items) => sortFavorites(items, sort, metadata ?? const {}),
  );
}

@riverpod
Future<FavoriteEntry?> favoriteCollectionPreviewEntry(
  Ref ref,
  String collectionId, {
  bool requireCover = false,
}) async {
  final memberships = ref
      .watch(favoritesControllerProvider)
      .membershipsForCollection(collectionId);
  final controller = ref.read(favoritesControllerProvider.notifier);
  for (final FavoriteMembership membership in memberships) {
    final entry = await controller.readEntry(membership.itemId);
    if (!ref.mounted) return null;
    if (entry != null && (!requireCover || entry.coverUrl.trim().isNotEmpty)) {
      return entry;
    }
  }
  return null;
}
