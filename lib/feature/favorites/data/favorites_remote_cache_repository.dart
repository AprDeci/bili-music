import 'dart:convert';

import 'package:bilimusic/common/domain/collection_kind.dart';
import 'package:bilimusic/common/logger.dart';
import 'package:bilimusic/feature/favorites/data/favorites_item_id_migration.dart';
import 'package:bilimusic/feature/favorites/domain/favorite_collection.dart';
import 'package:bilimusic/feature/favorites/domain/favorite_entry.dart';
import 'package:bilimusic/feature/favorites/domain/favorite_membership.dart';
import 'package:bilimusic/feature/favorites/domain/favorites_state.dart';
import 'package:hive_ce/hive.dart';

const String remoteFavoriteCollectionsBoxName = 'remote_favorite_collections';
const String remoteFavoriteEntriesBoxName = 'remote_favorite_entries';
const String remoteFavoriteIdentitiesBoxName = 'remote_favorite_identities';
const String remoteFavoriteMembershipsBoxName = 'remote_favorite_memberships';

class FavoritesRemoteCacheRepository {
  static final AppLogger _logger = AppLogger('RemoteFavoriteSync');

  FavoritesRemoteCacheRepository({
    required this.collectionsBox,
    required LazyBox<FavoriteEntry> entriesBox,
    required Box<List> identitiesBox,
    required this.membershipsBox,
    this.wastedResourceIdsBox,
  }) : _entries = FavoriteEntryStore(entriesBox, identitiesBox);

  final Box<FavoriteCollection> collectionsBox;
  final FavoriteEntryStore _entries;
  final Box<FavoriteMembership> membershipsBox;
  final Box<String>? wastedResourceIdsBox;

  Future<int> normalizeItemIds() {
    return _entries.normalizeItemIds(membershipsBox);
  }

  ({bool hasFullSnapshot, Set<String> ids}) loadWastedSnapshot(
    String collectionId,
  ) {
    final String? encoded = wastedResourceIdsBox?.get(collectionId);
    if (encoded == null || encoded.isEmpty) {
      return (hasFullSnapshot: false, ids: <String>{});
    }
    try {
      final dynamic decoded = jsonDecode(encoded);
      if (decoded is Map<String, dynamic>) {
        return (
          hasFullSnapshot: decoded['hasFullSnapshot'] == true,
          ids: (decoded['ids'] as List<dynamic>? ?? const <dynamic>[])
              .whereType<String>()
              .toSet(),
        );
      }
    } on Object {
      // Keep malformed old records recoverable as an empty snapshot.
    }
    return (hasFullSnapshot: false, ids: <String>{});
  }

  Set<String> loadWastedIds(String collectionId) {
    return loadWastedSnapshot(collectionId).ids;
  }

  Future<void> addWastedIds(String collectionId, Iterable<String> ids) async {
    final ({bool hasFullSnapshot, Set<String> ids}) snapshot =
        loadWastedSnapshot(collectionId);
    await saveWastedSnapshot(
      collectionId: collectionId,
      hasFullSnapshot: snapshot.hasFullSnapshot,
      ids: snapshot.ids..addAll(ids),
    );
  }

  Future<void> saveWastedSnapshot({
    required String collectionId,
    required bool hasFullSnapshot,
    required Iterable<String> ids,
  }) async {
    await wastedResourceIdsBox?.put(
      collectionId,
      jsonEncode(<String, dynamic>{
        'hasFullSnapshot': hasFullSnapshot,
        'ids': ids.toSet().toList(),
      }),
    );
  }

  FavoritesState loadSummary() {
    final List<FavoriteCollection> collections =
        collectionsBox.values
            .where((FavoriteCollection collection) => collection.isManagedByApp)
            .toList()
          ..sort(
            (FavoriteCollection a, FavoriteCollection b) =>
                b.createdAt.compareTo(a.createdAt),
          );
    return FavoritesState(
      collections: collections,
      identities: _entries.loadIdentities(),
      memberships: membershipsBox.values.toList(growable: false),
    );
  }

  Future<FavoriteEntry?> readEntry(String itemId) => _entries.readEntry(itemId);

