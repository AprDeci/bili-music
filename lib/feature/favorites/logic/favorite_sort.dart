import 'package:bilimusic/core/settings/app_settings_store.dart';
import 'package:bilimusic/feature/favorites/domain/favorite_entry.dart';
import 'package:bilimusic/feature/metadata/domain/metadata.dart';
import 'package:lpinyin/lpinyin.dart';

enum FavoriteSort { original, title, artist }

String _sortKey(String collectionId) => 'favorites.sort.$collectionId';

FavoriteSort readFavoriteSort(AppSettingsStore settings, String collectionId) {
  final value = settings.readString(_sortKey(collectionId), defaultValue: '');
  return switch (value) {
    'title' || 'title:desc' => FavoriteSort.title,
    'artist' || 'artist:desc' => FavoriteSort.artist,
    _ => FavoriteSort.original,
  };
}

Future<void> saveFavoriteSort(
  AppSettingsStore settings,
  String collectionId,
  FavoriteSort sort,
) => settings.writeString(_sortKey(collectionId), sort.name);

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
  FavoriteSort sort,
  Map<String, Metadata> metadata,
) {
  List<FavoriteEntry> by(String? Function(FavoriteEntry) key) {
    final keys = items.map(key).toList(growable: false);
    final indices = List.generate(items.length, (index) => index);
    indices.sort((a, b) {
      final left = keys[a];
      final right = keys[b];
      if (left == null) return right == null ? a.compareTo(b) : 1;
      if (right == null) return -1;
      final order = left.compareTo(right);
      return order == 0 ? a.compareTo(b) : order;
    });
    return indices.map((index) => items[index]).toList(growable: false);
  }

  return switch (sort) {
    FavoriteSort.original => items,
    FavoriteSort.title => by(
      (item) => _pinyin(metadata[item.contentId]?.title, item.title),
    ),
    FavoriteSort.artist => by(
      (item) => _pinyin(metadata[item.contentId]?.artist, item.author),
    ),
  };
}
