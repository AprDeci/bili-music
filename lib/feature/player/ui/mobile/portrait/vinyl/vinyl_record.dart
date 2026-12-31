import 'dart:math' as math;

import 'package:bilimusic/common/components/cached_image.dart';
import 'package:bilimusic/feature/player/domain/player_assets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:kubai_icons/line.dart';

class VinylRecord extends StatefulWidget {
  const VinylRecord({
    super.key,
    required this.color,
    required this.coverUrl,
    required this.angle,
    required this.playing,
    required this.active,
  });

  final Color color;
  final String? coverUrl;
  final ValueNotifier<double> angle;
  final bool playing;
  final bool active;

  @override
  State<VinylRecord> createState() => _VinylRecordState();
}

class _VinylRecordState extends State<VinylRecord>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _previous = Duration.zero;
  double _speed = 0;
  bool _motionEnabled = false;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _motionEnabled =
        TickerMode.valuesOf(context).enabled &&
        !MediaQuery.disableAnimationsOf(context);
    _syncMotion();
  }

  @override
  void didUpdateWidget(VinylRecord oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncMotion();
  }

  void _syncMotion() {
    if (!widget.active || !_motionEnabled) {
      _ticker.stop();
      _speed = 0;
    } else if (widget.playing && !_ticker.isActive) {
      _previous = Duration.zero;
      _ticker.start();
    }
  }

  void _tick(Duration elapsed) {
    final dt =
        (elapsed - _previous).inMicroseconds / Duration.microsecondsPerSecond;
    _previous = elapsed;
    final target = widget.playing ? 1.0 : 0.0;
    final rate = widget.playing ? 1 / .65 : -1 / .85;
    final ramp = math.min(dt, (target - _speed) / rate);
    final next = (_speed + rate * dt).clamp(0.0, 1.0);
    final travel = ramp * (_speed + next) / 2 + (dt - ramp) * next;
    widget.angle.value =
        (widget.angle.value + travel * 2 * math.pi / 15) % (2 * math.pi);
    _speed = next;
    if (!widget.playing && next == 0) _ticker.stop();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final source = HSLColor.fromColor(widget.color);
    final tint = source
        .withLightness(source.lightness.clamp(.36, .68))
        .toColor();
    final edge = dark ? const Color(0xff303030) : Colors.white;
    Color mix(double amount) => Color.lerp(tint, edge, amount)!;
    Color wash(double opacity) => edge.withValues(alpha: opacity * .72);
    final transition = widget.active && _motionEnabled
        ? const Duration(milliseconds: 500)
        : Duration.zero;
    return LayoutBuilder(
      builder: (context, constraints) {
        final diameter = constraints.maxWidth;
        final coverSize = diameter * .53;
        final pixels = diameter * MediaQuery.devicePixelRatioOf(context);
        return AnimatedContainer(
          duration: transition,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: tint.withValues(alpha: .17),
                blurRadius: diameter * .032,
              ),
            ],
            gradient: RadialGradient(
              stops: const [.53, .553, .555, .69, .84, .984, 1],
              colors: [
                mix(.07),
                mix(.09),
                mix(.21),
                mix(.42),
                mix(.68),
                mix(.91),
                mix(.98),
              ],
            ),
          ),
          child: RepaintBoundary(
            child: ValueListenableBuilder<double>(
              valueListenable: widget.angle,
              builder: (context, angle, child) =>
                  Transform.rotate(angle: angle, child: child),
              child: RepaintBoundary(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: SweepGradient(
                          stops: const [0, .43, .55, .64, .72, .8, .85, .9, 1],
                          colors: [
                            wash(0),
                            wash(0),
                            wash(.08),
                            wash(.65),
                            wash(.3),
                            wash(.58),
                            wash(.94),
                            wash(.68),
                            wash(0),
                          ],
                        ),
                      ),
                    ),
                    Image.asset(
                      PlayerAssets.crystalVinylTexture.path,
                      excludeFromSemantics: true,
                      cacheWidth: pixels <= 768
                          ? 768
                          : pixels <= 1280
                          ? 1280
                          : null,
                    ),
                    Center(
                      child: ClipOval(
                        child: CommonCachedImage(
                          imageUrl: widget.coverUrl,
                          width: coverSize,
                          height: coverSize,
                          thumbnailHeight: coverSize,
                          backgroundColor: Colors.black26,
                          fallbackIcon: KubaiLineIcons.music,
                          iconColor: Colors.white70,
                          iconSize: coverSize * .25,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
