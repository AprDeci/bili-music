import 'dart:async';
import 'dart:io';

import 'package:bilimusic/common/domain/collection_kind.dart';
import 'package:bilimusic/core/bili/session/bili_session.dart';
import 'package:bilimusic/core/bili/session/bili_session_controller.dart';
import 'package:bilimusic/feature/favorites/domain/favorite_collection.dart';
import 'package:bilimusic/feature/favorites/domain/favorite_entry.dart';
import 'package:bilimusic/feature/favorites/domain/favorite_membership.dart';
import 'package:bilimusic/feature/favorites/domain/favorites_state.dart';
import 'package:bilimusic/feature/favorites/logic/favorites_controller.dart';
import 'package:bilimusic/feature/fm/data/fm_repository.dart';
import 'package:bilimusic/feature/fm/logic/fm_controller.dart';
import 'package:bilimusic/feature/home/domain/chart_track.dart';
import 'package:bilimusic/feature/home/logic/chart_selection.dart';
import 'package:bilimusic/feature/home/logic/qq_hot_chart.dart';
import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:bilimusic/feature/player/domain/player_state.dart';
import 'package:bilimusic/feature/player/logic/player_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

PlayableItem song(int n) => PlayableItem(
  aid: n,
  bvid: 'BV$n',
  title: '曲目$n',
  author: 'UP',
  coverUrl: '',
);

class _Account extends BiliSessionController {
  @override
  BiliSession? build() => null;
}

class _Favorites extends FavoritesController {
  final reads = <String>[];
  void clearMusic() => state = state.copyWith(memberships: []);
  void addSpoken(PlayableItem item) {
    state = state.copyWith(
      collections: [
        ...state.collections,
        FavoriteCollection.liked().copyWith(
          id: 'spoken',
          kind: CollectionKind.spoken,
        ),
      ],
      memberships: [
        ...state.memberships,
        FavoriteMembership.create(
          collectionId: 'spoken',
          itemId: item.stableId,
        ),
      ],
    );
  }

  @override
  FavoritesState build() => FavoritesState(
    collections: [FavoriteCollection.liked()],
    memberships: [
      FavoriteMembership.create(
        collectionId: 'liked',
        itemId: song(1).stableId,
      ),
    ],
  );
  @override
  Future<FavoriteEntry?> readEntry(String itemId) async {
    reads.add(itemId);
    return FavoriteEntry.fromPlayableItem(song(1));
  }

  void add(PlayableItem item) {
    state = state.copyWith(
      entries: [FavoriteEntry.fromPlayableItem(item)],
      memberships: [
        ...state.memberships,
        FavoriteMembership.create(collectionId: 'liked', itemId: item.stableId),
      ],
    );
  }
}

class _Matches extends ChartMatches {
  int calls = 0;
  int misses = 0;
  @override
  Future<PlayableItem?> resolve(ChartTrack track) async =>
      ++calls <= misses ? null : song(42);
}

class _TimedFm extends FmController {
  _TimedFm(this.clock);
  final int Function() clock;
  @override
  int get nowMs => clock();
}

class _Radio implements FmRepository {
  bool offline = false;
  final seeds = <String>[];
  final started = Completer<void>();
  Completer<void>? gate;
  @override
  int requests = 0;
  @override
  int hits = 0;
  @override
  Future<void> clearCache() async {}
  @override
  Future<List<PlayableItem>> related(String bvid) async {
    seeds.add(bvid);
    requests++;
    if (!started.isCompleted) started.complete();
    await gate?.future;
    if (offline) throw const FmException('offline');
    return List.generate(30, (i) => song(100 * requests + i));
  }
}

class _Player extends PlayerController {
  void playing(bool value) => state = state.copyWith(isPlaying: value);

  @override
  Future<void> play() async => playing(true);

  @override
  PlayerState build() => const PlayerState();
  @override
  Future<void> setQueue(
    List<PlayableItem> items, {
    int startIndex = 0,
    String? sourceLabel,
    bool autoplay = true,
  }) async {
    state = PlayerState(
      queue: items,
      currentItem: items[startIndex],
      currentQueueIndex: startIndex,
      queueSourceLabel: sourceLabel,
      isReady: true,
      isPlaying: autoplay,
    );
  }

  @override
  Future<void> seek(Duration position) async {
    state = state.copyWith(position: position);
  }

  @override
  Future<void> removeQueueItemAt(int index) async {
    final items = state.queue.toList()..removeAt(index);
    await setQueue(items, sourceLabel: state.queueSourceLabel);
  }

  @override
  Future<void> extendRadioQueue(
    List<PlayableItem> items, {
    bool prioritize = false,
  }) async {
    state = state.copyWith(queue: [...state.queue, ...items]);
  }
}

