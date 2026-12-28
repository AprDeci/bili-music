import 'dart:convert';

import 'package:bilimusic/core/net/bili_client.dart';
import 'package:bilimusic/feature/home/domain/qq_chart_track.dart';
import 'package:dio/dio.dart';

class QqHotChartRepository {
  const QqHotChartRepository(this._client);

  final BiliHttpClient _client;

  Future<List<QqChartTrack>> fetch() async {
    final response = await _client.get<String>(
      'https://u.y.qq.com/cgi-bin/musicu.fcg',
      mode: BiliRequestMode.anonymous,
      options: Options(responseType: ResponseType.plain),
      queryParameters: {
        'data': jsonEncode({
          'comm': {'ct': 24, 'cv': 0, 'format': 'json'},
          'toplist': {
            'module': 'musicToplist.ToplistInfoServer',
            'method': 'GetDetail',
            'param': {'topId': 26, 'offset': 0, 'num': 100},
          },
        }),
      },
    );
    return parse(jsonDecode(response.data ?? ''));
  }

  static List<QqChartTrack> parse(Object? payload) {
    if (payload case {
      'code': 0,
      'toplist': {'code': 0, 'data': {'songInfoList': List songs}},
    }) {
      final ids = <String>{};
      final tracks = <QqChartTrack>[];
      for (final song in songs) {
        if (song is! Map<String, dynamic>) continue;
        final id = _text(song['mid']);
        final title = _text(song['title']);
        final seconds = int.tryParse('${song['interval']}') ?? 0;
        final singers = song['singer'];
        if (id.isEmpty || title.isEmpty || seconds <= 0 || singers is! List) {
          continue;
        }
        final artist = singers
            .whereType<Map<String, dynamic>>()
            .map((singer) => _text(singer['name']))
            .where((name) => name.isNotEmpty)
            .toSet()
            .join(' / ');
        if (artist.isEmpty || !ids.add(id)) continue;
        final album = song['album'];
        final mid = album is Map ? _text(album['mid']) : '';
        tracks.add(
          QqChartTrack(
            id: id,
            title: title,
            artist: artist,
            coverUrl: RegExp(r'^[a-zA-Z0-9]+$').hasMatch(mid)
                ? 'https://y.gtimg.cn/music/photo_new/T002R300x300M000$mid.jpg'
                : '',
            durationMs: seconds * 1000,
          ),
        );
      }
      if (tracks.isNotEmpty) return tracks;
    }
    throw const FormatException('QQ 音乐热歌榜暂时不可用');
  }

  static String _text(Object? value) => value is String ? value.trim() : '';
}
