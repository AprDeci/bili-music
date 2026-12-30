import 'dart:math';

import 'package:bilimusic/common/components/cached_image.dart';
import 'package:bilimusic/feature/player/domain/player_display_info.dart';
import 'package:bilimusic/feature/player/domain/player_state.dart';
import 'package:bilimusic/feature/player/logic/display/player_display_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kubai_icons/line.dart';

class MiniPlayerContent extends ConsumerWidget {
  const MiniPlayerContent({
    super.key,
    required this.state,
    required this.onTogglePlayback,
    this.onOpenQueue,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
  });

  final PlayerState state;
  final VoidCallback onTogglePlayback;
  final VoidCallback? onOpenQueue;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final PlayerDisplayInfo display = ref.watch(playerDisplayProvider);
    final String subtitle = buildMiniPlayerSubtitle(
      state,
      displayArtist: display.artist,
    );
    final double progress = buildMiniPlayerProgress(state);

    return Padding(
      padding: padding,
      child: Row(
        children: <Widget>[
          Hero(
            tag: 'artwork',
            child: MiniPlayerArtwork(coverUrl: display.coverUrl),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  display.title ?? '未选择播放内容',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          MiniPlayerPlaybackButton(
            progress: progress,
            isPlaying: state.isPlaying,
            onPressed: onTogglePlayback,
          ),
          GestureDetector(
            onTap: () {},
            excludeFromSemantics: true,
            child: IconButton(
              tooltip: '播放队列',
              onPressed: state.hasQueue ? onOpenQueue : null,
              constraints: const BoxConstraints.tightFor(width: 48, height: 48),
              icon: KubaiLineIcon(
                KubaiLineIcons.playlist,
                interactive: state.hasQueue,
              ),
              color: colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}

String buildMiniPlayerSubtitle(PlayerState state, {String? displayArtist}) {
  return switch (state.statusHint) {
    PlayerStatusHint.resolvingAudio => '正在解析音频...',
    PlayerStatusHint.connectingStream => '正在连接播放流...',
    PlayerStatusHint.loadingCache => '正在加载缓存音频...',
    PlayerStatusHint.buffering => '缓冲中...',
    PlayerStatusHint.error => state.errorMessage ?? '播放失败，请稍后重试',
    null => displayArtist ?? '',
  };
}

double buildMiniPlayerProgress(PlayerState state) {
  final Duration? duration = state.duration;

  if (duration == null || duration <= Duration.zero) {
    return 0;
  }

  return (state.position.inMilliseconds / duration.inMilliseconds).clamp(
    0.0,
    1.0,
  );
}

class MiniPlayerArtwork extends StatelessWidget {
  const MiniPlayerArtwork({super.key, required this.coverUrl});

  static const double _outerSize = 36;
  static const double _imageSize = 32;

  final String? coverUrl;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return SizedBox(
      width: _outerSize,
      height: _outerSize,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          Container(
            width: _imageSize,
            height: _imageSize,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              color: colorScheme.surfaceContainerHigh,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: CommonCachedImage(
                imageUrl: coverUrl,
                thumbnailHeight: _imageSize,
                fit: BoxFit.cover,
                fallbackIcon: Icons.music_note_rounded,
                iconColor: colorScheme.onSurfaceVariant,
                backgroundColor: colorScheme.surfaceContainerHigh,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class MiniPlayerPlaybackButton extends StatelessWidget {
  const MiniPlayerPlaybackButton({
    super.key,
    required this.progress,
    required this.isPlaying,
    required this.onPressed,
  });

  final double progress;
  final bool isPlaying;
  final VoidCallback onPressed;

  static const double _size = 44;
  static const double _iconSize = 18;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;

    return SizedBox(
      width: _size,
      height: _size,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          CustomPaint(
            size: const Size(28, 28),
            painter: MiniPlayerPlaybackProgressPainter(
              progress: progress,
              trackColor: colorScheme.primary.withValues(alpha: 0.14),
              progressColor: colorScheme.primary,
            ),
          ),
          IconButton(
            onPressed: onPressed,
            style: IconButton.styleFrom(
              minimumSize: const Size(_size - 8, _size - 8),
              foregroundColor: colorScheme.primary,
              padding: EdgeInsets.zero,
            ),
            iconSize: _iconSize,
            icon: Icon(
              isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
            ),
          ),
        ],
      ),
    );
  }
}

class MiniPlayerPlaybackProgressPainter extends CustomPainter {
  const MiniPlayerPlaybackProgressPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
  });

  final double progress;
  final Color trackColor;
  final Color progressColor;

  static const double _strokeWidth = 2;

  @override
  void paint(Canvas canvas, Size size) {
    final double clampedProgress = progress.clamp(0.0, 1.0);
    final Offset center = size.center(Offset.zero);
    final double radius = (size.shortestSide - _strokeWidth) / 2;
    final Rect arcRect = Rect.fromCircle(center: center, radius: radius);

    final Paint trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = _strokeWidth;

    final Paint progressPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = _strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);

    if (clampedProgress <= 0) {
      return;
    }

    canvas.drawArc(
      arcRect,
      -pi / 2,
      2 * pi * clampedProgress,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant MiniPlayerPlaybackProgressPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.progressColor != progressColor;
  }
}
