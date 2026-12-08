import 'package:bilimusic/feature/player/domain/playback_chapter.dart';
import 'package:bilimusic/feature/player/logic/utils/player_ui_helpers.dart';
import 'package:flutter/material.dart';

class ChapterMarkers extends StatelessWidget {
  const ChapterMarkers({
    super.key,
    required this.chapters,
    required this.total,
    required this.color,
    required this.playedColor,
    required this.progress,
    required this.edgeInset,
  });

  final List<PlaybackChapter> chapters;
  final Duration? total;
  final Color color;
  final Color playedColor;
  final double progress;
  final double edgeInset;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: ChapterMarkerPainter(
        chapters: chapters,
        total: total,
        color: color,
        playedColor: playedColor,
        progress: progress,
        edgeInset: edgeInset,
        textDirection: Directionality.of(context),
      ),
    );
  }
}

class ChapterMarkerPainter extends CustomPainter {
  const ChapterMarkerPainter({
    required this.chapters,
    required this.total,
    required this.color,
    this.playedColor,
    this.progress = 0,
    this.edgeInset = 3,
    this.textDirection = TextDirection.ltr,
  });

  final List<PlaybackChapter> chapters;
  final Duration? total;
  final Color color;
  final Color? playedColor;
  final double progress;
  final double edgeInset;
  final TextDirection textDirection;

  @override
  void paint(Canvas canvas, Size size) {
    final List<double> ratios = resolveChapterTickRatios(chapters, total);
    if (ratios.isEmpty || size.width <= 0 || size.height <= 0) {
      return;
    }

    final double trackWidth = size.width - edgeInset * 2;
    if (trackWidth <= 0) {
      return;
    }

    final Paint paint = Paint()..isAntiAlias = true;
    final double centerY = size.height / 2;
    for (final double ratio in ratios) {
      final double offset = textDirection == TextDirection.ltr
          ? ratio
          : 1 - ratio;
      final double x = edgeInset + trackWidth * offset;
      paint.color = ratio <= progress ? playedColor ?? color : color;
      canvas.drawCircle(Offset(x, centerY), 1.2, paint);
    }
  }

  @override
  bool shouldRepaint(covariant ChapterMarkerPainter oldDelegate) {
    return oldDelegate.chapters != chapters ||
        oldDelegate.total != total ||
        oldDelegate.color != color ||
        oldDelegate.playedColor != playedColor ||
        oldDelegate.progress != progress ||
        oldDelegate.edgeInset != edgeInset ||
        oldDelegate.textDirection != textDirection;
  }
}
