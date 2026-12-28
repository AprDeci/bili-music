import 'dart:convert';

import 'package:bilimusic/core/net/bili_client.dart';
import 'package:bilimusic/feature/home/domain/chart_track.dart';
import 'package:dio/dio.dart';

class NeteaseHotChartRepository {
  const NeteaseHotChartRepository(this._client);

  final BiliHttpClient _client;

  Future<List<ChartTrack>> fetch() async {
    final response = await _client.get<String>(
      'https://music.163.com/api/playlist/detail',
      mode: BiliRequestMode.anonymous,
      options: Options(responseType: ResponseType.plain),
      queryParameters: {'id': 3778678},
    );
    return parse(jsonDecode(response.data ?? ''));
  }

  static List<ChartTrack> parse(Object? payload) {
    if (payload case {'code': 200, 'result': {'tracks': List songs}}) {
      final tracks = <ChartTrack>[];
      final ids = <int>{};
      for (final song in songs) {
        if (song case {
          'id': int id,
          'name': String title,
          'duration': int duration,
          'artists': List artists,
        }) {
          if (id <= 0 || title.trim().isEmpty || duration <= 0) continue;
          final artist = <String>{
            for (final singer in artists)
              if (singer case {'name': String name} when name.trim().isNotEmpty)
                name.trim(),
          }.join(' / ');
          if (artist.isEmpty || !ids.add(id)) continue;
          tracks.add(
            ChartTrack(
              id: id.toString(),
              title: title.trim(),
              artist: artist,
              durationMs: duration,
              coverUrl: _cover(song),
            ),
          );
        }
      }
      if (tracks.isNotEmpty) return tracks;
    }
    throw const FormatException('网易云热歌榜暂时不可用');
  }

  static String _cover(Object? song) {
    if (song case {'album': {'picUrl': String url}}) {
      final uri = Uri.tryParse(url);
      if (uri != null &&
          (uri.scheme == 'http' || uri.scheme == 'https') &&
          uri.host.endsWith('.music.126.net')) {
        return uri.replace(scheme: 'https', query: 'param=300y300').toString();
      }
    }
    return '';
  }
}
