import 'dart:io';

import 'package:bilimusic/core/hive/hive_adapters.dart';
import 'package:bilimusic/feature/favorites/data/favorites_item_id_migration.dart';
import 'package:bilimusic/feature/favorites/domain/favorite_entry.dart';
import 'package:bilimusic/feature/favorites/domain/favorite_membership.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

const String _entriesBoxName = 'migration_test_entries';
const String _membershipsBoxName = 'migration_test_memberships';

void main() {
  late Directory tempDirectory;
  late LazyBox<FavoriteEntry> entriesBox;
  late Box<List> identitiesBox;
  late Box<FavoriteMembership> membershipsBox;

  FavoriteEntryStore store() => FavoriteEntryStore(entriesBox, identitiesBox);

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp(
      'favorites-migration-test-',
    );
    Hive.init(tempDirectory.path);
    final FavoriteEntryAdapter entryAdapter = FavoriteEntryAdapter();
    if (!Hive.isAdapterRegistered(entryAdapter.typeId)) {
      Hive.registerAdapter(entryAdapter);
    }
    final FavoriteMembershipAdapter membershipAdapter =
        FavoriteMembershipAdapter();
    if (!Hive.isAdapterRegistered(membershipAdapter.typeId)) {
      Hive.registerAdapter(membershipAdapter);
    }
    entriesBox = await Hive.openLazyBox<FavoriteEntry>(_entriesBoxName);
    identitiesBox = await Hive.openBox<List>('migration_test_identities');
    membershipsBox = await Hive.openBox<FavoriteMembership>(
      _membershipsBoxName,
    );
  });

  tearDown(() async {
    await entriesBox.close();
    await membershipsBox.close();
    await Hive.deleteBoxFromDisk(_entriesBoxName);
    await Hive.deleteBoxFromDisk(_membershipsBoxName);
    await Hive.close();
    await tempDirectory.delete(recursive: true);
  });

  test('普通条目盒可原名打开为 LazyBox 并迁移', () async {
    await entriesBox.close();
    final Box<FavoriteEntry> legacyEntries = await Hive.openBox<FavoriteEntry>(
      _entriesBoxName,
    );
    await legacyEntries.put('BV1', _entry(itemId: 'BV1', bvid: 'BV1'));
    await legacyEntries.close();
    entriesBox = await Hive.openLazyBox<FavoriteEntry>(_entriesBoxName);
    await membershipsBox.put(
      'liked::BV1',
      _membership(collectionId: 'liked', itemId: 'BV1'),
    );

    final int changed = await store().normalizeItemIds(membershipsBox);

    expect(changed, 2);
    expect(entriesBox.keys, <String>['bvid:BV1']);
    expect((await entriesBox.get('bvid:BV1'))?.itemId, 'bvid:BV1');
    expect(membershipsBox.keys, <String>['liked::bvid:BV1']);
    expect(membershipsBox.get('liked::bvid:BV1')?.itemId, 'bvid:BV1');
    await identitiesBox.close();
    identitiesBox = await Hive.openBox<List>('migration_test_identities');
    final _InterruptibleLazyBox<FavoriteEntry> observedEntries =
        _InterruptibleLazyBox(entriesBox, _FailurePoint(1));
    final FavoriteEntryStore reopened = FavoriteEntryStore(
      observedEntries,
      identitiesBox,
    );
    expect(await reopened.normalizeItemIds(membershipsBox), 0);
    expect(reopened.loadIdentities(), {
      'bvid:BV1': (aid: 0, bvid: 'BV1', page: 1),
    });
    expect(observedEntries.reads, 0);
  });

  test(
    'interrupted index update rebuilds without recanonicalizing entries',
    () async {
      await store().normalizeItemIds(membershipsBox);
      final FavoriteEntry entry = _entry(
        itemId: 'bvid:BV1:cid:10',
        aid: 1,
        bvid: 'BV1',
      );
      final FavoriteEntryStore interrupted = FavoriteEntryStore(
        entriesBox,
        _InterruptibleBox(identitiesBox, _FailurePoint(3)),
      );
      await expectLater(
        interrupted.putAll({entry.itemId: entry}),
        throwsStateError,
      );
      await identitiesBox.close();
      identitiesBox = await Hive.openBox<List>('migration_test_identities');

      expect(await store().normalizeItemIds(membershipsBox), 0);
      expect(entriesBox.keys, [entry.itemId]);
      expect(store().loadIdentities(), {
        entry.itemId: (aid: 1, bvid: 'BV1', page: 1),
      });
    },
  );

  test('带 bvid 的 aid 形式迁移为 bvid 形式', () async {
    await entriesBox.put(
      'aid:42',
      _entry(itemId: 'aid:42', aid: 42, bvid: 'BV2'),
    );
    await membershipsBox.put(
      'custom:1::aid:42',
      _membership(collectionId: 'custom:1', itemId: 'aid:42'),
    );

    await store().normalizeItemIds(membershipsBox);

    expect(entriesBox.keys, <String>['bvid:BV2']);
    expect(membershipsBox.keys, <String>['custom:1::bvid:BV2']);
  });

  test('合并规范化后同 id 的重复条目与重复成员关系', () async {
    await entriesBox.put(
      'BV3',
      _entry(itemId: 'BV3', bvid: 'BV3', pageTitle: '分P'),
    );
    await entriesBox.put('bvid:BV3', _entry(itemId: 'bvid:BV3', bvid: 'BV3'));
    await entriesBox.put(
      'bvid:BV3:cid:99',
      _entry(itemId: 'bvid:BV3:cid:99', bvid: 'BV3', cid: 99),
    );
    await membershipsBox.put(
      'liked::BV3',
      _membership(
        collectionId: 'liked',
        itemId: 'BV3',
        addedAt: DateTime(2026, 1, 2),
      ),
    );
    await membershipsBox.put(
      'liked::bvid:BV3',
      _membership(
        collectionId: 'liked',
        itemId: 'bvid:BV3',
        addedAt: DateTime(2026, 1, 1),
      ),
    );
    await membershipsBox.put(
      'liked::bvid:BV3:cid:99',
      _membership(collectionId: 'liked', itemId: 'bvid:BV3:cid:99'),
    );

    await store().normalizeItemIds(membershipsBox);

    expect(entriesBox.keys.toSet(), <String>{'bvid:BV3', 'bvid:BV3:cid:99'});
    expect((await entriesBox.get('bvid:BV3'))?.pageTitle, '分P');
    expect(membershipsBox.keys.toSet(), <String>{
      'liked::bvid:BV3',
      'liked::bvid:BV3:cid:99',
    });
    expect(
      membershipsBox.get('liked::bvid:BV3')?.addedAt,
      DateTime(2026, 1, 1),
    );
  });

  test('已规范的数据不做任何改写', () async {
    await entriesBox.put(
      'bvid:BV4:cid:7',
      _entry(itemId: 'bvid:BV4:cid:7', bvid: 'BV4', cid: 7),
    );
    await membershipsBox.put(
      'liked::bvid:BV4:cid:7',
      _membership(collectionId: 'liked', itemId: 'bvid:BV4:cid:7'),
    );

    final int changed = await store().normalizeItemIds(membershipsBox);

    expect(changed, 0);
    expect(entriesBox.keys, <String>['bvid:BV4:cid:7']);
  });

  for (int failurePoint = 1; failurePoint <= 8; failurePoint++) {
    test('第 $failurePoint 步写入或清理中断后可重新迁移', () async {
      await entriesBox.put('BV5', _entry(itemId: 'BV5', bvid: 'BV5'));
      await membershipsBox.put(
        'liked::BV5',
        _membership(collectionId: 'liked', itemId: 'BV5'),
      );
      final _FailurePoint failure = _FailurePoint(failurePoint);
      final _InterruptibleLazyBox<FavoriteEntry> interruptedEntries =
          _InterruptibleLazyBox(entriesBox, failure);
      await interruptedEntries.snapshot();
      final _InterruptibleBox<FavoriteMembership> interruptedMemberships =
          _InterruptibleBox(membershipsBox, failure);

      await expectLater(
        FavoriteEntryStore(
          interruptedEntries,
          identitiesBox,
        ).normalizeItemIds(interruptedMemberships),
        throwsStateError,
      );
      for (final FavoriteMembership membership in membershipsBox.values) {
        expect(await entriesBox.get(membership.itemId), isNotNull);
      }
      for (final FavoriteMembership membership
          in interruptedMemberships.persisted.values) {
        expect(interruptedEntries.persisted[membership.itemId], isNotNull);
      }

      await entriesBox.clear();
      await entriesBox.putAll(interruptedEntries.persisted);
      await membershipsBox.clear();
      await membershipsBox.putAll(interruptedMemberships.persisted);
      await entriesBox.close();
      await membershipsBox.close();
      entriesBox = await Hive.openLazyBox<FavoriteEntry>(_entriesBoxName);
      membershipsBox = await Hive.openBox<FavoriteMembership>(
        _membershipsBoxName,
      );
      await store().normalizeItemIds(membershipsBox);

      expect(entriesBox.keys, <String>['bvid:BV5']);
      expect(membershipsBox.keys, <String>['liked::bvid:BV5']);
      expect(membershipsBox.values.single.itemId, 'bvid:BV5');
      expect(await store().normalizeItemIds(membershipsBox), 0);
    });
  }

  test('引用未知条目的成员关系保持原样', () async {
    await membershipsBox.put(
      'liked::aid:404',
      _membership(collectionId: 'liked', itemId: 'aid:404'),
    );

    final int changed = await store().normalizeItemIds(membershipsBox);

    expect(changed, 0);
    expect(membershipsBox.keys, <String>['liked::aid:404']);
  });
}

