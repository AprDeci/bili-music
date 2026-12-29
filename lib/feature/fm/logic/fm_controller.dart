import 'dart:async';

import 'package:bilimusic/common/util/toast_util.dart';
import 'package:bilimusic/core/bili/session/bili_session_controller.dart';
import 'package:bilimusic/core/hive/hive_keys.dart';
import 'package:bilimusic/core/net/bili_client.dart';
import 'package:bilimusic/feature/favorites/domain/favorites_state.dart';
import 'package:bilimusic/feature/favorites/logic/favorites_controller.dart';
import 'package:bilimusic/feature/fm/data/fm_repository.dart';
import 'package:bilimusic/feature/fm/data/fm_session_store.dart';
import 'package:bilimusic/feature/fm/domain/fm_engine.dart';
import 'package:bilimusic/feature/home/logic/chart_selection.dart';
import 'package:bilimusic/feature/home/logic/qq_hot_chart.dart';
import 'package:bilimusic/feature/metadata/logic/metadata_lookup_service.dart';
import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:bilimusic/feature/player/domain/player_state.dart';
import 'package:bilimusic/feature/player/logic/player_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce/hive.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'fm_controller.g.dart';

typedef FmState = ({
  PlayableItem? track,
  bool playing,
  bool busy,
  bool active,
  bool hasSession,
  bool boosted,
  String diagnostics,
});

@Riverpod(keepAlive: true)
FmRepository fmRepository(Ref ref) => FmRepository(
  client: ref.read(biliClientProvider.notifier),
  prefs: Hive.box<String>(HiveBoxNames.prefs),
);

@riverpod
Future<String?> fmPreviewCover(Ref ref, PlayableItem track) async {
  if (track.isSpoken || track.lyricSearchTitles.isEmpty) return null;
  try {
    final service = ref.watch(metadataLookupServiceProvider);
    final keyword = await service.resolveSearchKeyword(
      track.lyricSearchTitles.join('\n'),
      stableId: track.stableId,
      fallbackTitle: track.lyricSearchTitles.first,
    );
    if (!ref.mounted || keyword.isEmpty) return null;
    final results = await service.metingRepository.search(
      keyword: keyword,
      server: service.resolveServer(keyword),
    );
    if (!ref.mounted || results.isEmpty) return null;
    return (await service.metingRepository.fetchPicture(results.first)).trim();
  } on Object {
    return null;
  }
}

@Riverpod(keepAlive: true)
class FmController extends _$FmController {
  static const label = '私人 FM';
  late FmEngine _engine;
  late FmSessionStore _store;
  late String _tag;
  int _epoch = 0;
  bool _busy = false;
  String? _lastRefill;
  String _status = '';
  int _favoriteCount = 0;
  bool _hasMusic = false;
  int get nowMs => DateTime.now().millisecondsSinceEpoch;
  Future<void>? _prefetching;
  FmRepository? _source;
  PlayerState get _player => ref.read(playerControllerProvider);
  PlayerController get _controls => ref.read(playerControllerProvider.notifier);

  @override
  FmState build() {
    if (!Hive.isBoxOpen(HiveBoxNames.prefs)) {
      return (
        track: null,
        playing: false,
        busy: false,
        active: false,
        hasSession: false,
        boosted: false,
        diagnostics: '存储尚未初始化',
      );
    }
    final account = ref.watch(
      biliSessionControllerProvider.select((s) => s?.dedeUserId ?? ''),
    );
    _epoch++;
    _busy = false;
    _lastRefill = null;
    _status = '';
    _favoriteCount = 0;
    _tag = 'private-fm:$account';
    _store = FmSessionStore(Hive.box<String>(HiveBoxNames.prefs), account);
    _engine = FmEngine()..restore(_store.load());
    _prefetching = null;
    ref.listen(playerControllerProvider, _onPlayback);
    ref.listen(favoritesControllerProvider, _onFavorites);
    _hasMusic = _musicIds(ref.read(favoritesControllerProvider)).isNotEmpty;
    checkSession();
    return _snapshot();
  }

