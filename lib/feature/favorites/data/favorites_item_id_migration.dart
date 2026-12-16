import 'package:bilimusic/feature/favorites/domain/favorite_entry.dart';
import 'package:bilimusic/feature/favorites/domain/favorite_membership.dart';
import 'package:bilimusic/feature/favorites/domain/favorites_state.dart';
import 'package:hive_ce/hive.dart';

class FavoriteEntryStore {
  FavoriteEntryStore(this._entries, this._index);

  static const int _indexVersionKey = 0;
  static const int _indexVersion = 1;
  static const List<int> _indexReady = <int>[_indexVersion];
  static const List<int> _indexDirty = <int>[_indexVersion, 0];

  static final Expando<Future<void>> _pendingWrites = Expando<Future<void>>();

  final LazyBox<FavoriteEntry> _entries;
  final Box<List> _index;

  Iterable<String> get keys => _entries.keys.whereType<String>();

  FavoriteIdentity? identity(String itemId) {
    return switch (_index.get(itemId)) {
      [final int aid, final String bvid, final int? page] => (
        aid: aid,
        bvid: bvid,
        page: page,
      ),
      _ => null,
    };
  }

  Map<String, FavoriteIdentity> loadIdentities() => <String, FavoriteIdentity>{
    for (final String itemId in _index.keys.whereType<String>())
      if (identity(itemId) case final FavoriteIdentity value) itemId: value,
  };

  Future<FavoriteEntry?> readEntry(String itemId) => _entries.get(itemId);

  Future<List<FavoriteEntry>> readAll() => _serialized(() async {
    return <FavoriteEntry>[
      for (final String itemId in keys.toList())
        if (await readEntry(itemId) case final FavoriteEntry entry) entry,
    ];
  });

  Future<int> normalizeItemIds(Box<FavoriteMembership> memberships) {
    return _serialized(() async {
      final List? version = _index.get(_indexVersionKey);
      if (version case [_indexVersion]) {
        if (_index.length == _entries.length + 1 ||
            _index.length == keys.length + 1) {
          return 0;
        }
      }
      final Map<String, FavoriteEntry> entries = <String, FavoriteEntry>{
        for (final String itemId in keys.toList())
          if (await readEntry(itemId) case final FavoriteEntry entry)
            itemId: entry,
      };
      final bool rebuildOnly = switch (version) {
        [_indexVersion] || [_indexVersion, 0] => true,
        _ => false,
      };
      final int changed = rebuildOnly
          ? 0
          : await _migrateFavoriteItemIds(_entries, memberships, entries);
      await _index.put(_indexVersionKey, _indexDirty);
      await _index.flush();
      await _index.deleteAll(_index.keys.whereType<String>().toList());
      await _index.putAll(_encodeIdentities(entries));
      await _index.flush();
      await _index.put(_indexVersionKey, _indexReady);
      return changed;
    });
  }

  Future<void> putAll(Map<String, FavoriteEntry> entries) {
    if (entries.isEmpty) return Future<void>.value();
    final Map<String, List<Object?>> identities = _encodeIdentities(entries);
    return _write(
      () => _entries.putAll(entries),
      () => _index.putAll(identities),
    );
  }

  Future<void> deleteAll(Iterable<String> itemIds) {
    final List<String> keys = itemIds.toList(growable: false);
    if (keys.isEmpty) return Future<void>.value();
    return _write(() => _entries.deleteAll(keys), () => _index.deleteAll(keys));
  }

  Future<void> clear() {
    return _write(
      _entries.clear,
      () => _index.deleteAll(_index.keys.whereType<String>().toList()),
    );
  }

  Future<void> _write(
    Future<void> Function() writeEntries,
    Future<void> Function() writeIndex,
  ) {
    return _serialized(() async {
      final bool ready = switch (_index.get(_indexVersionKey)) {
        [_indexVersion] => true,
        _ => false,
      };
      if (ready) {
        await _index.put(_indexVersionKey, _indexDirty);
        await _index.flush();
      }
      await writeEntries();
      await _entries.flush();
      await writeIndex();
      await _index.flush();
      if (ready) {
        await _index.put(_indexVersionKey, _indexReady);
      }
    });
  }

  Future<T> _serialized<T>(Future<T> Function() action) {
    final Future<T> result = (_pendingWrites[_index] ?? Future<void>.value())
        .then((_) => action());
    _pendingWrites[_index] = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return result;
  }
}

Map<String, List<Object?>> _encodeIdentities(
  Map<String, FavoriteEntry> entries,
) {
  return <String, List<Object?>>{
    for (final MapEntry<String, FavoriteEntry> item in entries.entries)
      item.key: <Object?>[item.value.aid, item.value.bvid, item.value.page],
  };
}

