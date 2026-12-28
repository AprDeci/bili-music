import 'package:bilimusic/feature/home/domain/chart_track.dart';
import 'package:bilimusic/feature/home/logic/netease_hot_chart.dart';
import 'package:bilimusic/feature/home/logic/music_ranking_controller.dart';
import 'package:bilimusic/feature/home/logic/qq_hot_chart.dart';
import 'package:bilimusic/feature/matching/logic/song_matcher.dart';
import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'chart_selection.g.dart';

enum ChartSource {
  qq('QQ音乐热歌榜'),
  netease('网易云热歌榜'),
  bili('Blibili热门');

  const ChartSource(this.label);
  final String label;
}

@Riverpod(keepAlive: true)
class ChartSelection extends _$ChartSelection {
  @override
  ChartSource build() => ChartSource.qq;

  void select(ChartSource source) {
    if (state == source) return;
    ref.read(chartMatchesProvider.notifier).cancel();
    state = source;
  }

  Future<void> refresh() async {
    if (state == ChartSource.bili) {
      return ref.read(musicRankingControllerProvider.notifier).refresh();
    }
    await AsyncValue.guard(
      () => state == ChartSource.netease
          ? ref.refresh(neteaseHotChartProvider.future)
          : ref.refresh(qqHotChartProvider.future),
    );
  }
}

@Riverpod(keepAlive: true)
class ChartMatches extends _$ChartMatches {
  final _cache = <String, PlayableItem>{};
  final _pending = <String, Future<PlayableItem?>>{};
  int _request = 0;

  @override
  String? build() => null;

  void cancel() {
    _request++;
    state = null;
  }

  Future<PlayableItem?> resolve(ChartTrack track) => matchSong(
    ref,
    title: track.title,
    artist: track.artist,
    durationMs: track.durationMs,
  );

  Future<PlayableItem?> lookup(ChartSource source, ChartTrack track) async {
    final id = '${source.name}:${track.id}';
    final cached = _cache[id];
    if (cached != null) return cached;
    final item = await _pending.putIfAbsent(
      id,
      () => resolve(track).whenComplete(() {
        _pending.remove(id);
      }),
    );
    if (item != null) _cache[id] = item;
    return item;
  }

  Future<void> matchLatest(
    ChartTrack track,
    Future<void> Function(PlayableItem?) done,
    void Function() failed,
  ) async {
    final source = ref.read(chartSelectionProvider);
    final id = '${source.name}:${track.id}';
    if (state == id) return;
    final request = ++_request;
    state = id;
    PlayableItem? item;
    try {
      item = await lookup(source, track);
    } on Object {
      if (ref.mounted && request == _request) failed();
      return;
    } finally {
      if (ref.mounted && request == _request) state = null;
    }
    if (ref.mounted && request == _request) await done(item);
  }
}
