import 'dart:io';

import 'package:bilimusic/core/settings/app_settings_store.dart';
import 'package:bilimusic/feature/favorites/domain/favorite_entry.dart';
import 'package:bilimusic/feature/favorites/logic/favorite_sort.dart';
import 'package:bilimusic/feature/metadata/domain/metadata.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

FavoriteEntry entry(int id, String title, String? duration) => FavoriteEntry(
  itemId: '$id',
  aid: id,
  bvid: 'BV$id',
  title: title,
  author: title,
  coverUrl: '',
  durationText: duration,
  createdAt: DateTime(2025, 1, id),
  updatedAt: DateTime(2026),
);

void main() {
  final a = entry(2, '张', '9:59');
  final b = entry(1, '安', '1:00:00');
  final c = entry(3, 'Beta', '--:--');
  final items = List<FavoriteEntry>.unmodifiable([a, b, c]);
  final tags = {
    a.contentId: const Metadata(stableId: '2', title: ' beta ', artist: 'A'),
    b.contentId: const Metadata(stableId: '1', title: '  ', artist: 'Z'),
  };

  test('title and artist use pinyin, cached fields and stable ties', () {
    const title = (sort: FavoriteSort.title, descending: false);
    expect(sortFavorites(items, title, {}), [b, c, a]);
    expect(sortFavorites(items, title, tags), [b, a, c]);
    expect(
      sortFavorites(items, (sort: FavoriteSort.title, descending: true), tags),
      [a, c, b],
    );
    expect(
      sortFavorites(items, (
        sort: FavoriteSort.artist,
        descending: false,
      ), tags),
      [a, c, b],
    );
  });

  test('sorts by date or numeric duration, keeping missing values last', () {
    expect(
      sortFavorites(
        items,
        (sort: FavoriteSort.time, descending: true),
        {},
        addedAt: {b.itemId: DateTime(2026)},
      ),
      [b, c, a],
    );
    expect(
      sortFavorites(items, (sort: FavoriteSort.time, descending: true), {}),
      [c, a, b],
    );
    expect(
      sortFavorites(items, (sort: FavoriteSort.duration, descending: true), {}),
      [b, a, c],
    );
    expect(
      sortFavorites(items, (
        sort: FavoriteSort.duration,
        descending: false,
      ), {}),
      [a, b, c],
    );
    expect(
      sortFavorites(items, (
        sort: FavoriteSort.original,
        descending: false,
      ), {}),
      [a, b, c],
    );
    expect(favoriteDurationSeconds(' 63:20 '), 3800);
    for (final text in [null, '', '00:00', '1:60', '-1', 'abc']) {
      expect(favoriteDurationSeconds(text), isNull);
    }
  });

  test(
    'remembers each collection independently and ignores invalid preferences',
    () async {
      final directory = await Directory.systemTemp.createTemp('favorite-sort-');
      addTearDown(() async {
        await Hive.close();
        await directory.delete(recursive: true);
      });
      Hive.init(directory.path);
      final settings = AppSettingsStore(await Hive.openBox<String>('prefs'));
      const original = (sort: FavoriteSort.original, descending: false);
      const choice = (sort: FavoriteSort.artist, descending: true);
      await saveFavoriteSort(settings, 'local:a', choice);
      expect(readFavoriteSort(settings, 'local:a'), choice);
      expect(readFavoriteSort(settings, 'remote:1'), original);
      await settings.writeString('favorites.sort.local:a', 'unknown:desc');
      expect(readFavoriteSort(settings, 'local:a'), original);
    },
  );
}
