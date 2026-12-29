import 'dart:math';

import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:bilimusic/feature/recommendations/domain/recommendation_track.dart';

class DailyEngine {
  DailyEngine({Random? random}) : _random = random ?? Random();

  final Random _random;
  static const size = 30;
  static final _cover = RegExp(r'翻唱|\bcover\b', caseSensitive: false);
  static final _artist = RegExp(r'^([^【《\[|]{1,40}?)\s+[-–—]\s+');

  static String songKey(PlayableItem item) => RecommendationTrack.songKey(item);

  static int seedCount(int count) => switch (count) {
    <= 0 => 5,
    <= 5 => count,
    <= 10 => 5,
    <= 30 => 6,
    <= 50 => 8,
    <= 100 => 10,
    <= 300 => 12,
    _ => 15,
  };

  List<PlayableItem> select({
    required Map<String, List<PlayableItem>> pools,
    required Set<String> excluded,
    required Set<String> recent,
    required Set<String> fmRecent,
    required Set<String> negative,
  }) {
    final songs = <String, _Candidate>{};
    final videos = <String, _Candidate>{};
    final groups = <List<_Candidate>>[];
    for (final pool in pools.values) {
      final group = <_Candidate>{};
      for (final item in pool) {
        if (!RecommendationTrack.valid(item) ||
            pools.containsKey(item.bvid) ||
            _cover.hasMatch('${item.title} ${item.pageTitle ?? ''}')) {
          continue;
        }
        final key = songKey(item);
        bool matches(Set<String> keys) =>
            keys.contains(key) ||
            keys.contains(item.bvid) ||
            keys.contains(item.stableId) ||
            keys.contains('bvid:${item.bvid}') ||
            (item.aid > 0 && keys.contains('aid:${item.aid}'));
        if (matches(excluded) || matches(negative)) continue;
        final candidate =
            videos[item.bvid] ??
            songs[key] ??
            _Candidate(
              item,
              _artist
                  .firstMatch(item.lyricSearchTitles.first)
                  ?.group(1)
                  ?.trim()
                  .toLowerCase(),
              _random.nextDouble(),
            );
        videos[item.bvid] = songs[key] = candidate;
        candidate.recent |= matches(recent);
        candidate.fmRecent |= matches(fmRecent);
        if (group.add(candidate)) candidate.hits++;
      }
      if (group.isNotEmpty) groups.add(group.toList());
    }

    groups.shuffle(_random);
    for (final group in groups) {
      group.sort((a, b) => b.score.compareTo(a.score));
    }
    final result = <PlayableItem>[];
    final artists = <String, int>{};
    final picked = <_Candidate>{};
    void fill({required bool allowRecent, required bool limitArtist}) {
      bool eligible(_Candidate song) =>
          !picked.contains(song) &&
          (allowRecent || !song.recent) &&
          (!limitArtist || (artists[song.artist] ?? 0) < 3);
      while (result.length < size) {
        final before = result.length;
        for (final group in groups) {
          final song = group.where(eligible).firstOrNull;
          if (song == null) continue;
          final artist = song.artist;
          if (artist != null) artists[artist] = (artists[artist] ?? 0) + 1;
          picked.add(song);
          result.add(song.item);
          if (result.length == size) return;
        }
        if (result.length == before) return;
      }
    }

    for (final allowRecent in [false, true]) {
      fill(allowRecent: allowRecent, limitArtist: true);
      fill(allowRecent: allowRecent, limitArtist: false);
    }
    return result;
  }
}

class _Candidate {
  _Candidate(this.item, this.artist, this.jitter);

  final PlayableItem item;
  final String? artist;
  final double jitter;
  int hits = 0;
  bool recent = false;
  bool fmRecent = false;

  double get score => min(2, hits - 1) + jitter - (fmRecent ? 3 : 0);
}