String canonicalFavoriteItemId({
  required int aid,
  required String bvid,
  int? cid,
}) {
  if (cid != null && cid > 0) {
    return bvid.isNotEmpty ? 'bvid:$bvid:cid:$cid' : 'aid:$aid:cid:$cid';
  }
  return bvid.isNotEmpty ? 'bvid:$bvid' : 'aid:$aid';
}

Future<int> _migrateFavoriteItemIds(
  LazyBox<FavoriteEntry> entriesBox,
  Box<FavoriteMembership> membershipsBox,
  Map<String, FavoriteEntry> sourceEntries,
) async {
  if (sourceEntries.isEmpty && membershipsBox.isEmpty) {
    return 0;
  }

  final Map<String, String> idMapping = <String, String>{};
  final Map<String, FavoriteEntry> normalizedEntries =
      <String, FavoriteEntry>{};
  bool entriesChanged = false;

  for (final MapEntry<String, FavoriteEntry> item in sourceEntries.entries) {
    final String oldId = item.key;
    final FavoriteEntry entry = item.value;
    final String canonical = canonicalFavoriteItemId(
      aid: entry.aid,
      bvid: entry.bvid,
      cid: entry.cid,
    );
    idMapping[oldId] = canonical;
    if (oldId != canonical || entry.itemId != canonical) {
      entriesChanged = true;
    }
    final FavoriteEntry candidate = entry.itemId == canonical
        ? entry
        : entry.copyWith(itemId: canonical);
    normalizedEntries[canonical] = _mergeEntries(
      normalizedEntries[canonical],
      candidate,
    );
  }

  final Map<String, FavoriteMembership> normalizedMemberships =
      <String, FavoriteMembership>{};
  bool membershipsChanged = false;

  for (final FavoriteMembership membership in membershipsBox.values) {
    final String itemId = idMapping[membership.itemId] ?? membership.itemId;
    final FavoriteMembership candidate = FavoriteMembership(
      id: FavoriteMembership.membershipId(
        collectionId: membership.collectionId,
        itemId: itemId,
      ),
      collectionId: membership.collectionId,
      itemId: itemId,
      addedAt: membership.addedAt,
    );
    final FavoriteMembership? existing = normalizedMemberships[candidate.id];
    if (candidate.id != membership.id ||
        candidate.itemId != membership.itemId ||
        existing != null) {
      membershipsChanged = true;
    }
    normalizedMemberships[candidate.id] = existing == null
        ? candidate
        : existing.copyWith(
            addedAt: existing.addedAt.isBefore(candidate.addedAt)
                ? existing.addedAt
                : candidate.addedAt,
          );
  }

  if (!entriesChanged && !membershipsChanged) {
    return 0;
  }

  final List<String> obsoleteMembershipKeys = membershipsBox.keys
      .whereType<String>()
      .where((String key) => !normalizedMemberships.containsKey(key))
      .toList(growable: false);
  final List<String> obsoleteEntryKeys = sourceEntries.keys
      .where((String key) => !normalizedEntries.containsKey(key))
      .toList(growable: false);

  await entriesBox.putAll(normalizedEntries);
  await entriesBox.flush();
  await membershipsBox.putAll(normalizedMemberships);
  await membershipsBox.flush();
  await membershipsBox.deleteAll(obsoleteMembershipKeys);
  await membershipsBox.flush();
  await entriesBox.deleteAll(obsoleteEntryKeys);
  await entriesBox.flush();
  sourceEntries
    ..clear()
    ..addAll(normalizedEntries);
  return normalizedEntries.length + normalizedMemberships.length;
}

FavoriteEntry _mergeEntries(FavoriteEntry? current, FavoriteEntry candidate) {
  if (current == null) {
    return candidate;
  }
  final FavoriteEntry preferred =
      (current.cid != null && current.cid! > 0) || candidate.cid == null
      ? current
      : candidate;
  final FavoriteEntry other = identical(preferred, current)
      ? candidate
      : current;
  return preferred.copyWith(
    ownerMid: preferred.ownerMid ?? other.ownerMid,
    cid: preferred.cid ?? other.cid,
    page: preferred.page ?? other.page,
    pageTitle: preferred.pageTitle ?? other.pageTitle,
    durationText: preferred.durationText ?? other.durationText,
    coverUrl: preferred.coverUrl.isNotEmpty
        ? preferred.coverUrl
        : other.coverUrl,
    createdAt: preferred.createdAt.isBefore(other.createdAt)
        ? preferred.createdAt
        : other.createdAt,
    updatedAt: preferred.updatedAt.isAfter(other.updatedAt)
        ? preferred.updatedAt
        : other.updatedAt,
  );
}