  Future<FavoritesState> loadState() async {
    final List<FavoriteEntry> entries = await _entries.readAll();
    return loadSummary().copyWith(entries: entries);
  }

  Future<void> bindCollection(FavoriteCollection collection) {
    final FavoriteCollection? existing = collectionsBox.get(collection.id);
    return collectionsBox.put(
      collection.id,
      collection.copyWith(
        source: FavoriteCollectionSource.remote,
        kind: existing?.kind ?? collection.kind,
        isManagedByApp: true,
        createdAt: existing?.createdAt ?? collection.createdAt,
        lastSyncedAt: collection.lastSyncedAt,
      ),
    );
  }

  Future<void> setCollectionKind({
    required String collectionId,
    required CollectionKind kind,
  }) async {
    final FavoriteCollection? collection = collectionsBox.get(collectionId);
    if (collection != null) {
      await collectionsBox.put(
        collectionId,
        collection.copyWith(kind: kind, updatedAt: DateTime.now()),
      );
    }
  }

  Future<void> upsertCollection(FavoriteCollection collection) async {
    final FavoriteCollection? existing = collectionsBox.get(collection.id);
    await collectionsBox.put(
      collection.id,
      collection.copyWith(
        source: FavoriteCollectionSource.remote,
        kind: existing?.kind ?? collection.kind,
        isManagedByApp: existing?.isManagedByApp ?? collection.isManagedByApp,
        createdAt: existing?.createdAt ?? collection.createdAt,
        lastSyncedAt: existing?.lastSyncedAt,
      ),
    );
  }

  Future<void> upsertCollectionItems({
    required FavoriteCollection collection,
    required Iterable<FavoriteEntry> items,
    bool preserveExistingAddedAt = true,
  }) async {
    final List<FavoriteEntry> itemList = items.toList(growable: false);
    _logger.d(
      'upsertCollectionItems collectionId=${collection.id} items=${itemList.length}',
    );
    final FavoriteCollection? existing = collectionsBox.get(collection.id);
    await collectionsBox.put(
      collection.id,
      collection.copyWith(
        source: FavoriteCollectionSource.remote,
        kind: existing?.kind ?? collection.kind,
        isManagedByApp: existing?.isManagedByApp ?? collection.isManagedByApp,
        createdAt: existing?.createdAt ?? collection.createdAt,
        itemCount: collection.itemCount,
        lastSyncedAt: existing?.lastSyncedAt,
      ),
    );

    final Map<String, FavoriteEntry> entryMap = <String, FavoriteEntry>{};
    final Map<String, FavoriteMembership> membershipMap =
        <String, FavoriteMembership>{};
    final List<({FavoriteMembership membership, FavoriteIdentity identity})>
    existingItems = [];
    if (itemList.isNotEmpty) {
      final List<FavoriteMembership> existingMemberships = membershipsBox.values
          .where(
            (FavoriteMembership item) => item.collectionId == collection.id,
          )
          .toList(growable: false);
      for (final FavoriteMembership membership in existingMemberships) {
        FavoriteIdentity? identity = _entries.identity(membership.itemId);
        if (identity == null) {
          final FavoriteEntry? entry = await readEntry(membership.itemId);
          if (entry != null) {
            identity = (aid: entry.aid, bvid: entry.bvid, page: entry.page);
          }
        }
        if (identity != null) {
          existingItems.add((membership: membership, identity: identity));
        }
      }
    }
    for (final FavoriteEntry entry in itemList) {
      FavoriteMembership? existingMembership;
      for (final item in existingItems) {
        if ((entry.aid > 0 && entry.aid == item.identity.aid) ||
            (entry.bvid.isNotEmpty && entry.bvid == item.identity.bvid)) {
          existingMembership = item.membership;
          break;
        }
      }
      final String itemId = existingMembership?.itemId ?? entry.itemId;
      final FavoriteEntry? existingEntry = entry.cid == null
          ? await readEntry(itemId)
          : null;
      final bool preservePart =
          entry.cid == null && (existingEntry?.cid ?? 0) > 0;
      final FavoriteEntry storedEntry = entry.copyWith(
        itemId: itemId,
        cid: preservePart ? existingEntry!.cid : entry.cid,
        page: preservePart ? existingEntry!.page : entry.page,
        pageTitle: preservePart ? existingEntry!.pageTitle : entry.pageTitle,
        durationText: preservePart
            ? existingEntry!.durationText
            : entry.durationText,
      );
      entryMap[itemId] = storedEntry;
      final FavoriteMembership membership = FavoriteMembership.create(
        collectionId: collection.id,
        itemId: itemId,
        addedAt: preserveExistingAddedAt && existingMembership != null
            ? existingMembership.addedAt
            : entry.createdAt,
      );
      membershipMap[membership.id] = membership;
    }
    await Future.wait(<Future<void>>[
      _entries.putAll(entryMap),
      membershipsBox.putAll(membershipMap),
    ]);
  }