  void checkSession() {
    final epoch = _epoch;
    scheduleMicrotask(() {
      if (epoch != 0 && _valid(epoch) && !_busy) unawaited(_ensurePreview());
    });
  }

  Future<void> _ensurePreview() async {
    if (_prefetching != null) return _prefetching;
    final p = _player;
    final now = nowMs;
    if ((_owns(p) && (p.isPlaying || p.isLoading)) ||
        !_store.expired(now) ||
        !_store.canRetry(now)) {
      return;
    }
    await (_prefetching = _loadPreview(_epoch));
  }

  Future<void> _loadPreview(int epoch) async {
    final hasMusic = _hasMusic;
    final previous = _engine;
    final candidate = previous.newSession();
    final activity = _store.lastActivityMs;
    try {
      final items = await _batch(
        10,
        refresh: _store.queue.isNotEmpty,
        engine: candidate,
      );
      if (!_valid(epoch) ||
          hasMusic != _hasMusic ||
          previous != _engine ||
          activity != _store.lastActivityMs ||
          (_owns(_player) && (_player.isPlaying || _player.isLoading))) {
        return;
      }
      _engine = candidate;
      _store.replacePreview(items, nowMs);
      _status = '';
      state = _snapshot();
      await _save();
    } on Object catch (error) {
      if (_valid(epoch) &&
          hasMusic == _hasMusic &&
          activity == _store.lastActivityMs) {
        _store.failedAtMs = nowMs;
        _status = error is FmException ? error.message : '私人 FM 预加载失败';
        state = _snapshot();
        await _save();
      }
    } finally {
      if (_valid(epoch)) {
        _prefetching = null;
        if (hasMusic != _hasMusic) checkSession();
      }
    }
  }

  bool _owns(PlayerState p) =>
      p.queueSourceLabel == label &&
      p.hasActiveQueueIndex &&
      p.queue.any((i) => i.collectionId == _tag);

  FmState _snapshot() {
    final p = _player;
    final active = _owns(p) && (!_store.preview || p.isPlaying);
    return (
      track: active
          ? p.currentQueueItem
          : _store.queue.elementAtOrNull(_store.index),
      playing: active && p.isPlaying,
      busy: _busy,
      active: active,
      hasSession: active || (!_store.preview && _store.queue.isNotEmpty),
      boosted: active && _engine.isBoosted(p.currentQueueItem!),
      diagnostics:
          '收藏 $_favoriteCount · 队列 ${active ? p.queue.length : _store.queue.length}\n${_engine.diagnostics}\n请求 ${_source?.requests ?? 0} · 缓存命中 ${_source?.hits ?? 0}\n$_status'
              .trim(),
    );
  }

  Future<void> _save() async {
    try {
      await _store.save(_engine.toJson());
    } on Object {
      if (ref.mounted) {
        _status = '无法保存私人 FM 进度';
        state = _snapshot();
      }
    }
  }

  void _onPlayback(PlayerState? old, PlayerState next) {
    if (next.queueSourceLabel != label && old?.queueSourceLabel != label) {
      return;
    }
    final wasPlaying = old != null && _owns(old) && old.isPlaying;
    if (wasPlaying && (!_owns(next) || !next.isPlaying)) {
      _store.lastActivityMs = nowMs;
    }
    if (!_owns(next)) {
      if (old != null && _owns(old)) {
        if (!_store.preview && !_engine.blocked(old.currentQueueItem!)) {
          _store.capture(old);
        }
        unawaited(_save());
        state = _snapshot();
      }
      return;
    }
    if (_store.preview && !next.isPlaying) return;
    if (old?.queue != next.queue ||
        old?.currentQueueIndex != next.currentQueueIndex ||
        old?.isPlaying != next.isPlaying ||
        (old?.position.inSeconds ?? 0) ~/ 15 != next.position.inSeconds ~/ 15) {
      if (next.isPlaying) {
        _store.lastActivityMs = nowMs;
        _store.failedAtMs = null;
      }
      _store.capture(next);
      unawaited(_save());
      state = _snapshot();
    }
    if (next.isPlaying &&
        !next.isLoading &&
        !_busy &&
        next.queue.length - next.currentQueueIndex! <= 5 &&
        _lastRefill != next.currentQueueItem!.stableId) {
      _lastRefill = next.currentQueueItem!.stableId;
      final epoch = _epoch;
      scheduleMicrotask(() {
        if (_valid(epoch) &&
            _owns(_player) &&
            _player.isPlaying &&
            _lastRefill == _player.currentQueueItem?.stableId) {
          unawaited(_refill());
        }
      });
    }
  }

