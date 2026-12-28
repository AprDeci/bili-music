import 'package:bilimusic/feature/home/data/netease_hot_chart_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const song = {
    'id': 42,
    'name': ' 歌名 ',
    'duration': 188823,
    'artists': [
      {'name': '甲'},
      {'name': '乙'},
      {'name': '甲'},
    ],
    'album': {'picUrl': 'http://p2.music.126.net/art.jpg'},
  };
  Object payload(List<Object?> tracks) => {
    'code': 200,
    'result': {'tracks': tracks},
  };

  test('keeps ranking order, artist credits and millisecond duration', () {
    final tracks = NeteaseHotChartRepository.parse(
      payload([
        null,
        {...song, 'artists': []},
        {...song, 'duration': 0},
        song,
        song,
        {...song, 'id': 43, 'album': null},
      ]),
    );
    expect(tracks.map((t) => t.id), ['42', '43']);
    expect(tracks.first.title, '歌名');
    expect(tracks.first.artist, '甲 / 乙');
    expect(tracks.first.durationMs, 188823);
    expect(
      tracks.first.coverUrl,
      'https://p2.music.126.net/art.jpg?param=300y300',
    );
    expect(tracks.last.coverUrl, isEmpty);
  });
  test('rejects errors and empty or malformed lists', () {
    for (final data in [
      null,
      {'code': 403},
      payload([]),
      payload([{}]),
    ]) {
      expect(
        () => NeteaseHotChartRepository.parse(data),
        throwsFormatException,
      );
    }
  });
}
