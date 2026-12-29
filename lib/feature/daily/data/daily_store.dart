import 'dart:convert';

import 'package:bilimusic/feature/favorites/domain/favorite_entry.dart';
import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:hive_ce/hive.dart';

typedef DailyHistory = ({DateTime day, Set<String> seeds, Set<String> songs});

class DailyStore {
  DailyStore(this._prefs, String account) : _key = 'daily.v1.$account';

  final Box<String> _prefs;
  final String _key;
  List<DailyHistory> _history = const [];

  Iterable<DailyHistory> recent(DateTime day) {
    final cutoff = DateTime(day.year, day.month, day.day - 7);
    return _history.where(
      (h) => !h.day.isBefore(cutoff) && h.day.isBefore(day),
    );
  }

  ({DateTime? date, List<PlayableItem> tracks}) load() {
    const empty = (date: null, tracks: <PlayableItem>[]);
    final raw = _prefs.get(_key);
    if (raw == null) return empty;
    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final date = DateTime.parse(data['date'] as String);
      final items = data['tracks'] as List;
      if (items.length != 30) return empty;
      final tracks = List<PlayableItem>.unmodifiable(
        items.map(
          (item) =>
              FavoriteEntry.fromJson(item as Map<String, dynamic>)
                  .toPlayableItem(),
        ),
      );
      if (tracks.any((item) => !item.hasIdentity || item.isSpoken) ||
          tracks.map((item) => item.stableId).toSet().length != 30) {
        return empty;
      }
      _history = (data['history'] as List)
          .take(8)
          .map(
            (entry) => (
              day: DateTime.parse(entry['day'] as String),
              seeds: (entry['seeds'] as List).whereType<String>().toSet(),
              songs: (entry['songs'] as List).whereType<String>().toSet(),
            ),
          )
          .toList();
      return (date: date, tracks: tracks);
    } on Object {
      return empty;
    }
  }

  Future<void> publish(DailyHistory entry, List<PlayableItem> tracks) async {
    if (tracks.length != 30) throw StateError('每日推荐尚未生成完整');
    final history = [entry, ...recent(entry.day)];
    await _prefs.put(
      _key,
      jsonEncode({
        'date': entry.day.toIso8601String(),
        'tracks': tracks
            .map((item) => FavoriteEntry.fromPlayableItem(item).toJson())
            .toList(),
        'history': [
          for (final h in history)
            {
              'day': h.day.toIso8601String(),
              'seeds': h.seeds.toList(),
              'songs': h.songs.toList(),
            },
        ],
      }),
    );
    _history = history;
  }
}
