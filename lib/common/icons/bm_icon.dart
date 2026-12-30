import 'dart:math' as math;

import 'package:bilimusic/common/bm_icons.dart';
import 'package:flutter/material.dart';

enum _Symbol {
  bilier(BmIcons.bilier),
  lyrics(BmIcons.desktopLyrics),
  translate(BmIcons.translate),
  importRight(BmIcons.importright),
  playAdd,
  commentBadge,
  parts,
  partsBadge;

  const _Symbol([this.glyph]);
  final IconData? glyph;
}

class BmIcon extends StatefulWidget {
  const BmIcon.bilier({super.key, this.size, this.color})
    : _symbol = _Symbol.bilier;
  const BmIcon.desktopLyrics({super.key, this.size, this.color})
    : _symbol = _Symbol.lyrics;
  const BmIcon.translate({super.key, this.size, this.color})
    : _symbol = _Symbol.translate;
  const BmIcon.importRight({super.key, this.size, this.color})
    : _symbol = _Symbol.importRight;
  const BmIcon.playAdd({super.key, this.size, this.color})
    : _symbol = _Symbol.playAdd;
  const BmIcon.commentBadge({super.key, this.size, this.color})
    : _symbol = _Symbol.commentBadge;
  const BmIcon.parts({super.key, this.size, this.color, bool badge = false})
    : _symbol = badge ? _Symbol.partsBadge : _Symbol.parts;

  final _Symbol _symbol;
  final double? size;
  final Color? color;

  @override
  State<BmIcon> createState() => _BmIconState();
}

