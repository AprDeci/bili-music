import 'dart:async';

import 'package:bilimusic/core/bili/session/bili_session_controller.dart';
import 'package:bilimusic/core/hive/hive_keys.dart';
import 'package:bilimusic/core/net/bili_client.dart';
import 'package:bilimusic/feature/daily/data/daily_store.dart';
import 'package:bilimusic/feature/daily/domain/daily_engine.dart';
import 'package:bilimusic/feature/favorites/domain/favorites_state.dart';
import 'package:bilimusic/feature/favorites/logic/favorites_controller.dart';
import 'package:bilimusic/feature/fm/data/fm_session_store.dart';
import 'package:bilimusic/feature/home/logic/chart_selection.dart';
import 'package:bilimusic/feature/home/logic/qq_hot_chart.dart';
import 'package:bilimusic/feature/metadata/data/metadata_cache_repository.dart';
import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:bilimusic/feature/recommendations/data/related_music_repository.dart';
import 'package:bilimusic/feature/recommendations/domain/recommendation_track.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce/hive.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'daily_controller.g.dart';

typedef DailyState = ({
  List<PlayableItem> tracks,
  DateTime? date,
  bool busy,
  String? error,
});
typedef DailyLookup = Future<List<PlayableItem>> Function(String bvid);

@Riverpod(keepAlive: true)
DailyLookup dailyLookup(Ref ref) => DailyRepository(
  client: ref.read(biliClientProvider.notifier),
  prefs: Hive.box<String>(HiveBoxNames.prefs),
).related;

@Riverpod(keepAlive: true)
class DailyController extends _$DailyController {
  int _epoch = 0;
  DateTime? _failed;
  late DailyStore _store;
  late String _account;

  DateTime get now => DateTime.now();
  DateTime get _today {
    final time = now;
    return DateTime(time.year, time.month, time.day);
  }

  @override
  DailyState build() {
    if (!Hive.isBoxOpen(HiveBoxNames.prefs)) {
      return (tracks: const [], date: null, busy: false, error: null);
    }
    _epoch++;
    _failed = null;
    _account = ref.watch(
      biliSessionControllerProvider.select((s) => s?.dedeUserId ?? ''),
    );
    _store = DailyStore(Hive.box<String>(HiveBoxNames.prefs), _account);
    final cached = _store.load();
    checkDay();
    return (tracks: cached.tracks, date: cached.date, busy: false, error: null);
  }

  bool _active(int epoch) => ref.mounted && epoch == _epoch;

  void checkDay() {
    final epoch = _epoch;
    if (epoch == 0) return;
    scheduleMicrotask(() {
      if (!_active(epoch) || state.busy || state.date == _today) return;
      final failed = _failed;
      if (failed != null &&
          !failed.isBefore(_today) &&
          !now.isBefore(failed) &&
          now.difference(failed) < const Duration(minutes: 5)) {
        return;
      }
      unawaited(_generate(epoch, _today));
    });
  }