  void _onFavorites(FavoritesState? old, FavoritesState next) {
    final hasMusic = _musicIds(next).isNotEmpty;
    if (_hasMusic != hasMusic) {
      _hasMusic = hasMusic;
      _store.failedAtMs = null;
      if (_store.preview && !_owns(_player)) _store.queue = const [];
      state = _snapshot();
      if (!_owns(_player) && _store.queue.isEmpty && !_busy) {
        checkSession();
      }
    }
    if (old == null || !_owns(_player)) return;
    final item = _player.currentQueueItem!;
    final before = old.collectionsForItem(item).map((c) => c.id).toSet();
    if (next
        .collectionsForItem(item)
        .any((c) => !c.isSpoken && !before.contains(c.id))) {
      _engine.boost(item);
      state = _snapshot();
      unawaited(_save());
    }
  }

  bool _valid(int epoch) => ref.mounted && epoch == _epoch;

  bool Function(PlayableItem) _collectionFilter(FavoritesState favorites) {
    final videos = <String>{};
    final aids = <int>{};
    for (final membership in favorites.memberships) {
      final id = membership.itemId;
      final identity = favorites.identityFor(id);
      if (identity != null) {
        if (identity.bvid.isNotEmpty) videos.add(identity.bvid);
        if (identity.aid > 0) aids.add(identity.aid);
      } else if (id.startsWith('bvid:')) {
        videos.add(id.split(':')[1]);
      } else if (id.startsWith('aid:')) {
        final aid = int.tryParse(id.split(':')[1]);
        if (aid != null && aid > 0) aids.add(aid);
      }
    }
    return (item) => videos.contains(item.bvid) || aids.contains(item.aid);
  }

  Iterable<String> _musicIds(FavoritesState favorites) {
    final music = favorites.collections
        .where((c) => !c.isSpoken)
        .map((c) => c.id)
        .toSet();
    return favorites.memberships
        .where((m) => music.contains(m.collectionId))
        .map((m) => m.itemId);
  }

  Future<PlayableItem?> _chartSeed(bool Function(PlayableItem) accepts) async {
    final epoch = _epoch;
    final tracks = await ref.read(qqHotChartProvider.future);
    if (!_valid(epoch) || _hasMusic) return null;
    final matches = ref.read(chartMatchesProvider.notifier);
    for (final track in (tracks.toList()..shuffle()).take(3)) {
      final item = await matches.lookup(ChartSource.qq, track);
      if (!_valid(epoch) || _hasMusic) return null;
      if (item != null && accepts(item)) return item;
    }
    return null;
  }

  Future<List<PlayableItem>> _batch(
    int count, {
    bool refresh = false,
    FmEngine? engine,
  }) async {
    final epoch = _epoch;
    final favorites = ref.read(favoritesControllerProvider);
    final ids = _musicIds(favorites).toSet().toList()..shuffle();
    _favoriteCount = ids.length;
    final reader = ref.read(favoritesControllerProvider.notifier);
    final roots = <PlayableItem>[];
    for (final id in ids.take(160)) {
      final entry = await reader.readEntry(id);
      if (!_valid(epoch)) return [];
      if (entry != null) roots.add(entry.toPlayableItem());
    }
    if (ids.isNotEmpty && roots.isEmpty) throw const FmException('暂时无法读取收藏的歌曲');
    final source = ref.read(fmRepositoryProvider);
    _source = source;
    final items = await (engine ?? _engine).batch(
      favorites: roots,
      fallbackSeed: _chartSeed,
      isCollected: _collectionFilter(favorites),
      exclude: _owns(_player) && !_store.preview ? _player.queue : _store.queue,
      count: count,
      refresh: refresh,
      related: source.related,
    );
    if (!_valid(epoch)) return [];
    if (items.isEmpty) throw const FmException('暂时没有合适的推荐，请稍后再试');
    return items.map((i) => i.copyWith(collectionId: _tag)).toList();
  }

