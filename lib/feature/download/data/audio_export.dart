import 'dart:convert';

import 'package:bilimusic/core/cache/cache_util.dart';
import 'package:bilimusic/feature/download/domain/downloaded_track.dart';
import 'package:bilimusic/feature/metadata/domain/metadata.dart';
import 'package:bilimusic/feature/player/domain/player_display_info.dart';
import 'package:bilimusic/feature/player/logic/display/player_display_metadata.dart';
import 'package:bilimusic/feature/player/logic/lyrics/lyric_timeline.dart';
import 'package:flutter/services.dart';

const MethodChannel _channel = MethodChannel('bilimusic/audio_export');

Future<int?> exportAudio(
  List<DownloadedTrack> tracks,
  Future<Metadata?> Function(String contentId) readCache,
) async {
  final entries = <Map<String, Object>>[];
  for (final track in tracks) {
    final item = track.toPlayableItem();
    Metadata? metadata;
    try {
      metadata = (await readCache(track.contentId))
          ?.copyWith(stableId: item.stableId);
    } on Object {
      metadata = null;
    }
    final display = resolvePlayerDisplayInfo(
      item: item,
      metadata: metadata,
      source: PlayerDisplaySource.metadata,
    );
    final title = display.title?.trim() ?? '';
    final artist = display.artist?.trim() ?? '';
    final lyrics = resolveDisplayLyrics(metadata);
    final cover = await _cachedCover([display.coverUrl, track.coverUrl]);
    entries.add({
      'path': track.filePath,
      'name': _fileStem(track),
      'size': track.byteLength,
      'title': title.isEmpty ? '未命名歌曲' : title,
      if (artist.isNotEmpty) 'artist': artist,
      if (lyrics != null)
        'lyrics':
            LyricTimeline.parse(lyrics)
                .toLrc(adjustmentMs: resolveDisplayLyricOffsetMs(metadata)) ??
            lyrics,
      'cover': ?cover,
    });
  }
  return _channel.invokeMethod<int>('export', entries);
}

Future<String?> _cachedCover(List<String?> urls) async {
  for (final url in urls.toSet()) {
    if (url == null || url.isEmpty) continue;
    try {
      final file = (await CacheUtil.getImageCache(url))?.file;
      if (file != null && await file.exists()) return file.path;
    } on Object {
      continue;
    }
  }
  return null;
}

String _fileStem(DownloadedTrack track) {
  final String title = track.title.trim();
  final String author = track.author.trim();
  final String name = [
    title.isEmpty ? '未命名歌曲' : title,
    if (author.isNotEmpty) author,
  ].join(' - ').replaceAll(RegExp(r'[\x00-\x1f\\/:*?"<>|]'), '_');
  final StringBuffer stem = StringBuffer();
  int bytes = 0;
  for (final rune in name.runes) {
    final String char = String.fromCharCode(rune);
    bytes += utf8.encode(char).length;
    if (bytes > 220) break;
    stem.write(char);
  }
  final String result = stem.toString().replaceAll(
    RegExp(r'^[. ]+|[. ]+$'),
    '',
  );
  return result.isEmpty ? '未命名歌曲' : result;
}
