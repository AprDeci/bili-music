import 'dart:convert';

import 'package:bilimusic/feature/favorites/domain/favorite_entry.dart';
import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:bilimusic/feature/player/domain/player_state.dart';
import 'package:hive_ce/hive.dart';

class FmSessionStore {
  FmSessionStore(this._prefs, String account) : _key = 'fm.session.v1.$account';

  final Box<String> _prefs;
  final String _key;
  List<PlayableItem> queue = const [];
  int index = 0;
  Duration position = Duration.zero;
  bool preview = false;
  int? lastActivityMs;
  int? failedAtMs;

  bool expired(int now) {
    final last = lastActivityMs;
    return queue.isEmpty ||
        last == null ||
        now < last ||
        now - last >= const Duration(minutes: 30).inMilliseconds;
  }

  bool canRetry(int now) {
    final last = failedAtMs;
    return last == null ||
        now < last ||
        now - last >= const Duration(minutes: 5).inMilliseconds;
  }

  void replacePreview(List<PlayableItem> items, int now) {
    queue = items;
    index = 0;
    position = Duration.zero;
    preview = true;
    lastActivityMs = now;
    failedAtMs = null;
  }

  Map<String, dynamic> load() {
    final raw = _prefs.get(_key);
    if (raw == null || raw.isEmpty) return {};
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final items = (json['queue'] as List)
          .take(64)
          .map(
            (v) =>
                FavoriteEntry.fromJson(v as Map<String, dynamic>)
                    .toPlayableItem(),
          )
          .where((i) => i.hasIdentity)
          .toList();
      index = items.isEmpty
          ? 0
          : (json['index'] as int).clamp(0, items.length - 1);
      position = Duration(
        milliseconds: (json['position'] as int).clamp(0, 86400000),
      );
      queue = items;
      preview = json['preview'] == true;
      lastActivityMs = json['lastActivityMs'] as int?;
      failedAtMs = json['failedAtMs'] as int?;
      return json['engine'] as Map<String, dynamic>;
    } on Object {
      queue = const [];
      index = 0;
      position = Duration.zero;
      return {};
    }
  }

  void capture(PlayerState player) {
    if (!player.hasActiveQueueIndex) return;
    preview = false;
    final current = player.currentQueueIndex!;
    final start = (current - 24).clamp(0, current);
    queue = player.queue.skip(start).take(64).toList();
    index = current - start;
    position = player.position;
  }

  Future<void> save(Map<String, dynamic> engine) => _prefs.put(
    _key,
    jsonEncode({
      'queue': queue
          .map((item) => FavoriteEntry.fromPlayableItem(item).toJson())
          .toList(),
      'index': index,
      'position': position.inMilliseconds,
      'preview': preview,
      'lastActivityMs': lastActivityMs,
      'failedAtMs': failedAtMs,
      'engine': engine,
    }),
  );
}
