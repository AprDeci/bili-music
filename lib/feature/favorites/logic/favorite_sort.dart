import 'package:bilimusic/core/settings/app_settings_store.dart';
import 'package:bilimusic/feature/favorites/domain/favorite_entry.dart';
import 'package:bilimusic/feature/metadata/domain/metadata.dart';
import 'package:lpinyin/lpinyin.dart';

enum FavoriteSort { original, title, artist, time, duration }

typedef SortChoice = ({FavoriteSort sort, bool descending});

String _sortKey(String collectionId) => 'favorites.sort.$collectionId';

SortChoice readFavoriteSort(AppSettingsStore settings, String collectionId) {
  final value = settings.readString(_sortKey(collectionId), defaultValue: '');
  for (final sort in FavoriteSort.values) {
    if (value == sort.name || value == '${sort.name}:desc') {
      return (sort: sort, descending: value.endsWith(':desc'));
    }
  }
  return (sort: FavoriteSort.original, descending: false);
}

Future<void> saveFavoriteSort(
  AppSettingsStore settings,
  String collectionId,
  SortChoice choice,
) => settings.writeString(
  _sortKey(collectionId),
  choice.descending ? '${choice.sort.name}:desc' : choice.sort.name,
);

final _durationPattern = RegExp(r'^\d+(?::[0-5]?\d){0,2}$');

int? favoriteDurationSeconds(String? text) {
  final value = text?.trim() ?? '';
  if (!_durationPattern.hasMatch(value)) return null;
  var total = 0;
  for (final part in value.split(':')) {
    final number = int.tryParse(part);
    if (number == null) return null;
    total = total * 60 + number;
  }
  return total > 0 ? total : null;
}

String? _pinyin(String? preferred, String fallback) {
  final value = preferred?.trim() ?? '';
  final text = value.isEmpty ? fallback.trim() : value;
  if (text.isEmpty) return null;
  return PinyinHelper.getPinyinE(
    text,
    separator: '',
    format: PinyinFormat.WITHOUT_TONE,
  ).toLowerCase();
}

List<FavoriteEntry> sortFavorites(
  List<FavoriteEntry> items,
  SortChoice choice,
  Map<String, Metadata> metadata, {
  Map<String, DateTime> addedAt = const {},
}) {
  List<FavoriteEntry> by<T extends Comparable<T>>(
    T? Function(FavoriteEntry) key,
  ) {
    final keys = items.map(key).toList(growable: false);
    final indices = List.generate(items.length, (index) => index);
    indices.sort((a, b) {
      final left = keys[a];
      final right = keys[b];
      if (left == null) return right == null ? a.compareTo(b) : 1;
      if (right == null) return -1;
      final order = left.compareTo(right);
      if (order == 0) return a.compareTo(b);
      return choice.descending ? -order : order;
    });
    return indices.map((index) => items[index]).toList(growable: false);
  }

  return switch (choice.sort) {
    FavoriteSort.original =>
      choice.descending ? items.reversed.toList() : items,
    FavoriteSort.title => by(
      (item) => _pinyin(metadata[item.contentId]?.title, item.title),
    ),
    FavoriteSort.artist => by(
      (item) => _pinyin(metadata[item.contentId]?.artist, item.author),
    ),
    FavoriteSort.time => by((item) => addedAt[item.itemId] ?? item.createdAt),
    FavoriteSort.duration => by<num>(
      (item) => favoriteDurationSeconds(item.durationText),
    ),
  };
}