  // 同步收藏项到本地缓存。
  Future<void> reconcileCollection({
    required String collectionId,
    required Set<String> supportedItemIds,
  }) async {
    final List<String> staleMembershipIds = membershipsBox.values
        .where(
          (FavoriteMembership membership) =>
              membership.collectionId == collectionId &&
              !supportedItemIds.contains(membership.itemId),
        )
        .map((FavoriteMembership membership) => membership.id)
        .toList(growable: false);
    if (staleMembershipIds.isNotEmpty) {
      await membershipsBox.deleteAll(staleMembershipIds);
    }
    await pruneOrphanEntries();
    final FavoriteCollection? collection = collectionsBox.get(collectionId);
    final DateTime syncedAt = DateTime.now();
    if (collection != null) {
      await collectionsBox.put(
        collectionId,
        collection.copyWith(lastSyncedAt: syncedAt),
      );
    }
    _logger.d(
      'reconcile collectionId=$collectionId deletedMemberships=${staleMembershipIds.length} '
      'savedLastSyncedAt=${collection != null ? syncedAt : null}',
    );
  }

  Future<void> saveEntryToCollection({
    required String collectionId,
    required FavoriteEntry entry,
    required DateTime addedAt,
  }) async {
    await _entries.putAll(<String, FavoriteEntry>{entry.itemId: entry});
    final FavoriteMembership membership = FavoriteMembership.create(
      collectionId: collectionId,
      itemId: entry.itemId,
      addedAt: addedAt,
    );
    await membershipsBox.put(membership.id, membership);
    final FavoriteCollection? collection = collectionsBox.get(collectionId);
    if (collection != null) {
      await collectionsBox.put(
        collectionId,
        collection.copyWith(
          itemCount: collection.itemCount + 1,
          updatedAt: addedAt,
        ),
      );
    }
  }

  Future<void> removeEntryFromCollection({
    required String collectionId,
    required String itemId,
  }) async {
    await membershipsBox.delete(
      FavoriteMembership.membershipId(
        collectionId: collectionId,
        itemId: itemId,
      ),
    );
    final FavoriteCollection? collection = collectionsBox.get(collectionId);
    if (collection != null) {
      await collectionsBox.put(
        collectionId,
        collection.copyWith(
          itemCount: collection.itemCount > 0 ? collection.itemCount - 1 : 0,
          updatedAt: DateTime.now(),
        ),
      );
    }
    await pruneOrphanEntries();
  }

  Future<void> deleteCollection(String collectionId) async {
    await collectionsBox.delete(collectionId);
    final List<String> membershipIds = membershipsBox.values
        .where(
          (FavoriteMembership membership) =>
              membership.collectionId == collectionId,
        )
        .map((FavoriteMembership membership) => membership.id)
        .toList(growable: false);
    if (membershipIds.isNotEmpty) {
      await membershipsBox.deleteAll(membershipIds);
    }
    await pruneOrphanEntries();
    await wastedResourceIdsBox?.delete(collectionId);
  }

  Future<void> pruneOrphanEntries() async {
    final Set<String> referencedIds = membershipsBox.values
        .map((FavoriteMembership membership) => membership.itemId)
        .toSet();
    final List<String> orphanIds = _entries.keys
        .where((String itemId) => !referencedIds.contains(itemId))
        .toList(growable: false);
    if (orphanIds.isNotEmpty) {
      await _entries.deleteAll(orphanIds);
    }
  }
}
