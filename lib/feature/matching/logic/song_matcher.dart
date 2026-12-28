import 'package:bilimusic/core/net/bili_client.dart';
import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:bilimusic/feature/search/data/bili_search_repository.dart';
import 'package:bilimusic/feature/search/domain/search_result_item.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<PlayableItem?> matchSong(
  Ref ref, {
  required String title,
  required String artist,
  required int durationMs,
}) async {
  final repository = BiliSearchRepository(
    ref.read(biliClientProvider.notifier),
  );
  final result = await SongMatcher(
    (query) async => (await repository.searchVideosAnonymously(query)).items,
  ).match(title: title, artist: artist, durationMs: durationMs);
  return result?.toPlayableItem();
}

class SongMatcher {
  const SongMatcher(this.search);

  final Future<List<SearchResultItem>> Function(String) search;
  static const _excludedZones = {26, 29, 31, 201, 238};
  static const _maxDurationDiffMs = 20000;
  static final _spaces = RegExp(r'\s+');
  static final _artistSeparator = RegExp(r'[/、,，;；&＆]');
  static final _coverMarker = RegExp(
    r'翻\s*唱|\bcover(?:ed)?\b|歌ってみた',
    caseSensitive: false,
  );

  static String buildQuery(String title, String artist) => [title, artist]
      .map((part) => part.trim().replaceAll(_spaces, ' '))
      .where((part) => part.isNotEmpty)
      .join('-');

  static String _normalize(String value) =>
      value.toLowerCase().replaceAll(_spaces, '');

  Future<SearchResultItem?> match({
    required String title,
    required String artist,
    required int durationMs,
  }) async {
    final song = _normalize(title);
    final artists = artist
        .split(_artistSeparator)
        .map(_normalize)
        .where((s) => s.isNotEmpty)
        .toSet();
    if (song.isEmpty || artists.isEmpty || durationMs <= 0) return null;
    final titleWithMarker = _coverMarker.hasMatch(title)
        ? title.trim().toLowerCase()
        : null;
    final candidates = await search(buildQuery(title, artist));
    SearchResultItem? best;
    double bestScore = -1;
    for (final candidate in candidates) {
      if (_excludedZones.contains(candidate.typeId) || candidate.bvid.isEmpty) {
        continue;
      }
      final name = _normalize(candidate.title);
      if (!name.contains(song)) continue;
      final matchedArtists = artists.where(name.contains).length;
      if (matchedArtists == 0) continue;
      final description = titleWithMarker == null
          ? candidate.title
          : candidate.title.toLowerCase().replaceFirst(titleWithMarker, ' ');
      if (_coverMarker.hasMatch(description) ||
          _coverMarker.hasMatch(candidate.tagText)) {
        continue;
      }
      final length = parseDurationMs(candidate.duration);
      final diff = (length - durationMs).abs();
      if (length <= 0 || diff > _maxDurationDiffMs) continue;
      final artistScore = 10 * matchedArtists / artists.length;
      final durationScore = (_maxDurationDiffMs - diff) / 1000;
      final score = artistScore + durationScore;
      if (score > bestScore) {
        best = candidate;
        bestScore = score;
      }
    }
    return best;
  }

  static int parseDurationMs(String value) {
    final parts = value.trim().split(':');
    if (parts.length == 1) {
      final raw = int.tryParse(parts.first) ?? 0;
      if (raw <= 0) return 0;
      return raw >= 10000 ? raw : raw * 1000;
    }
    if (parts.length > 3) return 0;
    var seconds = 0;
    for (var i = 0; i < parts.length; i++) {
      final part = int.tryParse(parts[i]);
      if (part == null || part < 0 || (i > 0 && part >= 60)) return 0;
      seconds = seconds * 60 + part;
    }
    return seconds * 1000;
  }
}
