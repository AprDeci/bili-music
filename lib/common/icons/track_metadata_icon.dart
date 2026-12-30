import 'package:flutter/material.dart';
import 'package:kubai_icons/line.dart';

const double _strokeWidth = 1.8;
const int _lineMs = 380;
const int _staggerMs = 150;

class TrackMetadataIcon extends StatelessWidget {
  const TrackMetadataIcon({super.key, this.size, this.color, this.progress = 1})
    : assert(progress >= 0 && progress <= 1);

  static const Duration duration = Duration(milliseconds: _lineMs + _staggerMs);

  final double? size;
  final Color? color;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final IconThemeData theme = IconTheme.of(context);
    final Color ink =
        color ?? theme.color ?? Theme.of(context).colorScheme.onSurface;
    return CustomPaint(
      foregroundPainter: _TrackDetailsPainter(
        ink.withValues(alpha: ink.a * (theme.opacity ?? 1)),
        MediaQuery.disableAnimationsOf(context) ? 1 : progress,
      ),
      child: KubaiLineIcon(
        KubaiLineIcons.square,
        size: size,
        strokeWidth: _strokeWidth,
        color: ink,
        interactive: false,
      ),
    );
  }
}

class _TrackDetailsPainter extends CustomPainter {
  const _TrackDetailsPainter(this.color, this.progress);

  final Color color;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final double scale = size.shortestSide / 24;
    canvas.save();
    canvas.translate(
      (size.width - 24 * scale) / 2,
      (size.height - 24 * scale) / 2,
    );
    canvas.scale(scale);
    final Paint ink = Paint()
      ..color = color
      ..strokeWidth = _strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawOval(const Rect.fromLTRB(11.5, 14.2, 16, 17.8), ink);
    ink.style = PaintingStyle.stroke;
    canvas.drawPath(
      Path()
        ..moveTo(15, 16)
        ..lineTo(15, 11)
        ..lineTo(17, 12),
      ink,
    );

    void drawField(double y, double length, int delayMs) {
      final double elapsed =
          progress * TrackMetadataIcon.duration.inMilliseconds - delayMs;
      if (elapsed <= 0) return;
      final double remaining = 1 - (elapsed / _lineMs).clamp(0.0, 1.0);
      final double width = length * (1 - remaining * remaining * remaining);
      canvas.drawLine(Offset(8, y), Offset(8 + width, y), ink);
    }

    drawField(7, 8, 0);
    drawField(12, 2, _staggerMs);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TrackDetailsPainter oldDelegate) =>
      color != oldDelegate.color || progress != oldDelegate.progress;
}