class _FailurePoint {
  _FailurePoint(this.remaining);

  int remaining;

  void check() {
    if (--remaining == 0) {
      throw StateError('interrupted migration');
    }
  }
}

class _InterruptibleLazyBox<T> implements LazyBox<T> {
  _InterruptibleLazyBox(this.box, this.failure);

  final LazyBox<T> box;
  final _FailurePoint failure;
  Map<dynamic, T> persisted = <dynamic, T>{};
  int reads = 0;

  @override
  int get length => box.length;

  @override
  Iterable<dynamic> get keys => box.keys;

  @override
  Future<T?> get(dynamic key, {T? defaultValue}) {
    reads++;
    return box.get(key, defaultValue: defaultValue);
  }

  @override
  Future<void> putAll(Map<dynamic, T> entries) async {
    failure.check();
    await box.putAll(entries);
  }

  @override
  Future<void> deleteAll(Iterable<dynamic> keys) async {
    failure.check();
    await box.deleteAll(keys);
  }

  Future<void> snapshot() async {
    persisted = <dynamic, T>{
      for (final dynamic key in keys)
        if (await box.get(key) case final T entry) key: entry,
    };
  }

  @override
  Future<void> flush() async {
    failure.check();
    await box.flush();
    await snapshot();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _InterruptibleBox<T> implements Box<T> {
  _InterruptibleBox(this.box, this.failure) : persisted = box.toMap();

  final Box<T> box;
  final _FailurePoint failure;
  Map<dynamic, T> persisted;

  @override
  Iterable<dynamic> get keys => box.keys;

  @override
  Iterable<T> get values => box.values;

  @override
  bool get isEmpty => box.isEmpty;

  @override
  T? get(dynamic key, {T? defaultValue}) =>
      box.get(key, defaultValue: defaultValue);

  @override
  Future<void> put(dynamic key, T value) async {
    failure.check();
    await box.put(key, value);
  }

  @override
  Future<void> putAll(Map<dynamic, T> entries) async {
    failure.check();
    await box.putAll(entries);
  }

  @override
  Future<void> deleteAll(Iterable<dynamic> keys) async {
    failure.check();
    await box.deleteAll(keys);
  }

  @override
  Future<void> flush() async {
    failure.check();
    await box.flush();
    persisted = box.toMap();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

FavoriteEntry _entry({
  required String itemId,
  String bvid = '',
  int aid = 0,
  int? cid,
  String? pageTitle,
}) {
  return FavoriteEntry(
    itemId: itemId,
    aid: aid,
    bvid: bvid,
    title: 'Title',
    author: 'Author',
    coverUrl: '',
    cid: cid,
    page: 1,
    pageTitle: pageTitle,
    createdAt: DateTime(2026, 1, 1),
    updatedAt: DateTime(2026, 1, 3),
  );
}

FavoriteMembership _membership({
  required String collectionId,
  required String itemId,
  DateTime? addedAt,
}) {
  return FavoriteMembership.create(
    collectionId: collectionId,
    itemId: itemId,
    addedAt: addedAt ?? DateTime(2026, 1, 1),
  );
}
