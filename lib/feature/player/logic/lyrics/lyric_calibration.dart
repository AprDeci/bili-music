import 'package:bilimusic/feature/player/domain/bili_subtitle.dart';
import 'package:flutter_lyric/flutter_lyric.dart';

final _nonText = RegExp(r'[^\p{L}\p{N}]', unicode: true);

typedef _Line = ({String text, int ms});
typedef _Match = ({int lyric, int subtitle, String text});

List<_Line> _normalize(Iterable<(String, int)> lines) => [
  for (final (text, ms) in lines)
    (text: text.toLowerCase().replaceAll(_nonText, ''), ms: ms),
]..removeWhere((line) => line.text.isEmpty);

String _prefix(List<_Line> lines, int i) {
  var text = lines[i].text;
  while (text.length < 4 &&
      i + 1 < lines.length &&
      lines[i + 1].ms - lines[i].ms <= 3000) {
    text += lines[++i].text;
  }
  return text;
}

bool _matches(String a, String b) {
  final length = a.length < b.length ? a.length : b.length;
  if (length < 4) return false;
  var errors = 0;
  for (var i = 0; i < length; i++) {
    if (a[i] != b[i] && ++errors > length ~/ 6) return false;
  }
  return true;
}

int? calibratedLyricOffsetMs(String lyrics, List<BiliSubtitleLine> subtitles) {
  final document = LyricDocument.parse(lyrics);
  final lines = _normalize(
    document.lines.map((line) => (line.text, line.start.inMilliseconds)),
  );
  final captions = _normalize(
    subtitles.map((line) => (line.text, line.startMs)),
  );
  final byText = <String, List<int>>{};
  for (var i = 0; i < lines.length; i++) {
    (byText[_prefix(lines, i)] ??= []).add(lines[i].ms);
  }
  final candidates = <_Match>[];
  for (var i = 0; i < captions.length; i++) {
    final text = _prefix(captions, i);
    for (final entry in byText.entries) {
      if (!_matches(entry.key, text)) continue;
      for (final ms in entry.value) {
        candidates.add((lyric: ms, subtitle: captions[i].ms, text: entry.key));
      }
    }
  }
  return _consensus(candidates);
}

int _offset(_Match match) => match.lyric - match.subtitle;

const _toleranceMs = 750;

int? _consensus(List<_Match> candidates) {
  if (candidates.map((m) => m.text).toSet().length < 2) return null;
  candidates.sort((a, b) => _offset(a).compareTo(_offset(b)));
  final required = candidates.map((m) => m.subtitle).toSet().length ~/ 2 + 1;
  var best = <int>[];
  var ambiguous = false;
  for (var start = 0; start < candidates.length; start++) {
    final lower = _offset(candidates[start]);
    if (start > 0 && lower == _offset(candidates[start - 1])) continue;
    final lyrics = <int>{};
    final subtitles = <int>{};
    final window = <_Match>[];
    for (var i = start; i < candidates.length; i++) {
      final match = candidates[i];
      if (_offset(match) - lower > 2 * _toleranceMs) break;
      if (lyrics.contains(match.lyric) || subtitles.contains(match.subtitle)) {
        continue;
      }
      lyrics.add(match.lyric);
      subtitles.add(match.subtitle);
      window.add(match);
    }
    if (window.length < 3 || window.length < required) continue;
    final median = _median(window.map(_offset).toList());
    window.removeWhere((m) => (_offset(m) - median).abs() > _toleranceMs);
    if (window.length < 3 ||
        window.length < required ||
        window.map((m) => m.text).toSet().length < 2) {
      continue;
    }
    final inliers = window.map(_offset).toList();
    if (inliers.length > best.length) {
      best = inliers;
      ambiguous = false;
    } else if (inliers.length == best.length &&
        (_median(best) - _median(inliers)).abs() > _toleranceMs) {
      ambiguous = true;
    }
  }
  return best.isEmpty || ambiguous ? null : _median(best);
}

int _median(List<int> sorted) =>
    (sorted[(sorted.length - 1) ~/ 2] + sorted[sorted.length ~/ 2]) ~/ 2;
