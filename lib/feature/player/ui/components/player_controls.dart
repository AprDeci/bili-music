import 'dart:async';

import 'package:bilimusic/common/components/queue_mode_icon.dart';
import 'package:bilimusic/core/theme/theme_colors.dart';
import 'package:bilimusic/feature/player/domain/playback_chapter.dart';
import 'package:bilimusic/feature/player/domain/player_state.dart';
import 'package:bilimusic/feature/player/logic/player_progress_provider.dart';
import 'package:bilimusic/feature/player/logic/utils/player_progress_ui_helpers.dart';
import 'package:bilimusic/feature/player/logic/utils/player_ui_helpers.dart';
import 'package:bilimusic/feature/player/ui/components/player_chapter_markers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kubai_icons/line.dart';

class PlayerProgressHost extends ConsumerWidget {
  const PlayerProgressHost({
    super.key,
    required this.state,
    required this.onChanged,
    this.onPreview,
  });

  final ValueChanged<double?>? onPreview;
  final PlayerState state;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PlayerProgressSnapshot progress = resolvePlayerProgressSnapshot(
      ref.watch(playerProgressProvider),
      state,
    );

    return PlayerProgressSection(
      key: ValueKey<String?>(state.currentItem?.stableId),
      position: progress.position,
      duration: progress.duration,
      isReady: progress.isReady,
      chapters: state.chapters,
      onChanged: onChanged,
      onPreview: onPreview,
    );
  }
}

class PlayerProgressSection extends StatefulWidget {
  const PlayerProgressSection({
    super.key,
    required this.position,
    required this.duration,
    required this.isReady,
    required this.onChanged,
    this.chapters = const <PlaybackChapter>[],
    this.inlineTimeWidth,
    this.maxTrackWidth,
    this.sliderTheme,
    this.trackEdgeInset,
    this.timeLabelStyle,
    this.onPreview,
  });

  final ValueChanged<double?>? onPreview;
  final Duration position;
  final Duration? duration;
  final bool isReady;
  final ValueChanged<double> onChanged;
  final List<PlaybackChapter> chapters;
  final double? inlineTimeWidth;
  final double? maxTrackWidth;
  final SliderThemeData? sliderTheme;
  final double? trackEdgeInset;
  final TextStyle? timeLabelStyle;

  @override
  State<PlayerProgressSection> createState() => _PlayerProgressSectionState();
}

class _PlayerProgressSectionState extends State<PlayerProgressSection> {
  bool _isDragging = false;
  double? _previewProgress;
  Timer? _settleTimer;

  @override
  void didUpdateWidget(covariant PlayerProgressSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.isReady || (widget.duration?.inMilliseconds ?? 0) <= 0) {
      _isDragging = false;
    }
    if (!_isDragging &&
        (oldWidget.position != widget.position ||
            oldWidget.duration != widget.duration ||
            !widget.isReady)) {
      _previewProgress = null;
      _settleTimer?.cancel();
    }
  }

  @override
  void dispose() {
    _settleTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color neutralColor = neutralColorOf(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final Duration total = widget.duration ?? Duration.zero;
    final bool hasDuration = total.inMilliseconds > 0;
    final bool canSeek = widget.isReady && hasDuration;
    final double progress = hasDuration
        ? widget.position.inMilliseconds / total.inMilliseconds
        : 0;
    final double visualProgress = (_previewProgress ?? progress).clamp(
      0.0,
      1.0,
    );
    final Duration visualPosition = Duration(
      milliseconds: (total.inMilliseconds * visualProgress).round(),
    );
    final double? inlineTimeWidth = widget.inlineTimeWidth;
    final double edgeInset =
        widget.trackEdgeInset ?? (inlineTimeWidth == null ? 3 : 10);
    final TextStyle? labelStyle =
        widget.timeLabelStyle ??
        (inlineTimeWidth == null
            ? theme.textTheme.labelMedium?.copyWith(
                color: colorScheme.onSurface.withValues(alpha: 0.55),
                fontWeight: FontWeight.w700,
                fontSize: 8,
              )
            : theme.textTheme.labelSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ));
    final Widget elapsed = Text(
      formatPlayerDuration(visualPosition),
      style: labelStyle,
    );
    final Widget duration = Text(
      formatPlayerDuration(total),
      style: labelStyle,
      textAlign: TextAlign.end,
    );
    final Widget slider = SliderTheme(
      data:
          widget.sliderTheme ??
          SliderTheme.of(context).copyWith(
            trackHeight: 2,
            inactiveTrackColor: neutralColor.withValues(alpha: 0.18),
            activeTrackColor: neutralColor,
            thumbColor: neutralColor,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 3),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
            overlayColor: neutralColor.withValues(alpha: 0.14),
          ),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double inset = edgeInset.clamp(0.0, constraints.maxWidth / 2);
          double snap(double value) => snapPlayerProgressToChapter(
            value,
            widget.chapters,
            total,
            constraints.maxWidth - inset * 2,
          );
          return Stack(
            children: <Widget>[
              Slider(
                key: ValueKey<bool>(canSeek),
                padding: EdgeInsets.symmetric(horizontal: inset),
                value: visualProgress,
                onChangeStart: canSeek
                    ? (_) {
                        _settleTimer?.cancel();
                        _isDragging = true;
                      }
                    : null,
                onChanged: canSeek
                    ? (double value) {
                        setState(() => _previewProgress = snap(value));
                        widget.onPreview?.call(_previewProgress);
                      }
                    : null,
                onChangeEnd: canSeek
                    ? (double value) {
                        final double target = snap(value);
                        setState(() {
                          _isDragging = false;
                          _previewProgress = target;
                        });
                        _settleTimer = Timer(
                          const Duration(milliseconds: 500),
                          () {
                            setState(() => _previewProgress = null);
                          },
                        );
                        widget.onChanged(target);
                        widget.onPreview?.call(null);
                      }
                    : null,
              ),
              if (widget.chapters.length > 1 && hasDuration)
                Positioned.fill(
                  child: IgnorePointer(
                    child: ChapterMarkers(
                      chapters: widget.chapters,
                      total: total,
                      color: colorScheme.onSurface.withValues(alpha: 0.65),
                      playedColor: colorScheme.surface,
                      progress: visualProgress,
                      edgeInset: inset,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
    if (inlineTimeWidth != null) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          SizedBox(width: inlineTimeWidth, child: elapsed),
          Flexible(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: widget.maxTrackWidth ?? double.infinity,
              ),
              child: slider,
            ),
          ),
          SizedBox(width: inlineTimeWidth, child: duration),
        ],
      );
    }
    return Column(
      children: <Widget>[
        SizedBox(height: 48, child: slider),
        Row(children: <Widget>[elapsed, const Spacer(), duration]),
      ],
    );
  }
}

