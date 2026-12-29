import 'dart:math';

import 'package:bilimusic/common/domain/collection_kind.dart';
import 'package:bilimusic/feature/daily/domain/daily_engine.dart';
import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:flutter_test/flutter_test.dart';

PlayableItem song(int id, [String? title]) => PlayableItem(
  aid: id,
  bvid: 'BV$id',
  cid: id,
  title: title ?? '歌曲$id',
  author: 'UP',
  coverUrl: '',
);

List<PlayableItem> select(
  Map<String, List<PlayableItem>> pools, {
  Set<String> excluded = const {},
  Set<String> negative = const {},
  Set<String> recent = const {},
  Set<String> fmRecent = const {},
  int seed = 42,
}) => DailyEngine(random: Random(seed)).select(
  pools: pools,
  excluded: excluded,
  recent: recent,
  negative: negative,
  fmRecent: fmRecent,
);

void main() {
  test('seed counts scale with the library and cold start uses five', () {
    expect(
      [
        0,
        1,
        5,
        6,
        10,
        11,
        30,
        31,
        50,
        51,
        100,
        101,
        300,
        301,
        9000,
      ].map(DailyEngine.seedCount),
      [5, 1, 5, 5, 5, 6, 6, 8, 8, 10, 10, 12, 12, 15, 15],
    );
  });

  test('round robin interleaves sources and reallocates short pools', () {
    final pools = {
      for (final (i, length) in [15, 12, 2, 10, 4].indexed)
        'seed$i': List.generate(length, (j) => song(100 * i + j + 1)),
    };
    final ids = select(pools).map((s) => s.aid ~/ 100).toList();
    expect(ids, hasLength(30));
    expect(ids.take(5).toSet(), hasLength(5));
    expect(ids.skip(5).take(5), ids.take(5));
    expect(
      [for (var i = 0; i < 5; i++) ids.where((id) => id == i).length],
      [8, 8, 2, 8, 4],
    );
  });

  test(
    'rejects seeds, collected, disliked, noisy, spoken and duplicate tracks',
    () {
      final result = select(
        {
          'BV1': [
            song(1),
            song(2),
            song(3),
            song(4),
            song(5),
            song(6),
            song(7),
            song(8, '合集'),
            song(9, '串烧'),
            song(10, '翻唱'),
            song(11, 'Cover by AB'),
            song(12, '鬼畜'),
            song(13).copyWith(kind: CollectionKind.spoken),
            song(14, '《晴天》'),
            song(15, '歌手 - 晴天'),
            song(14, '其他标题'),
            song(16, '【高清】歌手《七里香》'),
            song(17),
          ],
          'BV17': [],
        },
        excluded: {'BV2', 'bvid:BV3', song(4).stableId, 'aid:5', 'song:歌曲6'},
        negative: {'BV7', 'song:七里香'},
      );
      expect(result, [song(14, '《晴天》')]);
      expect(select({}), isEmpty);
    },
  );

  test('multiple videos in one source only count as one vote', () {
    for (var seed = 0; seed < 12; seed++) {
      final result = select({
        'A': [song(1, '歌手 - 晴天'), song(2, '《晴天》'), song(3, '《晴天》'), song(4)],
        'B': [song(5), song(6, '歌手 - 歌曲4')],
      }, seed: seed);
      expect(result.first, song(4));
      expect(result, hasLength(3));
    }
  });

  test('three and four hits share the same capped bonus', () {
    final winners = <int>{};
    for (var seed = 0; seed < 32; seed++) {
      final result = select({
        for (var i = 0; i < 4; i++) 'pool$i': [if (i < 3) song(1), song(2)],
      }, seed: seed);
      winners.add(result.first.aid);
    }
    expect(winners, {1, 2});
  });

  test(
    'history is deferred across pools and FM history loses ranking priority',
    () {
      final pools = {
        'A': [song(1), song(2), song(3)],
        'B': [song(1), song(4)],
        'C': [song(1), song(5)],
        'D': [song(6)],
      };
      final result = select(
        pools,
        recent: {'song:歌曲6', 'BV2'},
        fmRecent: {'BV1'},
      );
      expect(result.take(3).toSet(), {song(3), song(4), song(5)});
      expect(result[3], song(1));
      expect(result.skip(4).toSet(), {song(2), song(6)});
      pools['E'] = List.generate(30, (i) => song(100 + i));
      expect(select(pools, recent: {'BV6'}), isNot(contains(song(6))));
    },
  );

  test('artist cap is soft and uploader alone never establishes an artist', () {
    final tracks = List.generate(35, (i) => song(i + 1, '甲 - 曲$i'));
    final others = List.generate(35, (i) => song(i + 100));
    final result = select({'A': tracks, 'B': others});
    expect(result.where(tracks.contains), hasLength(3));
    expect(result.where(others.contains), hasLength(27));
    expect(select({'A': tracks}), hasLength(30));
  });
}
