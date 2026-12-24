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
    expect(sortFavorites(items, FavoriteSort.title, {}), [b, c, a]);
    expect(sortFavorites(items, FavoriteSort.title, tags), [b, a, c]);
    expect(sortFavorites(items, FavoriteSort.artist, tags), [a, c, b]);
  });

  test('default preserves the collection order', () {
    expect(sortFavorites(items, FavoriteSort.original, tags), same(items));
  });

  test('parses durations for duplicate detection', () {
    expect(favoriteDurationSeconds(' 63:20 '), 3800);
    for (final text in [null, '', '00:00', '1:60', '-1', 'abc']) {
      expect(favoriteDurationSeconds(text), isNull);
    }
  });

  test(
    'remembers each collection independently and normalizes legacy settings',
    () async {
      final directory = await Directory.systemTemp.createTemp('favorite-sort-');
      addTearDown(() async {
        await Hive.close();
        await directory.delete(recursive: true);
      });
      Hive.init(directory.path);
      final settings = AppSettingsStore(await Hive.openBox<String>('prefs'));
      const key = 'favorites.sort.local:a';
      await saveFavoriteSort(settings, 'local:a', FavoriteSort.artist);
      expect(settings.readString(key, defaultValue: ''), 'artist');
      expect(readFavoriteSort(settings, 'local:a'), FavoriteSort.artist);
      expect(readFavoriteSort(settings, 'remote:1'), FavoriteSort.original);
      for (final (value, sort) in [
        ('title:desc', FavoriteSort.title),
        ('artist:desc', FavoriteSort.artist),
        ('duration', FavoriteSort.original),
        ('duration:desc', FavoriteSort.original),
        ('time', FavoriteSort.original),
        ('time:desc', FavoriteSort.original),
        ('original:desc', FavoriteSort.original),
        ('unknown:desc', FavoriteSort.original),
      ]) {
        await settings.writeString(key, value);
        expect(readFavoriteSort(settings, 'local:a'), sort, reason: value);
      }
    },
  );
}