class PlayerTransportControls extends StatelessWidget {
  const PlayerTransportControls({
    super.key,
    required this.state,
    required this.onToggleQueueMode,
    required this.onBackward,
    required this.onTogglePlayback,
    required this.onForward,
    required this.onOpenQueue,
    this.playColor,
  });

  final Color? playColor;
  final PlayerState state;
  final VoidCallback onToggleQueueMode;
  final VoidCallback onBackward;
  final VoidCallback onTogglePlayback;
  final VoidCallback onForward;
  final VoidCallback onOpenQueue;

  @override
  Widget build(BuildContext context) {
    final Color playerControlColor = neutralColorOf(context);
    final Color disabledPlayerControlColor = playerControlColor.withValues(
      alpha: 0.32,
    );
    final bool canTogglePlayback = state.hasQueue && !state.isLoading;
    final Color iconColor = state.isReady
        ? playerControlColor
        : disabledPlayerControlColor;
    final bool canGoPrevious = state.isReady && state.hasPrevious;
    final bool canGoNext =
        state.isReady &&
        (state.queueMode == PlayerQueueMode.singleRepeat || state.hasNext);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: <Widget>[
        PlayerCircleActionButton(
          icon: queueModeIcon(state.queueMode),
          color: iconColor,
          onPressed: state.hasQueue ? onToggleQueueMode : null,
        ),
        PlayerCircleActionButton(
          icon: const Icon(Icons.skip_previous_rounded),
          color: iconColor,
          onPressed: canGoPrevious ? onBackward : null,
        ),
        if (playColor != null)
          IconButton.filled(
            onPressed: canTogglePlayback ? onTogglePlayback : null,
            style: IconButton.styleFrom(
              fixedSize: const Size.square(66),
              backgroundColor: playColor,
              foregroundColor:
                  ThemeData.estimateBrightnessForColor(playColor!) ==
                      Brightness.dark
                  ? Colors.white
                  : Colors.black87,
            ),
            iconSize: 40,
            icon: Icon(
              state.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
            ),
          )
        else
          OutlinedButton(
            onPressed: canTogglePlayback ? onTogglePlayback : null,
            style: OutlinedButton.styleFrom(
              splashFactory: NoSplash.splashFactory,
              minimumSize: const Size(58, 58),
              shape: const CircleBorder(),
              foregroundColor: playerControlColor,
              disabledForegroundColor: disabledPlayerControlColor,
              side: BorderSide(
                color: canTogglePlayback
                    ? playerControlColor
                    : disabledPlayerControlColor,
                width: 2,
              ),
              padding: EdgeInsets.zero,
            ),
            child: Icon(
              state.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
              size: 40,
            ),
          ),
        PlayerCircleActionButton(
          icon: const Icon(Icons.skip_next_rounded),
          color: iconColor,
          onPressed: canGoNext ? onForward : null,
        ),
        PlayerCircleActionButton(
          icon: KubaiLineIcon(
            KubaiLineIcons.playlist,
            size: 24,
            interactive: state.hasQueue,
          ),
          color: iconColor,
          onPressed: state.hasQueue ? onOpenQueue : null,
        ),
      ],
    );
  }
}

class PlayerCircleActionButton extends StatelessWidget {
  const PlayerCircleActionButton({
    super.key,
    required this.icon,
    required this.color,
    required this.onPressed,
  });

  final Widget icon;
  final Color color;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      icon: icon,
      iconSize: 34,
      color: color,
      style: IconButton.styleFrom(
        minimumSize: const Size(56, 56),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }
}

class PlayerPlaybackStatusChip extends StatelessWidget {
  const PlayerPlaybackStatusChip({super.key, required this.state});

  final PlayerState state;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final String? label = _buildStatusLabel(state);
    if (label == null) {
      return const SizedBox.shrink();
    }

    final Color foreground = state.hasError
        ? colorScheme.error
        : colorScheme.primary.withValues(alpha: 0.88);

    return Align(
      alignment: Alignment.center,
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodySmall?.copyWith(
          color: foreground,
          fontWeight: FontWeight.w700,
          height: 1.3,
        ),
      ),
    );
  }

  String? _buildStatusLabel(PlayerState state) {
    return switch (state.statusHint) {
      PlayerStatusHint.resolvingAudio => '正在解析音频...',
      PlayerStatusHint.connectingStream => '正在连接播放流...',
      PlayerStatusHint.loadingCache => '正在加载缓存音频...',
      PlayerStatusHint.buffering => '缓冲中...',
      PlayerStatusHint.error => state.errorMessage ?? '播放失败，请稍后重试',
      null => null,
    };
  }
}
