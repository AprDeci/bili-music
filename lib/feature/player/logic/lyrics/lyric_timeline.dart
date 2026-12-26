class LyricFrame {
  const LyricFrame({required this.line, required this.progress});

  final String line;
  final double progress;
}

class _LyricLine {
  const _LyricLine({
    required this.startMs,
    required this.durationMs,
    required this.text,
  });

  final int startMs;
  final int? durationMs;
  final String text;
}

class LyricTimeline {
  const LyricTimeline._(this._lines, this.offsetMs);

  final List<_LyricLine> _lines;
  final int offsetMs;

  String? toLrc({required int adjustmentMs}) {
    if (!_lines.any((line) => line.text.isNotEmpty)) return null;
    return _lines
        .map((line) {
          final int ms = (line.startMs + offsetMs - adjustmentMs).clamp(
            0,
            0x7fffffff,
          );
          final String minutes = (ms ~/ 60000).toString().padLeft(2, '0');
          final String seconds = (ms ~/ 1000 % 60).toString().padLeft(2, '0');
          final String fraction = (ms % 1000).toString().padLeft(3, '0');
          return '[$minutes:$seconds.$fraction]${line.text}';
        })
        .join('\n');
  }

  factory LyricTimeline.parse(String? rawLyrics) {
    try {
      return _parseLyrics(rawLyrics);
    } on FormatException {
      return const LyricTimeline._([], 0);
    }
  }

  LyricFrame? frameAt(
    Duration position, {
    required int adjustmentMs,
    bool holdLastLine = false,
  }) {
    final lines = _lines;
    final int positionMs = position.inMilliseconds + adjustmentMs - offsetMs;
    int low = 0;
    int high = lines.length;
    while (low < high) {
      final int mid = (low + high) ~/ 2;
      if (lines[mid].startMs <= positionMs) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    if (low == 0) return null;
    final current = lines[low - 1];
    final next = low < lines.length ? lines[low] : null;
    if (current.text.isEmpty) {
      if (!holdLastLine) return null;
      for (int i = low - 2; i >= 0; i--) {
        if (lines[i].text.isNotEmpty) {
          return LyricFrame(line: lines[i].text, progress: 1);
        }
      }
      return null;
    }
    if (!holdLastLine &&
        current.durationMs != null &&
        positionMs >= current.startMs + current.durationMs!) {
      return null;
    }
    final int durationMs =
        current.durationMs ??
        ((next?.startMs ?? current.startMs) - current.startMs);
    final double progress = durationMs <= 0
        ? 1
        : ((positionMs - current.startMs) / durationMs).clamp(0, 1).toDouble();
    return LyricFrame(line: current.text, progress: progress);
  }
}

enum _LyricsFormat { lrc, krc, qrc, yrc }

final RegExp _lrcTimestamp = RegExp(r'\[(\d{1,3}):(\d{2})(?:[.:](\d{1,3}))?\]');
final RegExp _timedLine = RegExp(r'^\[(\d+),(\d+)(?:,\d+)?\]\s*(.*)$');
final RegExp _timedWord = RegExp(
  r'(?:\(-?\d+,-?\d+(?:,-?\d+)?\)|<-?\d+,-?\d+(?:,-?\d+)?>)',
);
final RegExp _offsetTag = RegExp(
  r'^\[offset[:,](-?\d+)\]$',
  caseSensitive: false,
);

LyricTimeline _parseLyrics(String? rawLyrics) {
  final String source = rawLyrics?.trim() ?? '';
  if (source.isEmpty) {
    return const LyricTimeline._([], 0);
  }

  return switch (_detectLyricsFormat(source)) {
    _LyricsFormat.lrc => _parseLrcLyrics(source),
    _LyricsFormat.krc => _parseKrcLyrics(source),
    _LyricsFormat.qrc => _parseQrcLyrics(source),
    _LyricsFormat.yrc => _parseYrcLyrics(source),
  };
}

_LyricsFormat _detectLyricsFormat(String source) {
  if (RegExp(r'^\[\d+,\d+,\d+\]', multiLine: true).hasMatch(source) ||
      RegExp(
        r'^\[offset,-?\d+\]$',
        multiLine: true,
        caseSensitive: false,
      ).hasMatch(source)) {
    return _LyricsFormat.krc;
  }
  if (RegExp(
    r'^\[\d+,\d+\]\s*\(-?\d+,-?\d+,-?\d+\)',
    multiLine: true,
  ).hasMatch(source)) {
    return _LyricsFormat.yrc;
  }
  if (RegExp(r'^\[\d+,\d+\]', multiLine: true).hasMatch(source)) {
    return _LyricsFormat.qrc;
  }
  return _LyricsFormat.lrc;
}

LyricTimeline _parseLrcLyrics(String source) {
  final List<_LyricLine> result = <_LyricLine>[];
  int lyricsOffsetMs = 0;
  for (final String sourceLine in source.split(RegExp(r'\r?\n'))) {
    final RegExpMatch? offsetMatch = _offsetTag.firstMatch(sourceLine.trim());
    if (offsetMatch != null) {
      lyricsOffsetMs = int.parse(offsetMatch.group(1)!);
      continue;
    }
    final Iterable<RegExpMatch> matches = _lrcTimestamp.allMatches(sourceLine);
    final String text = sourceLine.replaceAll(_lrcTimestamp, '').trim();
    for (final RegExpMatch match in matches) {
      final String fraction = match.group(3) ?? '';
      final int fractionMs = fraction.isEmpty
          ? 0
          : int.parse(fraction.padRight(3, '0').substring(0, 3));
      result.add(
        _LyricLine(
          startMs:
              int.parse(match.group(1)!) * Duration.millisecondsPerMinute +
              int.parse(match.group(2)!) * Duration.millisecondsPerSecond +
              fractionMs,
          durationMs: null,
          text: text,
        ),
      );
    }
  }
  return _sortedLyrics(result, lyricsOffsetMs);
}

LyricTimeline _parseKrcLyrics(String source) => _parseTimedLyrics(source);

LyricTimeline _parseQrcLyrics(String source) => _parseTimedLyrics(source);

LyricTimeline _parseYrcLyrics(String source) => _parseTimedLyrics(source);

LyricTimeline _parseTimedLyrics(String source) {
  final List<_LyricLine> result = <_LyricLine>[];
  int lyricsOffsetMs = 0;
  for (final String sourceLine in source.split(RegExp(r'\r?\n'))) {
    final RegExpMatch? offsetMatch = _offsetTag.firstMatch(sourceLine.trim());
    if (offsetMatch != null) {
      lyricsOffsetMs = int.parse(offsetMatch.group(1)!);
      continue;
    }
    final RegExpMatch? lineMatch = _timedLine.firstMatch(sourceLine);
    if (lineMatch == null) {
      continue;
    }
    result.add(
      _LyricLine(
        startMs: int.parse(lineMatch.group(1)!),
        durationMs: int.parse(lineMatch.group(2)!),
        text: lineMatch.group(3)!.replaceAll(_timedWord, '').trim(),
      ),
    );
  }
  return _sortedLyrics(result, lyricsOffsetMs);
}

LyricTimeline _sortedLyrics(List<_LyricLine> lines, int offsetMs) {
  lines.sort((_LyricLine a, _LyricLine b) => a.startMs.compareTo(b.startMs));
  return LyricTimeline._(lines, offsetMs);
}
