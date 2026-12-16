import 'package:bilimusic/feature/favorites/domain/favorite_entry.dart';
import 'package:bilimusic/feature/favorites/domain/favorite_membership.dart';
import 'package:bilimusic/feature/favorites/logic/favorites_controller.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'favorite_collection_entries.g.dart';

@riverpod
Future<List<FavoriteEntry>> favoriteCollectionEntries(
  Ref ref,
  String collectionId,
) async {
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