  Future<void> _generate(int epoch, DateTime day) async {
    final previous = state;
    state = (
      tracks: previous.tracks,
      date: previous.date,
      busy: true,
      error: null,
    );
    try {
      final history = _store.recent(day);
      final previousSeeds = history.expand((h) => h.seeds).toSet();
      final recent = history.expand((h) => h.songs).toSet();
      final fm = FmSessionStore(Hive.box<String>(HiveBoxNames.prefs), _account);
      final feedback = fm.load();
      Set<String> keys(String field) =>
          (feedback[field] as List?)?.whereType<String>().toSet() ?? {};
      final negative = keys('negative');
      final fmRecent = keys('recent');
      final favorites = ref.read(favoritesControllerProvider);
      final music = favorites.collections
          .where((c) => !c.isSpoken)
          .map((c) => c.id)
          .toSet();
      final ids =
          favorites.memberships
              .where((m) => music.contains(m.collectionId))
              .map((m) => m.itemId)
              .toSet()
              .toList()
            ..shuffle();
      final target = DailyEngine.seedCount(ids.length);
      final roots = await _roots(
        ids,
        target + 5,
        previousSeeds,
        negative,
        epoch,
      );
      if (!_active(epoch)) return;
      final pools = <String, List<PlayableItem>>{};
      final excluded = _excluded(favorites);
      final engine = DailyEngine();
      final lookup = ref.read(dailyLookupProvider);
      var tracks = <PlayableItem>[];
      Future<void> collect(PlayableItem root) async {
        excluded.add(DailyEngine.songKey(root));
        pools[root.bvid] = await lookup(root.bvid);
        if (!_active(epoch) || pools.length < target) return;
        if (favorites != ref.read(favoritesControllerProvider)) {
          excluded.addAll(_excluded(ref.read(favoritesControllerProvider)));
        }
        tracks = engine.select(
          pools: pools,
          excluded: excluded,
          recent: recent,
          fmRecent: fmRecent,
          negative: negative,
        );
      }

      for (final item in roots) {
        await collect(item);
        if (!_active(epoch)) return;
        if (tracks.length == 30) break;
      }
      if (tracks.length < 30 && pools.length < target + 5) {
        final chart = (await ref.read(qqHotChartProvider.future)).toList()
          ..shuffle();
        if (!_active(epoch)) return;
        final matcher = ref.read(chartMatchesProvider.notifier);
        final repeats = <String, PlayableItem>{};
        for (final track in chart.take(15)) {
          final item = await matcher.lookup(ChartSource.qq, track);
          if (!_active(epoch)) return;
          if (item == null ||
              pools.containsKey(item.bvid) ||
              !_usable(item, negative)) {
            continue;
          }
          if (previousSeeds.contains(item.bvid)) {
            repeats[item.bvid] = item;
            continue;
          }
          await collect(item);
          if (!_active(epoch)) return;
          if (tracks.length == 30 || pools.length >= target + 5) break;
        }
        for (final item in repeats.values) {
          if (tracks.length == 30 || pools.length >= target + 5) break;
          await collect(item);
          if (!_active(epoch)) return;
        }
      }
      if (tracks.length != 30 && pools.length < target) {
        tracks = engine.select(
          pools: pools,
          excluded: excluded,
          recent: recent,
          fmRecent: fmRecent,
          negative: negative,
        );
      }
      if (tracks.length != 30) throw const FmException('暂时没有足够的推荐歌曲');
      if (_today != day) return;
      final songs = <String>{
        for (final item in tracks) ...[item.bvid, DailyEngine.songKey(item)],
      };
      await _store.publish((
        day: day,
        seeds: pools.keys.toSet(),
        songs: songs,
      ), tracks);
      if (!_active(epoch)) return;
      _failed = null;
      state = (
        tracks: List<PlayableItem>.unmodifiable(tracks),
        date: day,
        busy: false,
        error: null,
      );
    } on Object catch (error) {
      if (!_active(epoch)) return;
      _failed = now;
      state = (
        tracks: previous.tracks,
        date: previous.date,
        busy: false,
        error: error is FmException ? error.message : '暂时无法生成每日推荐',
      );
    } finally {
      if (_active(epoch) && day != _today) {
        if (state.busy) state = previous;
        _failed = null;
        checkDay();
      }
    }
  }

  bool _usable(PlayableItem item, Set<String> negative) =>
      RecommendationTrack.valid(item) &&
      !negative.contains(item.bvid) &&
      !negative.contains(DailyEngine.songKey(item));

  Future<List<PlayableItem>> _roots(
    List<String> ids,
    int limit,
    Set<String> recent,
    Set<String> negative,
    int epoch,
  ) async {
    final reader = ref.read(favoritesControllerProvider.notifier);
    final cache = Hive.isBoxOpen(metadataCacheBoxName)
        ? ref.read(metadataCacheRepositoryProvider)
        : null;
    final artists = <String, int>{};
    final chosen = <PlayableItem>[];
    final overflow = <PlayableItem>[];
    final repeats = <PlayableItem>[];
    final seen = <String>{};
    for (final id in ids.take(160)) {
      final entry = await reader.readEntry(id);
      if (!_active(epoch)) return [];
      if (entry == null) continue;
      final item = entry.toPlayableItem();
      if (!_usable(item, negative) || !seen.add(item.bvid)) continue;
      if (recent.contains(item.bvid)) {
        repeats.add(item);
        continue;
      }
      final artist = (await cache?.getCachedMetadataByContentId(
        entry.contentId,
      ))?.artist?.trim().toLowerCase();
      if (!_active(epoch)) return [];
      if (artist != null && artist.isNotEmpty) {
        final count = artists[artist] ?? 0;
        if (count >= 2) {
          overflow.add(item);
          continue;
        }
        artists[artist] = count + 1;
      }
      chosen.add(item);
      if (chosen.length == limit) break;
    }
    return [...chosen, ...overflow, ...repeats].take(limit).toList();
  }

  Set<String> _excluded(FavoritesState favorites) {
    final result = <String>{};
    for (final membership in favorites.memberships) {
      final id = membership.itemId;
      final identity = favorites.identityFor(id);
      result.add(id);
      if (identity != null) {
        if (identity.bvid.isNotEmpty) result.add(identity.bvid);
        if (identity.aid > 0) result.add('aid:${identity.aid}');
      } else if (id.startsWith('bvid:')) {
        result.add(id.split(':')[1]);
      }
    }
    return result;
  }
}
