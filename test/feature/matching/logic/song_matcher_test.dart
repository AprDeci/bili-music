import 'package:bilimusic/feature/matching/logic/song_matcher.dart';
import 'package:bilimusic/feature/search/domain/search_result_item.dart';
import 'package:flutter_test/flutter_test.dart';

SearchResultItem video({
  String name = '歌手《歌名》',
  int zone = 193,
  String category = '',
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
  tagText: category,
);

void main() {
  test('searches for 恋人 and 李荣浩 as separate terms', () async {
    final recording = video(
      name: '李荣浩《恋人》百万豪装录音棚大声听',
      zone: 130,
      duration: '4:34',
    );
    final matcher = SongMatcher(
      (query) async => [video(name: '极速恋人'), if (query == '恋人 李荣浩') recording],
    );
    expect(
      await matcher.match(title: '恋人', artist: '李荣浩', durationMs: 276000),
      same(recording),
    );
  });

  test('requires song and artist in title, allowed zone and duration within 20 seconds', () async {
    final first = video(duration: '3:20');
    final matcher = SongMatcher((query) async {
      expect(query, '歌名 歌手');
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

  test('filters covers before scoring even outside the cover zone', () async {
    final original = video(duration: '3:05');
    final matcher = SongMatcher(
      (_) async => [
        for (final marker in [
          '翻唱',
          'AI 翻 唱',
          'CoVeR by 甲',
          'covered by 乙',
          '歌ってみた',
        ])
          video(name: '歌手《歌名》【$marker】'),
        video(category: '翻唱'),
        original,
      ],
    );
    expect(
      await matcher.match(title: '歌名', artist: '歌手', durationMs: 180000),
      same(original),
    );
  });

  test('does not fall back to a cover when no original matches', () async {
    final matcher = SongMatcher((_) async => [video(name: '《歌名》(cover.歌手)')]);
    expect(
      await matcher.match(title: '歌名', artist: '歌手', durationMs: 180000),
      isNull,
    );
  });

  test(
    'preserves song names containing cover but rejects additional markers',
    () async {
      for (final title in ['Undercover', 'Cover Me', '翻唱者']) {
        final original = video(name: '歌手《$title》', duration: '3:01');
        final matcher = SongMatcher(
          (_) async => [video(name: '歌手《$title》翻唱'), original],
        );
        expect(
          await matcher.match(title: title, artist: '歌手', durationMs: 180000),
          same(original),
        );
      }
    },
  );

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
