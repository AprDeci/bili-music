import 'package:bilimusic/feature/player/domain/bili_subtitle.dart';
import 'package:flutter_lyric/flutter_lyric.dart';

final _nonText = RegExp(r'[^\p{L}\p{N}]', unicode: true);

Map<String, int?> _uniqueStarts(Iterable<(String, int)> lines) {
  final starts = <String, int?>{};
  for (final (text, start) in lines) {
    final key = text.toLowerCase().replaceAll(_nonText, '');
    if (key.length < 4) continue;
    starts[key] = starts.containsKey(key) ? null : start;
  }
  return starts;
}

int? calibratedLyricOffsetMs(String lyrics, List<BiliSubtitleLine> subtitles) {
  final document = LyricDocument.parse(lyrics);
  final lyricsByText = _uniqueStarts(
    document.lines.map((line) => (line.text, line.start.inMilliseconds)),
  );
  final subtitlesByText = _uniqueStarts(
    subtitles.map((line) => (line.text, line.startMs)),
  );
  final offsets = <int>[];
  for (final entry in lyricsByText.entries) {
    final lyric = entry.value;
    final subtitle = subtitlesByText[entry.key];
    if (lyric != null && subtitle != null) offsets.add(lyric - subtitle);
  }
  if (offsets.length < 3) return null;
  offsets.sort();
  final median = _median(offsets);
  final matches = offsets.where((ms) => (ms - median).abs() <= 750).toList();
  if (matches.length < 3 || matches.length * 2 <= offsets.length) return null;
  return _median(matches);
}

int _median(List<int> sorted) =>
    (sorted[(sorted.length - 1) ~/ 2] + sorted[sorted.length ~/ 2]) ~/ 2;
