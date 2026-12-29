import 'dart:async';
import 'dart:math';

import 'package:bilimusic/feature/fm/domain/fm_engine.dart';
import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:flutter_test/flutter_test.dart';

PlayableItem song(int id, [String? title]) => PlayableItem(
  aid: id,
  bvid: 'BV$id',
  title: title ?? '曲目$id',
  author: '歌手',
  coverUrl: '',
);

void main() {
  late FmEngine engine;
  late List<String> calls;
  final roots = List.generate(10, (i) => song(i + 1));
  Future<List<PlayableItem>> related(String id) async {
    calls.add(id);
    return List.generate(30, (i) => song(100 * calls.length + i));
  }

  setUp(() {
    engine = FmEngine(random: Random(42));
    calls = [];
  });

  test(
    'new sessions rotate five seeds but keep feedback and recent tracks',
    () async {
      engine.boost(song(44));
      engine.dislike(song(45));
      for (var i = 0; i < 7; i++) {
        engine = engine.newSession();
        final items = await engine.batch(
          favorites: roots.take(6).toList(),
          exclude: [],
          count: 10,
          refresh: true,
          related: (seed) async => [song(45), song(80), ...await related(seed)],
        );
        expect(items, isNot(contains(song(45))));
        expect(engine.isBoosted(song(44)), isTrue);
        expect(calls.last, isNot('BV44'));
        expect(calls.skip(max(0, i - 5)).toSet(), hasLength(min(i + 1, 6)));
        expect(
          items.every((song) => song.aid == 80 || song.aid >= 100 * (i + 1)),
          isTrue,
        );
      }
    },
  );

  test(
    'one fetch feeds multiple batches without repeats or favorites',
    () async {
      Future<List<PlayableItem>> next() => engine.batch(
        favorites: roots,
        exclude: [],
        count: 10,
        related: related,
      );
      final a = await next();
      final b = await next();
      expect(calls, hasLength(1));
      expect(a.where(roots.contains), isEmpty);
      expect(b.where(roots.contains), isEmpty);
      expect({...a, ...b}, hasLength(20));
      await engine.batch(
        favorites: roots,
        exclude: [],
        count: 10,
        related: related,
        refresh: true,
      );
      expect(calls.toSet(), hasLength(2));
      expect(calls.every((id) => roots.any((item) => item.bvid == id)), isTrue);
    },
  );

  test(
    'short batches never fall back to favorites, even from the pool',
    () async {
      final collected = {101};
      Future<List<PlayableItem>> next() => engine.batch(
        favorites: roots,
        exclude: [],
        count: 1,
        isCollected: (item) => collected.contains(item.aid),
        related: (_) async => [...roots, song(101), song(102), song(103)],
      );
      final first = await next();
      expect(first.single.aid, anyOf(102, 103));
      collected.addAll([102, 103]);
      expect(await next(), isEmpty);
      expect(
        await engine.batch(
          favorites: roots,
          exclude: [],
          count: 10,
          related: (_) async => [...roots, song(104)],
        ),
        [song(104)],
      );
    },
  );

  test('rejects noisy tracks, excluded content, duplicate titles and repeated videos', () async {
    final root = song(1, '歌手 - 晴天');
    final batch = await engine.batch(
      favorites: [root],
      exclude: [root, song(7)],
      count: 8,
      related: (_) async => [
        song(2, '【高清】歌手《晴天》'),
        song(3, '暗号，升18个调'),
        song(4, '枫，但只剩换气声'),
        song(5, '《七里香》'),
        song(6, '歌手 - 七里香'),
        song(7),
        song(5, '其他名字'),
      ],
    );
    expect(batch, [song(5, '《七里香》')]);
  });

  test(
    'grows from a child without revisiting its root or creating a fetch loop',
    () async {
      for (var i = 1; i <= 5; i++) {
        await engine.batch(
          favorites: [song(1)],
          exclude: [song(1)],
          count: 1,
          related: (id) async {
            calls.add(id);
            return [song(1), song(i + 1)];
          },
        );
      }
      expect(calls, ['BV1', 'BV2', 'BV3', 'BV4', 'BV5']);
    },
  );

  test('restores priorities, dislikes and previously offered songs', () async {
    final previous = await engine.batch(
      favorites: roots,
      exclude: [],
      count: 10,
      related: related,
    );
    engine.boost(song(31));
    engine.dislike(song(32));
    final restored = FmEngine()..restore(engine.toJson());
    expect(restored.isBoosted(song(31)), isTrue);
    expect(restored.blocked(song(32)), isTrue);
    final result = await restored.batch(
      favorites: roots,
      exclude: [],
      count: 1,
      related: (id) async {
        expect(id, 'BV31');
        return [...previous, song(32), song(33)];
      },
    );
    expect(result, [song(33)]);
  });

  test(
    'does not start a second expansion while the first request is pending',
    () async {
      final response = Completer<List<PlayableItem>>();
      Future<List<PlayableItem>> next() => engine.batch(
        favorites: roots,
        exclude: [],
        count: 1,
        related: (id) {
          calls.add(id);
          return response.future;
        },
      );
      final first = next();
      expect(await next(), isEmpty);
      response.complete([song(101)]);
      expect(await first, [song(101)]);
      expect(calls, hasLength(1));
    },
  );

  test(
    'serves remaining pool on failure and propagates failures when empty',
    () async {
      await engine.batch(
        favorites: roots,
        exclude: [],
        count: 1,
        related: (_) async => [song(100), song(101)],
      );
      Future<List<PlayableItem>> fail() => engine.batch(
        favorites: roots,
        exclude: [],
        count: 1,
        refresh: true,
        related: (_) async => throw StateError('cooldown'),
      );
      expect(await fail(), hasLength(1));
      await expectLater(fail(), throwsStateError);
    },
  );
}