void main() {
  late Directory dir;
  late ProviderContainer container;
  late _Radio radio;
  late _Player player;
  late _Favorites favorites;
  late _Matches matches;
  int minutes = 0;
  Future<void> settle() => Future<void>.delayed(Duration.zero);
  FmController initFm() => container.read(fmControllerProvider.notifier);
  setUp(() async {
    minutes = 0;
    dir = await Directory.systemTemp.createTemp('fm-controller-');
    Hive.init(dir.path);
    await Hive.openBox<String>('prefs');
    radio = _Radio();
    player = _Player();
    favorites = _Favorites();
    matches = _Matches();
    container = ProviderContainer(
      overrides: [
        fmControllerProvider.overrideWith(
          () => _TimedFm(() => Duration(minutes: minutes).inMilliseconds),
        ),
        biliSessionControllerProvider.overrideWith(_Account.new),
        playerControllerProvider.overrideWith(() => player),
        favoritesControllerProvider.overrideWith(() => favorites),
        fmRepositoryProvider.overrideWithValue(radio),
        chartMatchesProvider.overrideWith(() => matches),
        qqHotChartProvider.overrideWith(
          (ref) async => List.generate(
            5,
            (i) => ChartTrack(
              id: '$i',
              title: '歌曲$i',
              artist: '歌手',
              coverUrl: '',
              durationMs: 180000,
            ),
          ),
        ),
      ],
    );
  });
  tearDown(() async {
    container.dispose();
    await Hive.close();
    await dir.delete(recursive: true);
  });
  test(
    'preview survives restart without extending its 30 minute lifetime',
    () async {
      initFm();
      await settle();
      final first = container.read(fmControllerProvider).track!;
      minutes = 29;
      container.invalidate(fmControllerProvider);
      initFm().checkSession();
      await settle();
      expect(container.read(fmControllerProvider).track?.bvid, first.bvid);
      expect(radio.requests, 1);
      minutes = 30;
      container.invalidate(fmControllerProvider);
      final fm = initFm();
      fm.checkSession();
      await fm.start();
      expect(radio.requests, 2);
      expect(
        container.read(playerControllerProvider).currentItem!.aid,
        greaterThanOrEqualTo(200),
      );
    },
  );

  test(
    'continuous playback never expires and pause starts a fresh window',
    () async {
      final fm = initFm();
      await fm.start();
      final old = container.read(playerControllerProvider).queue;
      minutes = 120;
      fm.checkSession();
      await settle();
      player.playing(false);
      minutes = 149;
      fm.checkSession();
      await settle();
      expect(radio.requests, 1);
      minutes = 150;
      fm.checkSession();
      await settle();
      expect(radio.requests, 2);
      expect(container.read(playerControllerProvider).queue, old);
      final preview = container.read(fmControllerProvider).track!;
      expect(preview.aid, greaterThanOrEqualTo(200));
      await fm.start();
      expect(container.read(playerControllerProvider).currentItem, preview);
      expect(container.read(playerControllerProvider).position, Duration.zero);
    },
  );

  test(
    'failed refresh retains progress and backs off across restart',
    () async {
      final fm = initFm();
      await fm.start();
      await player.seek(const Duration(seconds: 42));
      final first = container.read(playerControllerProvider).currentItem;
      await player.setQueue([song(9)], sourceLabel: '普通');
      minutes = 30;
      radio.offline = true;
      fm.checkSession();
      await settle();
      expect(radio.requests, 2);
      minutes = 34;
      container.invalidate(fmControllerProvider);
      await initFm().start();
      expect(radio.requests, 2);
      expect(container.read(playerControllerProvider).currentItem, first);
      expect(
        container.read(playerControllerProvider).position,
        const Duration(seconds: 42),
      );
    },
  );

  test('resuming paused playback supersedes an in-flight refresh', () async {
    final fm = initFm();
    await fm.start();
    final first = container.read(playerControllerProvider).currentItem;
    player.playing(false);
    minutes = 31;
    radio.gate = Completer<void>();
    fm.checkSession();
    await settle();
    expect(radio.requests, 2);
    player.playing(true);
    radio.gate!.complete();
    await settle();
    expect(container.read(fmControllerProvider).track, first);
    expect(container.read(fmControllerProvider).playing, isTrue);
  });

  test(
    'preview leaves normal playback alone and starts the displayed song',
    () async {
      final fm = initFm();
      await player.setQueue([song(9)], sourceLabel: '普通');
      await Future<void>.delayed(Duration.zero);
      final preview = container.read(fmControllerProvider);
      expect(preview.track, isNotNull);
      expect(preview.hasSession, isFalse);
      expect(preview.busy, isFalse);
      expect(matches.calls, 0);
      expect(container.read(playerControllerProvider).currentItem, song(9));
      await fm.start();
      expect(
        container.read(playerControllerProvider).currentItem,
        preview.track,
      );
      expect(radio.requests, 1);
    },
  );
  test('empty music library previews related songs from QQ without changing the selected chart', () async {
    container.read(favoritesControllerProvider);
    favorites.clearMusic();
    favorites.addSpoken(song(2));
    matches.misses = 1;
    container.read(chartSelectionProvider.notifier).select(ChartSource.netease);
    final fm = initFm();
    await Future<void>.delayed(Duration.zero);
    final preview = container.read(fmControllerProvider).track;
    expect(preview, isNotNull);
    expect(matches.calls, 2);
    expect(radio.seeds, ['BV42']);
    expect(container.read(chartSelectionProvider), ChartSource.netease);
    expect(container.read(chartMatchesProvider), isNull);
    expect(favorites.reads, isEmpty);
    await fm.start();
    expect(container.read(playerControllerProvider).currentItem, preview);
    expect(radio.requests, 1);
  });
  test(
    'limits unmatched chart attempts and switches to the first favorite',
    () async {
      container.read(favoritesControllerProvider);
      favorites.clearMusic();
      matches.misses = 5;
      initFm();
      await Future<void>.delayed(Duration.zero);
      expect(matches.calls, 3);
      expect(container.read(fmControllerProvider).track, isNull);
      expect(radio.requests, 0);
      expect(favorites.reads, isEmpty);
      favorites.add(song(1));
      await Future<void>.delayed(Duration.zero);
      expect(radio.seeds, ['BV1']);
      expect(container.read(fmControllerProvider).track, isNotNull);
      expect(radio.requests, 1);
    },
  );
  test('a first favorite supersedes an in-flight chart preview', () async {
    container.read(favoritesControllerProvider);
    favorites.clearMusic();
    radio.gate = Completer<void>();
    initFm();
    await radio.started.future;
    favorites.add(song(1));
    radio.gate!.complete();
    await Future<void>.delayed(Duration.zero);
    expect(radio.seeds, ['BV42', 'BV1']);
    expect(
      container.read(fmControllerProvider).track!.aid,
      greaterThanOrEqualTo(200),
    );
  });
  test(
    'repeated taps coalesce and late responses cannot replace another queue',
    () async {
      radio.gate = Completer<void>();
      final fm = initFm();
      await radio.started.future;
      final pending = fm.start();
      await fm.start(refresh: true);
      await player.setQueue([song(9)], sourceLabel: '普通');
      radio.gate!.complete();
      await pending;
      expect(radio.requests, 1);
      expect(container.read(playerControllerProvider).currentItem, song(9));
      expect(container.read(fmControllerProvider).active, isFalse);
    },
  );
  test(
    'switching away and rebuilding restores FM without another request',
    () async {
      final fm = initFm();
      await fm.start();
      final queue = container.read(playerControllerProvider).queue;
      expect(queue, hasLength(10));
      await player.seek(const Duration(seconds: 34));
      expect(container.read(fmControllerProvider).playing, isTrue);
      expect(container.read(fmControllerProvider).track, queue.first);
      await player.setQueue([song(9)], sourceLabel: '普通');
      expect(container.read(fmControllerProvider).playing, isFalse);
      expect(container.read(fmControllerProvider).track, queue.first);
      container.invalidate(fmControllerProvider);
      expect(
        container.read(fmControllerProvider).track?.bvid,
        queue.first.bvid,
      );
      await container.read(fmControllerProvider.notifier).start();
      expect(container.read(playerControllerProvider).queue, queue);
      expect(
        container.read(playerControllerProvider).position,
        const Duration(seconds: 34),
      );
      expect(radio.requests, 1);
    },
  );
  test(
    'spoken folders are not read for seeds or offered as recommendations',
    () async {
      final fm = initFm();
      favorites.addSpoken(song(100));
      await fm.start();
      expect(favorites.reads, [song(1).stableId]);
      final queue = container.read(playerControllerProvider).queue;
      expect(queue, hasLength(10));
      expect(queue.map((item) => item.aid), isNot(contains(100)));
    },
  );
  test(
    'resume removes newly collected videos without another request',
    () async {
      final fm = initFm();
      await fm.start();
      final queue = container.read(playerControllerProvider).queue;
      await player.setQueue([song(9)], sourceLabel: '普通');
      favorites.add(queue.last);
      await fm.start();
      expect(
        container.read(playerControllerProvider).queue,
        queue.sublist(0, 9),
      );
      expect(radio.requests, 1);
    },
  );
  test('refills from the pool only when playback nears the end', () async {
    final fm = initFm();
    await fm.start();
    final initial = container.read(playerControllerProvider);
    await player.setQueue(
      initial.queue,
      startIndex: 5,
      sourceLabel: initial.queueSourceLabel,
    );
    await Future<void>.delayed(Duration.zero);
    expect(container.read(playerControllerProvider).queue, hasLength(16));
    expect(container.read(fmControllerProvider).track, initial.queue[5]);
    expect(radio.requests, 1);
  });
  test('more prioritizes once without restarting the song', () async {
    final fm = initFm();
    await fm.start();
    final item = container.read(playerControllerProvider).currentItem;
    await fm.more();
    await fm.more();
    expect(radio.requests, 2);
    expect(container.read(playerControllerProvider).currentItem, item);
    expect(container.read(fmControllerProvider).boosted, isTrue);
  });
  test(
    'favorite feedback boosts current track and dislike removes it',
    () async {
      final fm = initFm();
      await fm.start();
      final item = container.read(playerControllerProvider).currentItem!;
      favorites.add(item);
      expect(container.read(fmControllerProvider).boosted, isTrue);
      await fm.dislike();
      expect(
        container.read(playerControllerProvider).queue,
        isNot(contains(item)),
      );
      expect(container.read(fmControllerProvider).boosted, isFalse);
    },
  );
}
