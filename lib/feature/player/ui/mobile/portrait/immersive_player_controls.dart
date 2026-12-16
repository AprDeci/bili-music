import 'package:bilimusic/common/components/queue_mode_icon.dart';
import 'package:bilimusic/core/theme/theme_colors.dart';
import 'package:bilimusic/feature/player/domain/player_state.dart';
import 'package:bilimusic/feature/player/logic/player_progress_provider.dart';
import 'package:bilimusic/feature/player/logic/utils/player_progress_ui_helpers.dart';
import 'package:bilimusic/feature/player/ui/components/player_controls.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ImmersivePlayerProgressHost extends ConsumerWidget {
  const ImmersivePlayerProgressHost({
    super.key,
    required this.state,
    required this.onChanged,
  });

  final PlayerState state;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PlayerProgressSnapshot progress = resolvePlayerProgressSnapshot(
      ref.watch(playerProgressProvider),
      state,
    );
    final ThemeData theme = Theme.of(context);
    final Color neutralColor = neutralColorOf(context);

    return PlayerProgressSection(
      key: ValueKey<String?>(state.currentItem?.stableId),
      position: progress.position,
      duration: progress.duration,
      isReady: progress.isReady,
      chapters: state.chapters,
      onChanged: onChanged,
      trackEdgeInset: 0,
      timeLabelStyle: theme.textTheme.labelMedium?.copyWith(
        color: theme.colorScheme.onSurface.withValues(alpha: 0.76),
        fontWeight: FontWeight.w400,
        fontSize: 12,
      ),
      sliderTheme: SliderTheme.of(context).copyWith(
        trackHeight: 5,
        trackShape: const RoundedRectSliderTrackShape(),
        inactiveTrackColor: neutralColor.withValues(alpha: 0.27),
        activeTrackColor: Colors.white,
        thumbColor: neutralColor,
        thumbShape: SliderComponentShape.noThumb,
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
        overlayColor: neutralColor.withValues(alpha: 0.14),
      ),
    );
  }
}

class ImmersivePlayerTransportControls extends StatelessWidget {
  const ImmersivePlayerTransportControls({
    super.key,
    required this.state,
    required this.onToggleQueueMode,
    required this.onBackward,
    required this.onTogglePlayback,
    required this.onForward,
    required this.onOpenQueue,
  });

  final PlayerState state;
  final VoidCallback onToggleQueueMode;
  final VoidCallback onBackward;
  final VoidCallback onTogglePlayback;
  final VoidCallback onForward;
  final VoidCallback onOpenQueue;

  @override
  Widget build(BuildContext context) {
    final bool canTogglePlayback = state.hasQueue && !state.isLoading;
    final bool canGoPrevious = state.isReady && state.hasPrevious;
    final bool canGoNext =
        state.isReady &&
        (state.queueMode == PlayerQueueMode.singleRepeat || state.hasNext);
    final Color secondary = Colors.white.withValues(alpha: 0.72);

    Widget action(
      Widget icon,
      String tooltip,
      VoidCallback? onPressed, {
      double size = 26,
      Color color = Colors.white,
      AlignmentGeometry alignment = Alignment.center,
    }) => Expanded(
      child: IconButton(
        onPressed: onPressed,
        alignment: alignment,
        tooltip: tooltip,
        icon: icon,
        iconSize: size,
        color: color,
        disabledColor: Colors.white.withValues(alpha: 0.38),
        padding: EdgeInsets.zero,
      ),
    );

    return Row(
      children: <Widget>[
        action(
          queueModeIcon(state.queueMode),
          '播放模式',
          state.hasQueue ? onToggleQueueMode : null,
          color: secondary,
          alignment: AlignmentDirectional.centerStart,
        ),
        action(
          const Icon(Icons.fast_rewind_rounded),
          '上一首',
          canGoPrevious ? onBackward : null,
          size: 42,
          alignment: const AlignmentDirectional(-0.8, 0),
        ),
        action(
          Icon(
            state.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
          ),
          state.isPlaying ? '暂停' : '播放',
          canTogglePlayback ? onTogglePlayback : null,
          size: 60,
        ),
        action(
          const Icon(Icons.fast_forward_rounded),
          '下一首',
          canGoNext ? onForward : null,
          size: 42,
          alignment: const AlignmentDirectional(0.8, 0),
        ),
        action(
          const Icon(Icons.queue_music_rounded),
          '播放队列',
          state.hasQueue ? onOpenQueue : null,
          color: secondary,
          alignment: AlignmentDirectional.centerEnd,
        ),
      ],
    );
  }
}
