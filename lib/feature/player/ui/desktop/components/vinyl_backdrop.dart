import 'dart:math' as math;

import 'package:bilimusic/common/components/cached_image.dart';
import 'package:bilimusic/feature/player/domain/player_assets.dart';
import 'package:flutter/material.dart';

class VinylBackdrop extends StatelessWidget {
  const VinylBackdrop({
    super.key,
    required this.color,
    required this.coverUrl,
    required this.playing,
    this.preview = false,
  });

  final Color? color;
  final String coverUrl;
  final bool playing;
  final bool preview;

  @override
  Widget build(BuildContext context) {
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final HSLColor source = HSLColor.fromColor(
      color ?? const Color(0xFF83828A),
    );
    final Color tint = source
        .withAlpha(1)
        .withLightness(
          (dark ? 0.36 : 0.49) +
              source.saturation * 0.12 +
              source.lightness * 0.1,
        )
        .toColor();
    final bool paused =
        preview || !playing || MediaQuery.disableAnimationsOf(context);
    return ColoredBox(
      color: dark ? const Color(0xFF1C1B20) : const Color(0xFFDDDCE1),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double diameter = math.min(
            constraints.maxWidth * 0.59,
            constraints.maxHeight * 0.88,
          );
          final double coverSize = diameter * 0.6;
          return Stack(
            fit: StackFit.expand,
            children: <Widget>[
              Positioned(
                right: -diameter * 0.32,
                top: -diameter * 0.28,
                width: diameter,
                height: diameter,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 450),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: tint,
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: tint.withValues(alpha: dark ? 0.4 : 0.65),
                        blurRadius: diameter * 0.15,
                        offset: Offset(-diameter * 0.025, diameter * 0.035),
                      ),
                    ],
                  ),
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: SweepGradient(
                        colors: <Color>[
                          Color(0x00FFFFFF),
                          Color(0x40FFFFFF),
                          Color(0x00000000),
                          Color(0x09000000),
                          Color(0x00FFFFFF),
                          Color(0x58FFFFFF),
                          Color(0x00FFFFFF),
                          Color(0x10000000),
                          Color(0x00FFFFFF),
                        ],
                      ),
                    ),
                    child: RepeatingAnimationBuilder<double>(
                      animatable: Tween<double>(begin: 0, end: math.pi * 2),
                      duration: const Duration(seconds: 32),
                      paused: paused,
                      builder: (context, angle, child) =>
                          Transform.rotate(angle: angle, child: child),
                      child: RepaintBoundary(
                        child: Stack(
                          fit: StackFit.expand,
                          children: <Widget>[
                            Image.asset(
                              PlayerAssets.vinylTexture.path,
                              excludeFromSemantics: true,
                              cacheWidth: preview ? 256 : null,
                            ),
                            Center(
                              child: ClipOval(
                                child: CommonCachedImage(
                                  imageUrl: coverUrl,
                                  width: coverSize,
                                  height: coverSize,
                                  thumbnailHeight: coverSize,
                                  fallbackIcon: Icons.music_note_rounded,
                                  iconSize: coverSize * 0.25,
                                  backgroundColor: Colors.black26,
                                  iconColor: Colors.white70,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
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
