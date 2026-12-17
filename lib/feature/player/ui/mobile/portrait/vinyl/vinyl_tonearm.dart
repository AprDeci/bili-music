import 'package:flutter/material.dart';

class VinylTonearm extends StatefulWidget {
  const VinylTonearm({
    super.key,
    required this.color,
    required this.playing,
    required this.progress,
    required this.trackId,
  });

  final Color color;
  final bool playing;
  final double progress;
  final String? trackId;

  @override
  State<VinylTonearm> createState() => _VinylTonearmState();
}

class _VinylTonearmState extends State<VinylTonearm>
    with SingleTickerProviderStateMixin {
  static const double _parked = .07;
  late final _angle = AnimationController(vsync: this, value: _parked);
  bool? _reduceMotion;

  double get _target =>
      widget.playing ? .22 + widget.progress.clamp(0.0, 1.0) * .23 : _parked;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion != reduce) {
      _reduceMotion = reduce;
      _move();
    }
  }

  @override
  void didUpdateWidget(VinylTonearm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.playing != oldWidget.playing ||
        widget.trackId != oldWidget.trackId) {
      _move(lift: widget.trackId != oldWidget.trackId);
    } else if (widget.playing &&
        widget.progress != oldWidget.progress &&
        !_angle.isAnimating) {
      final delta = (_angle.value - _target).abs();
      if (_reduceMotion! || delta < .002) {
        _angle.value = _target;
      } else {
        _angle
            .animateTo(
              _target,
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
            )
            .whenComplete(_followProgress);
      }
    }
  }

  void _followProgress() {
    if (mounted) _angle.value = _target;
  }

  void _move({bool lift = false}) {
    if (_reduceMotion!) {
      _followProgress();
    } else if (!widget.playing || lift && _angle.value > _parked) {
      _angle
          .animateTo(
            _parked,
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeInOutCubic,
          )
          .whenComplete(() {
            if (mounted && widget.playing) _move();
          });
    } else {
      _angle
          .animateTo(
            _target,
            duration: const Duration(milliseconds: 550),
            curve: Curves.easeInOutCubic,
          )
          .whenComplete(_followProgress);
    }
  }

  @override
  void dispose() {
    _angle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final diameter = constraints.maxWidth;
          final scale = diameter / 1120;
          final x = diameter * 1.055;
          final y = diameter * .135;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: x - 86 * scale,
                top: y - 84 * scale,
                width: 172 * scale,
                height: 240 * scale,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(86 * scale),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0x0C3A4458), Color(0x03758095)],
                    ),
                    border: Border.all(
                      color: const Color(0x06596681),
                      width: scale * 2,
                    ),
                  ),
                ),
              ),
              Positioned(
                left: x - 240 * scale,
                top: y - 160 * scale,
                width: 400 * scale,
                height: 1160 * scale,
                child: AnimatedBuilder(
                  animation: _angle,
                  builder: (context, child) => Transform.rotate(
                    angle: _angle.value,
                    alignment: const Alignment(.2, 320 / 1160 - 1),
                    child: child,
                  ),
                  child: RepaintBoundary(
                    child: CustomPaint(painter: _ArmPainter(widget.color)),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ArmPainter extends CustomPainter {
  const _ArmPainter(this.color);

  final Color color;

  Color _glass(double tint) => Color.lerp(Colors.white, color, tint)!;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 400);
    canvas.translate(240, 160);
    final shaft = Path()
      ..moveTo(0, 65)
      ..lineTo(0, 510)
      ..quadraticBezierTo(0, 640, -75, 752);
    final shadow = Paint()
      ..color = const Color(0x30000000)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20);
    canvas.save();
    canvas.translate(39, 24);
    canvas.drawCircle(Offset.zero, 62, shadow);
    canvas.drawPath(
      shaft,
      shadow
        ..style = PaintingStyle.stroke
        ..strokeWidth = 28,
    );
    canvas.translate(-75, 752);
    canvas.rotate(.59);
    canvas.drawRRect(
      _shape(24, 64, 130, 14),
      shadow..style = PaintingStyle.fill,
    );
    canvas.restore();

    final paint = Paint()..style = PaintingStyle.stroke;
    for (final (offset, width, tint) in const [
      (0.0, 22.0, Color(0xFF848689)),
      (-.6, 20.0, Color(0xFFD8D9DC)),
      (0.0, 16.0, Color(0xFFAAAAAB)),
      (-1.0, 13.0, Color(0xFFCECFD0)),
      (-2.0, 8.0, Color(0xFFEEEEEF)),
      (-2.0, 3.5, Color(0xFFFAFAFA)),
      (9.0, 1.5, Color(0xFFFFFFFF)),
    ]) {
      canvas.drawPath(
        shaft.shift(Offset(offset, 0)),
        paint
          ..color = tint
          ..strokeWidth = width,
      );
    }
    _frost(canvas, _shape(-116, 34, 210, 5), strength: .36);
    for (final y in [-111.0, -100.0, -88.0]) {
      canvas.drawRRect(_shape(y, 32, 3, 2), Paint()..color = Colors.white38);
    }
    _frost(canvas, _shape(-59, 118, 118, 59), strength: .115);
    _frost(canvas, _shape(-26, 52, 52, 26), strength: .19, rim: false);

    canvas.translate(-75, 752);
    canvas.rotate(.59);
    _frost(canvas, _shape(-18, 36, 42, 4), strength: .35);
    canvas.drawRRect(
      _shape(142, 36, 23, 4),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..color = _glass(.28).withValues(alpha: .7),
    );
    _frost(canvas, _shape(0, 68, 143, 11), strength: .115);
    canvas.restore();
  }

  RRect _shape(double top, double width, double height, double radius) =>
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-width / 2, top, width, height),
        Radius.circular(radius),
      );

  void _frost(
    Canvas canvas,
    RRect shape, {
    required double strength,
    bool rim = true,
  }) {
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          _glass(strength * .38),
          _glass(strength),
          _glass(strength * 1.16),
          _glass(strength * .5),
        ],
      ).createShader(shape.outerRect);
    canvas.drawRRect(shape, paint);
    if (rim) {
      canvas.drawRRect(
        shape,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Colors.white54,
      );
    }
  }

  @override
  bool shouldRepaint(_ArmPainter oldDelegate) => oldDelegate.color != color;
}