  Future<void> _run(
    Future<void> Function() action, {
    bool silent = false,
  }) async {
    if (_busy || !Hive.isBoxOpen(HiveBoxNames.prefs)) return;
    final epoch = _epoch;
    _busy = true;
    _status = '';
    state = _snapshot();
    try {
      await action();
    } on Object catch (e) {
      if (!_valid(epoch)) return;
      _status = e is FmException ? e.message : '私人 FM 暂时不可用，请稍后再试';
      if (!silent) ToastUtil.show(_status);
    } finally {
      if (_valid(epoch)) {
        _busy = false;
        state = _snapshot();
        unawaited(_save());
      }
    }
  }

  Future<void> start({bool refresh = false}) => _run(() async {
    final initial = _player;
    final epoch = _epoch;
    if (!refresh) await _ensurePreview();
    if (!_valid(epoch) ||
        _player.queue != initial.queue ||
        _player.currentQueueIndex != initial.currentQueueIndex ||
        _player.queueSourceLabel != initial.queueSourceLabel ||
        (_owns(_player) && _player.isPlaying && !initial.isPlaying)) {
      return;
    }
    final active = _owns(initial) && !_store.preview;
    final position = active ? initial.position : _store.position;
    final queue = active ? initial.queue : _store.queue;
    if (!refresh && queue.isEmpty && !_store.canRetry(nowMs)) return;
    final items = <PlayableItem>[];
    PlayableItem? saved;
    if (!refresh && queue.isNotEmpty) {
      final collected = _collectionFilter(
        ref.read(favoritesControllerProvider),
      );
      saved = active
          ? initial.currentQueueItem
          : _store.preview
          ? null
          : queue[_store.index];
      for (final item in queue) {
        if (!collected(item) && !_engine.blocked(item)) {
          items.add(item.copyWith(collectionId: _tag));
        }
      }
      if (active && items.length == queue.length) {
        if (!initial.isPlaying) await _controls.play();
        return;
      }
    }
    if (items.isEmpty) items.addAll(await _batch(10, refresh: refresh));
    if (!_valid(epoch) ||
        _player.queue != initial.queue ||
        _player.currentQueueIndex != initial.currentQueueIndex ||
        _player.queueSourceLabel != initial.queueSourceLabel) {
      return;
    }
    final index = items.indexWhere((i) => i.stableId == saved?.stableId);
    _lastRefill = null;
    _controls.setQueueMode(PlayerQueueMode.sequence);
    await _controls.setQueue(
      items,
      startIndex: index < 0 ? 0 : index,
      sourceLabel: label,
    );
    if (_valid(epoch) &&
        index >= 0 &&
        position > Duration.zero &&
        _owns(_player) &&
        _player.currentQueueItem?.stableId == saved?.stableId &&
        _player.isReady) {
      await _controls.seek(position);
    }
  });

  Future<void> _refill({bool prioritize = false}) => _run(() async {
    final initial = _player;
    if (!_owns(initial) || initial.isLoading) return;
    final epoch = _epoch;
    final items = await _batch(
      prioritize
          ? 3
          : 10 - (initial.queue.length - initial.currentQueueIndex! - 1),
    );
    if (!_valid(epoch) ||
        !_owns(_player) ||
        _player.queue != initial.queue ||
        _player.currentQueueIndex != initial.currentQueueIndex) {
      return;
    }
    await _controls.extendRadioQueue(items, prioritize: prioritize);
  }, silent: true);

  Future<void> more() async {
    if (!state.active || _busy || state.boosted) return;
    _engine.boost(_player.currentQueueItem!);
    await _refill(prioritize: true);
  }

  Future<void> dislike() => _run(() async {
    final p = _player;
    if (!_owns(p)) return;
    _engine.dislike(p.currentQueueItem!);
    if (p.queue.length == 1) _store.queue = const [];
    await _controls.removeQueueItemAt(p.currentQueueIndex!);
  });
}
