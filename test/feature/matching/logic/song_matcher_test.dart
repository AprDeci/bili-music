import 'package:bilimusic/feature/matching/logic/song_matcher.dart';
import 'package:bilimusic/feature/search/domain/search_result_item.dart';
import 'package:flutter_test/flutter_test.dart';

SearchResultItem video({
  String name = '歌手《歌名》',
  int zone = 193,
  String duration = '3:00',
}) => SearchResultItem(
  aid: 1,
  bvid: 'BV1',
  typeId: zone,
  title: name,
  author: '歌手',
  coverUrl: '',
  duration: duration,
  playCountText: '',
  danmakuCountText: '',
  publishTimeText: '',
  tagText: '',
);

void main() {
  test('requires song and artist in title, allowed zone and duration within 20 seconds', () async {
    final first = video(duration: '3:20');
    final matcher = SongMatcher((query) async {
      expect(query, '歌名-歌手');
      return [
        video(name: '歌名'),
        video(name: '歌手'),
        for (final zone in [26, 29, 31, 201, 238]) video(zone: zone),
        video(duration: '--:--'),
        video(duration: '2:39'),
        video(duration: '3:21'),
        first,
      ];
    });
    expect(
      await matcher.match(title: '歌名', artist: '歌手', durationMs: 180000),
      same(first),
    );
  });

  test('closest duration wins and ties keep search order', () async {
    final best = video(duration: '2:59');
    final matcher = SongMatcher(
      (_) async => [video(duration: '3:15'), best, video(duration: '3:01')],
    );
    expect(
      await matcher.match(title: '歌名', artist: '歌手', durationMs: 180000),
      same(best),
    );
  });

  test(
    'more credited artists can outweigh a small duration difference',
    () async {
      final duet = video(name: '甲、乙《歌名》', duration: '3:02');
      final matcher = SongMatcher((_) async => [video(name: '甲《歌名》'), duet]);
      expect(
        await matcher.match(title: '歌名', artist: '甲 / 乙', durationMs: 180000),
        same(duet),
      );
    },
  );

  test(
    'accepts one of multiple artists ignoring case and whitespace',
    () async {
      final result = video(name: '【MV】AbC - The Song');
      final matcher = SongMatcher((_) async => [result]);
      expect(
        await matcher.match(
          title: 'the  song',
          artist: '其他 / ABC',
          durationMs: 180000,
        ),
        same(result),
      );
    },
  );

  test(
    'missing metadata skips search, no matching candidate returns null',
    () async {
      var calls = 0;
      final matcher = SongMatcher((_) async {
        calls++;
        return [video(name: '其他')];
      });
      expect(
        await matcher.match(title: '', artist: '歌手', durationMs: 180000),
        isNull,
      );
      expect(
        await matcher.match(title: '歌名', artist: ' ', durationMs: 180000),
        isNull,
      );
      expect(
        await matcher.match(title: '歌名', artist: '歌手', durationMs: 0),
        isNull,
      );
      expect(calls, 0);
      expect(
        await matcher.match(title: '歌名', artist: '歌手', durationMs: 180000),
        isNull,
      );
      expect(calls, 1);
    },
  );

  test('duration parsing retains supported formats', () {
    for (final duration in ['180', '180000', '03:00', '00:03:00']) {
      expect(SongMatcher.parseDurationMs(duration), 180000);
    }
    for (final duration in ['--:--', '2:60', 'invalid', '1:-1']) {
      expect(SongMatcher.parseDurationMs(duration), 0);
    }
  });
}