class _BmIconState extends State<BmIcon> with SingleTickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
    value: 1,
  );

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  void _play(PointerEvent event) {
    if (!_motion.isAnimating && event.buttons <= 1) {
      _motion.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final IconThemeData theme = IconTheme.of(context);
    final double size = widget.size ?? theme.size ?? 24;
    final Color color =
        widget.color ?? theme.color ?? Theme.of(context).colorScheme.onSurface;
    final bool reduced = MediaQuery.disableAnimationsOf(context);
    final _Symbol symbol = widget._symbol;
    final IconData? glyph = symbol.glyph;
    return MouseRegion(
      opaque: false,
      onEnter: reduced ? null : _play,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: reduced ? null : _play,
        child: SizedBox.square(
          dimension: size,
          child: AnimatedBuilder(
            animation: _motion,
            child: glyph == null ? null : Icon(glyph, size: size, color: color),
            builder: (context, child) {
              final double t = reduced ? 1 : _motion.value;
              if (child == null) {
                return CustomPaint(
                  painter: _BadgePainter(
                    symbol,
                    color.withValues(alpha: color.a * (theme.opacity ?? 1)),
                    t,
                  ),
                );
              }
              if (t == 1 || t == 0) return child;
              if (symbol == _Symbol.bilier) {
                return Transform.rotate(
                  angle: math.sin(4 * math.pi * t) * 0.15 * (1 - t),
                  alignment: Alignment.bottomCenter,
                  child: child,
                );
              }
              final double wave = math.sin(math.pi * t);
              final double pulse = wave * wave;
              final bool arrow = symbol == _Symbol.importRight;
              final Offset delta = switch (symbol) {
                _Symbol.importRight => Offset(2 * pulse, 0),
                _Symbol.lyrics => Offset(0, -pulse),
                _ => Offset(math.sin(2 * math.pi * t) * pulse, 0),
              };
              return Stack(
                fit: StackFit.expand,
                children: [
                  ClipPath(
                    clipper: _GlyphClip(arrow: arrow, outside: true),
                    child: child,
                  ),
                  Transform.translate(
                    offset: delta * (size / 24),
                    child: ClipPath(
                      clipper: _GlyphClip(arrow: arrow),
                      child: child,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _GlyphClip extends CustomClipper<Path> {
  const _GlyphClip({required this.arrow, this.outside = false});

  final bool arrow;
  final bool outside;

  @override
  Path getClip(Size size) {
    final double scale = size.shortestSide / 24;
    final Path path = Path()..fillType = PathFillType.evenOdd;
    if (outside) path.addRect(Offset.zero & size);
    if (arrow) {
      return path..addRect(Rect.fromLTRB(0, 6 * scale, 18 * scale, 18 * scale));
    }
    return path..addRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: size.center(Offset.zero),
          width: 12.6 * scale,
          height: 12.6 * scale,
        ),
        Radius.circular(2.4 * scale),
      ),
    );
  }

  @override
  bool shouldReclip(_GlyphClip oldClipper) =>
      arrow != oldClipper.arrow || outside != oldClipper.outside;
}

class _BadgePainter extends CustomPainter {
  const _BadgePainter(this.symbol, this.color, this.t);

  final _Symbol symbol;
  final Color color;
  final double t;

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
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..color = color;
    switch (symbol) {
      case _Symbol.playAdd:
        canvas.drawPath(
          Path()
            ..moveTo(19.7, 10.7)
            ..cubicTo(19.2, 9.5, 17.9, 8.8, 15.5, 7.3)
            ..lineTo(12, 5.2)
            ..cubicTo(9.2, 3.5, 7.7, 2.8, 6.3, 3.6)
            ..cubicTo(5, 4.3, 5, 6, 5, 9.3)
            ..lineTo(5, 14.7)
            ..cubicTo(5, 18, 5, 19.7, 6.3, 20.4)
            ..cubicTo(7.4, 21, 8.4, 20.6, 10.1, 19.7),
          ink,
        );
        canvas.translate(16, 16.5);
        canvas.rotate(Curves.easeInOut.transform(t) * math.pi / 2);
        canvas.drawLine(const Offset(-3.5, 0), const Offset(3.5, 0), ink);
        canvas.drawLine(const Offset(0, -3.5), const Offset(0, 3.5), ink);
      case _Symbol.commentBadge:
        canvas.drawPath(
          Path()
            ..moveTo(11, 4)
            ..lineTo(9, 4)
            ..cubicTo(6.2, 4, 4.2, 4, 3, 5.2)
            ..cubicTo(2, 6.3, 2, 8.2, 2, 11.3)
            ..lineTo(2, 20)
            ..lineTo(14.7, 20)
            ..cubicTo(17.8, 20, 19.7, 20, 20.9, 18.8)
            ..cubicTo(22, 17.7, 22, 15.8, 22, 12.5),
          ink,
        );
        void field(double y, double width, double delay) {
          final double progress = ((t - delay) / .72).clamp(0, 1);
          if (progress == 0) return;
          canvas.drawLine(
            Offset(7, y),
            Offset(7 + width * Curves.easeOutCubic.transform(progress), y),
            ink,
          );
        }
        field(10, 3.5, 0);
        field(15, 8, .28);
      case _Symbol.parts || _Symbol.partsBadge:
        canvas.drawLine(
          const Offset(3, 5),
          Offset(symbol == _Symbol.partsBadge ? 11 : 21, 5),
          ink,
        );
        canvas.drawLine(const Offset(3, 12), const Offset(9, 12), ink);
        canvas.drawLine(const Offset(3, 19), const Offset(9, 19), ink);
        canvas.translate(.85 * math.sin(math.pi * t), 0);
        canvas.drawPath(
          Path()
            ..moveTo(14, 14)
            ..cubicTo(14, 12.4, 14, 11.6, 14.7, 11.2)
            ..cubicTo(15.4, 10.8, 16.1, 11.2, 17.5, 12.1)
            ..lineTo(19.3, 13.2)
            ..cubicTo(20.5, 14, 21, 14.3, 21, 15.1)
            ..cubicTo(21, 15.9, 20.5, 16.2, 19.3, 17)
            ..lineTo(17.5, 18.1)
            ..cubicTo(16.1, 19, 15.4, 19.4, 14.7, 19)
            ..cubicTo(14, 18.6, 14, 17.8, 14, 16.2)
            ..close(),
          ink,
        );
      default:
        break;
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BadgePainter oldDelegate) =>
      symbol != oldDelegate.symbol ||
      color != oldDelegate.color ||
      t != oldDelegate.t;
}
