import 'package:bilimusic/feature/favorites/domain/favorite_collection.dart';
import 'package:bilimusic/feature/favorites/domain/favorite_entry.dart';
import 'package:bilimusic/feature/favorites/domain/favorite_membership.dart';
import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'favorites_state.freezed.dart';

typedef FavoriteIdentity = ({int aid, String bvid, int? page});

@freezed
abstract class FavoritesState with _$FavoritesState {
  const FavoritesState._();

  const factory FavoritesState({
    @Default(<FavoriteCollection>[]) List<FavoriteCollection> collections,
    @Default(<FavoriteEntry>[]) List<FavoriteEntry> entries,
    @Default(<FavoriteMembership>[]) List<FavoriteMembership> memberships,
    @Default(<String, FavoriteIdentity>{})
    Map<String, FavoriteIdentity> identities,
    @Default(0) int revision,
  }) = _FavoritesState;

  FavoriteCollection get likedCollection {
    return collections.firstWhere(
      (FavoriteCollection collection) => collection.isLikedCollection,
      orElse: FavoriteCollection.liked,
    );
  }

  Set<String> get likedItemIds {
    return memberships
        .where(
          (FavoriteMembership membership) =>
              membership.collectionId == FavoriteCollection.likedCollectionId,
        )
        .map((FavoriteMembership membership) => membership.itemId)
        .toSet();
  }

  bool isLiked(PlayableItem item) {
    return likedItemIds.contains(item.stableId);
  }

  bool isLikedVideoPage({
    required int aid,
    required String bvid,
    required int page,
  }) {
    if (aid <= 0 && bvid.isEmpty) {
      return false;
    }

    final Set<String> likedIds = likedItemIds;
    return likedIds.any((String itemId) {
      final FavoriteIdentity? identity = identityFor(itemId);
      return identity != null &&
          (bvid.isNotEmpty ? identity.bvid == bvid : identity.aid == aid) &&
          identity.page == page;
    });
  }

  bool hasCollection(String collectionId) {
    return collections.any(
      (FavoriteCollection collection) => collection.id == collectionId,
    );
  }

  bool isItemInCollection({
    required String collectionId,
    required String itemId,
  }) {
    return memberships.any(
      (FavoriteMembership membership) =>
          membership.collectionId == collectionId &&
          membership.itemId == itemId,
    );
  }

  bool containsItemInCollection({
    required String collectionId,
    required PlayableItem item,
  }) {
    final bool isRemote = collections.any(
      (FavoriteCollection collection) =>
          collection.id == collectionId && collection.isRemote,
    );
    if (isRemote) {
      return memberships.any((FavoriteMembership membership) {
        if (membership.collectionId != collectionId) return false;
        final FavoriteIdentity? identity = identityFor(membership.itemId);
        return identity != null &&
            ((item.aid > 0 && item.aid == identity.aid) ||
                (item.bvid.isNotEmpty && item.bvid == identity.bvid));
      });
    }
    return isItemInCollection(
      collectionId: collectionId,
      itemId: item.stableId,
    );
  }

  FavoriteIdentity? identityFor(String itemId) {
    final FavoriteIdentity? identity = identities[itemId];
    if (identity != null) return identity;
    for (final FavoriteEntry entry in entries) {
      if (entry.itemId == itemId) {
        return (aid: entry.aid, bvid: entry.bvid, page: entry.page);
      }
    }
    return null;
  }

  List<FavoriteCollection> collectionsForItem(PlayableItem item) {
    final Set<String> collectionIds = <String>{};
    for (final FavoriteMembership membership in memberships) {
      final FavoriteIdentity? identity = identityFor(membership.itemId);
      if (identity != null &&
          item.matchesContent(
            aid: identity.aid,
            bvid: identity.bvid,
            page: identity.page,
          )) {
        collectionIds.add(membership.collectionId);
      }
    }

    return collections
        .where(
          (FavoriteCollection collection) =>
              collectionIds.contains(collection.id),
        )
        .toList(growable: false);
  }

  int itemCountForCollection(String collectionId) {
    return memberships.where((FavoriteMembership membership) {
      return membership.collectionId == collectionId;
    }).length;
  }

  List<FavoriteMembership> membershipsForCollection(String collectionId) {
    return memberships
        .where((membership) => membership.collectionId == collectionId)
        .toList()
      ..sort((a, b) => b.addedAt.compareTo(a.addedAt));
  }

  List<FavoriteEntry> itemsForCollection(String collectionId) {
    final Map<String, FavoriteEntry> entryMap = <String, FavoriteEntry>{
      for (final FavoriteEntry entry in entries) entry.itemId: entry,
    };
    return membershipsForCollection(collectionId)
        .map((FavoriteMembership membership) => entryMap[membership.itemId])
        .whereType<FavoriteEntry>()
        .toList(growable: false);
  }
}
