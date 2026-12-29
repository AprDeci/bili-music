import 'dart:async';
import 'dart:io';

import 'package:bilimusic/core/bili/session/bili_session.dart';
import 'package:bilimusic/core/bili/session/bili_session_controller.dart';
import 'package:bilimusic/feature/daily/logic/daily_controller.dart';
import 'package:bilimusic/feature/favorites/domain/favorite_collection.dart';
import 'package:bilimusic/feature/favorites/domain/favorite_entry.dart';
import 'package:bilimusic/feature/favorites/domain/favorite_membership.dart';
import 'package:bilimusic/feature/favorites/domain/favorites_state.dart';
import 'package:bilimusic/feature/favorites/logic/favorites_controller.dart';
import 'package:bilimusic/feature/fm/data/fm_session_store.dart';
import 'package:bilimusic/feature/home/domain/chart_track.dart';
import 'package:bilimusic/feature/home/logic/chart_selection.dart';
import 'package:bilimusic/feature/home/logic/qq_hot_chart.dart';
import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

PlayableItem song(int i) => PlayableItem(
  aid: i,
  bvid: 'BV$i',
  title: '歌曲$i',
  author: 'UP',
  coverUrl: '',
);

class _Account extends BiliSessionController {
  @override
  BiliSession? build() => null;
  void switchUser() => state = const BiliSession(
    sessData: '',
    biliJct: '',
    dedeUserId: '42',
    refreshToken: '',
    cookie: '',
  );
}

class _Library extends FavoritesController {
  int count = 10;
  @override
  FavoritesState build() => FavoritesState(
    collections: [FavoriteCollection.liked()],
    memberships: [
      for (int i = 1; i <= count; i++)
        FavoriteMembership.create(
          collectionId: 'liked',
          itemId: song(i).stableId,
        ),
    ],
  );
  @override
  Future<FavoriteEntry?> readEntry(String itemId) async =>
      FavoriteEntry.fromPlayableItem(song(int.parse(itemId.split('BV').last)));
}

class _Chart extends ChartMatches {
  @override
  Future<PlayableItem?> resolve(ChartTrack track) async =>
      song(500 + int.parse(track.id));
}

class _Daily extends DailyController {
  _Daily(this.clock);
  final DateTime Function() clock;
  @override
  DateTime get now => clock();
}

void main() {
  late ProviderContainer container;
  late Directory dir;
  late DateTime time;
  late _Library library;
  late _Account account;
  final requests = <String>[];
  Completer<void>? gate;
  int batchSize = 40;
  bool failed = false;
  DailyState current() => container.read(dailyControllerProvider);
  void check() => container.read(dailyControllerProvider.notifier).checkDay();
  Future<void> finish() async {
    await Future<void>.delayed(Duration.zero);
    if (!current().busy) return;
    final done = Completer<void>();
    final sub = container.listen(dailyControllerProvider, (_, value) {
      if (!value.busy && !done.isCompleted) done.complete();
    });
    await done.future.timeout(const Duration(seconds: 3));
    sub.close();
  }

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('daily-');
    Hive.init(dir.path);
    await Hive.openBox<String>('prefs');
    requests.clear();
    gate = null;
    failed = false;
    batchSize = 40;
    time = DateTime(2026, 12, 31, 23, 59);
    library = _Library();
    account = _Account();
    container = ProviderContainer(
      overrides: [
        biliSessionControllerProvider.overrideWith(() => account),
        favoritesControllerProvider.overrideWith(() => library),
        dailyControllerProvider.overrideWith(() => _Daily(() => time)),
        dailyLookupProvider.overrideWithValue((bvid) async {
          requests.add(bvid);
          final id = requests.length;
          await gate?.future;
          if (failed) throw StateError('offline');
          return List.generate(batchSize, (index) => song(1000 * id + index));
        }),
        chartMatchesProvider.overrideWith(_Chart.new),
        qqHotChartProvider.overrideWith(
          (ref) async => List.generate(
            15,
            (i) => ChartTrack(
              id: '$i',
              title: '歌曲$i',
              artist: '歌手',
              coverUrl: '',
              durationMs: 100000,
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
  test('collects all seeds, publishes once, restores the order and rotates tomorrow', () async {
    gate = Completer<void>();
    check();
    check();
    await Future<void>.delayed(Duration.zero);
    expect(current().busy, isTrue);
    expect(current().tracks, isEmpty);
    gate!.complete();
    await finish();
    final first = current().tracks.map((i) => i.bvid).toList();
    expect(first, hasLength(30));
    expect(requests, hasLength(5));
    container.invalidate(dailyControllerProvider);
    check();
    await finish();
    expect(current().tracks.map((i) => i.bvid), first);
    expect(requests, hasLength(5));
    time = DateTime(2027);
    check();
    await finish();
    expect(current().date, time);
    expect(requests.toSet(), hasLength(10));
    expect(
      current().tracks.map((i) => i.bvid).toSet().intersection(first.toSet()),
      isEmpty,
    );
  });
  test('keeps the last complete list through insufficient results and network failures', () async {
    check();
    await finish();
    final before = current();
    time = DateTime(2027);
    batchSize = 2;
    check();
    await finish();
    expect(current().error, isNotNull);
    expect(current().tracks, before.tracks);
    expect(current().date, before.date);
    final count = requests.length;
    check();
    await finish();
    expect(requests.length, count);
    time = time.add(const Duration(minutes: 5));
    failed = true;
    check();
    await finish();
    expect(requests.length, count + 1);
    expect(current().tracks, before.tracks);
  });
  test(
    'uses chart seeds only when needed and honors FM negative feedback',
    () async {
      library.count = 1;
      batchSize = 10;
      await FmSessionStore(Hive.box<String>('prefs'), '').save({
        'negative': ['BV1000'],
      });
      check();
      await finish();
      expect(requests.first, 'BV1');
      expect(requests, hasLength(4));
      expect(current().tracks, hasLength(30));
      expect(current().tracks.map((i) => i.bvid), isNot(contains('BV1000')));
    },
  );
  test('empty library collects five different chart seeds', () async {
    library.count = 0;
    check();
    await finish();
    expect(requests.toSet(), hasLength(5));
    expect(current().tracks, hasLength(30));
  });
  test('an account switch supersedes pending work', () async {
    gate = Completer<void>();
    check();
    await Future<void>.delayed(Duration.zero);
    account.switchUser();
    check();
    await Future<void>.delayed(Duration.zero);
    gate!.complete();
    await finish();
    expect(requests, hasLength(6));
    expect(current().tracks.every((t) => t.aid >= 2000), isTrue);
    expect(Hive.box<String>('prefs').get('daily.v1.'), isNull);
    expect(Hive.box<String>('prefs').get('daily.v1.42'), isNotNull);
  });
}
