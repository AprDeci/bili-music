import 'dart:convert';

import 'package:bilimusic/core/net/bili_client.dart';
import 'package:bilimusic/feature/home/data/qq_hot_chart_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object> _chart(List<Object?> songs) => {
  'code': 0,
  'toplist': {
    'code': 0,
    'data': {'songInfoList': songs},
  },
};

const _song = {
  'mid': 'first',
  'title': '曲名',
  'singer': [
    {'name': ' 歌手甲 '},
    {'name': '歌手乙'},
    {'name': ''},
  ],
  'interval': 197,
  'album': {'mid': 'album123'},
};

class _Client implements BiliHttpClient {
  @override
  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    BiliRequestMode mode = BiliRequestMode.defaultCookie,
  }) async {
    expect(mode, BiliRequestMode.anonymous);
    expect(Uri.parse(path).host, 'u.y.qq.com');
    expect(options?.responseType, ResponseType.plain);
    final request = jsonDecode(queryParameters!['data'] as String);
    expect(request['toplist']['param']['topId'], 26);
    return Response<T>(
      requestOptions: RequestOptions(path: path),
      data: jsonEncode(_chart([_song])) as T,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('requests the public chart anonymously and converts duration', () async {
    final track = (await QqHotChartRepository(_Client()).fetch()).single;
    expect(track.id, 'first');
    expect(track.title, '曲名');
    expect(track.artist, '歌手甲 / 歌手乙');
    expect(track.durationMs, 197000);
    expect(
      track.coverUrl,
      'https://y.gtimg.cn/music/photo_new/T002R300x300M000album123.jpg',
    );
  });

  test('preserves chart order and skips unusable or duplicate rows', () {
    final tracks = QqHotChartRepository.parse(
      _chart([
        null,
        {..._song, 'mid': 'missing', 'interval': 0},
        {..._song, 'mid': 'noArtist', 'singer': []},
        _song,
        _song,
        {..._song, 'mid': 'second', 'album': null, 'interval': '100'},
      ]),
    );
    expect(tracks.map((t) => t.id), ['first', 'second']);
    expect(tracks.last.coverUrl, isEmpty);
    expect(tracks.last.durationMs, 100000);
  });

  test('errors and malformed or empty charts fail explicitly', () {
    for (final body in [
      null,
      _chart([]),
      {
        ..._chart([_song]),
        'code': 1,
      },
      {
        'code': 0,
        'toplist': {'code': 1},
      },
    ]) {
      expect(() => QqHotChartRepository.parse(body), throwsFormatException);
    }
  });
}
