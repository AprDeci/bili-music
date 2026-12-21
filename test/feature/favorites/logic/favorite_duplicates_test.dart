import 'package:bilimusic/feature/favorites/domain/favorite_entry.dart';
import 'package:bilimusic/feature/favorites/logic/favorite_duplicates.dart';
import 'package:bilimusic/feature/metadata/domain/metadata.dart';
import 'package:flutter_test/flutter_test.dart';

FavoriteEntry entry(
  int id, {
  String title = '晴天',
  String? duration = '04:29',
}) => FavoriteEntry(
  itemId: '$id',
  aid: id,
  bvid: 'BV$id',
  title: title,
  author: 'UP$id',
  coverUrl: '',
  durationText: duration,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

void main() {
  final a = entry(1);
  final b = entry(2);
  const song = Metadata(stableId: '1', title: '晴天', artist: '歌手 A');
  final cache = {
    a.contentId: song,
    b.contentId: song.copyWith(artist: ' 歌手  ａ '),
  };

  test('same video and part, but not distinct parts or conflicting cids', () {
    final other = a.copyWith(itemId: 'other', cid: 2, page: 1);
    expect(findDuplicates([a, other], cache).single.label, '完全重复');
    expect(findDuplicates([a.copyWith(cid: 1), other], cache), isEmpty);
    final part = other.copyWith(page: 2);
    expect(
      findDuplicates([a, part], {...cache, part.contentId: song}),
      isEmpty,
    );
  });

  test('matched songs require known durations within five seconds for high confidence', () {
    final other = entry(2, title: '完全不同的视频标题', duration: '04:34');
    final group = findDuplicates([a, other], cache).single;
    expect(group.title, '晴天');
    expect(group.entries, [a, other]);
    expect(group.label, '高度重复');
    for (final duration in ['04:35', '--:--', null]) {
      expect(
        findDuplicates([a, entry(2, duration: duration)], cache).single.label,
        '疑似重复',
      );
    }
  });

  test('different artists, versions and compilations stay separate despite cached title', () {
    expect(
      findDuplicates(
        [a, b],
        {...cache, b.contentId: song.copyWith(artist: '歌手 B')},
      ),
      isEmpty,
    );
    for (final version in ['Live', '翻唱', 'Remix', '伴奏', '演唱会', '合集']) {
      expect(
        findDuplicates([a, entry(2, title: '晴天（$version）')], cache),
        isEmpty,
      );
    }
    expect(
      findDuplicates([a, b.copyWith(pageTitle: '晴天 降调版')], cache),
      isEmpty,
    );
  });

  test('unmatched titles only form low-confidence groups after cleaning', () {
    expect(
      findDuplicates([a, entry(2, title: '【高音质】晴天 官方ＭＶ')], {}).single.label,
      '可能重复',
    );
    expect(
      findDuplicates([entry(1, title: ''), entry(2, title: '')], {}),
      isEmpty,
    );
  });
}
