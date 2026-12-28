import 'package:bilimusic/feature/fm/logic/fm_controller.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class FmCard extends ConsumerWidget {
  const FmCard({super.key, this.car = false});

  final bool car;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(fmControllerProvider);
    final controller = ref.read(fmControllerProvider.notifier);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final playLabel = state.hasSession ? '继续播放' : '开始播放';
    return Material(
      color: colors.secondaryContainer,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: state.busy ? null : () => controller.start(),
        onLongPress: kDebugMode
            ? () => showDialog<void>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('私人 FM 调试'),
                  scrollable: true,
                  content: Consumer(
                    builder: (context, ref, _) => SelectableText(
                      ref.watch(fmControllerProvider).diagnostics,
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('关闭'),
                    ),
                  ],
                ),
              )
            : null,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
          child: Row(
            children: [
              Icon(
                Icons.radio_rounded,
                color: colors.onSecondaryContainer,
                size: car ? 40 : 28,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '私人 FM',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: colors.onSecondaryContainer,
                      ),
                    ),
                    Text(
                      state.busy ? '准备中…' : playLabel,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSecondaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: '换一批',
                iconSize: car ? 30 : 24,
                color: colors.onSecondaryContainer,
                style: IconButton.styleFrom(
                  minimumSize: Size.square(car ? 60 : 48),
                ),
                onPressed: state.busy
                    ? null
                    : () => controller.start(refresh: true),
                icon: const Icon(Icons.refresh_rounded),
              ),
              IgnorePointer(
                child: SizedBox.square(
                  dimension: car ? 60 : 48,
                  child: Center(
                    child: state.busy
                        ? const SizedBox.square(
                            dimension: 22,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            Icons.play_circle_fill_rounded,
                            size: car ? 48 : 36,
                            color: colors.onSecondaryContainer,
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class FmFeedbackControls extends ConsumerWidget {
  const FmFeedbackControls({super.key, this.compact = false, this.car = false});

  final bool compact;
  final bool car;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(fmControllerProvider);
    if (!state.active) return const SizedBox.shrink();
    final controller = ref.read(fmControllerProvider.notifier);
    final more = state.boosted ? '已多推' : '多推';
    final icon = state.boosted
        ? Icons.thumb_up_rounded
        : Icons.thumb_up_outlined;
    final style = TextButton.styleFrom(
      minimumSize: Size(64, car ? 56 : 40),
      textStyle: car ? Theme.of(context).textTheme.titleMedium : null,
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: compact
          ? [
              IconButton(
                tooltip: '不感兴趣',
                onPressed: state.busy ? null : controller.dislike,
                icon: const Icon(Icons.not_interested_rounded, size: 21),
              ),
              IconButton(
                tooltip: more,
                onPressed: state.busy || state.boosted ? null : controller.more,
                icon: Icon(
                  icon,
                  size: 21,
                  color: state.boosted
                      ? Theme.of(context).colorScheme.primary
                      : null,
                ),
              ),
            ]
          : [
              TextButton.icon(
                style: style,
                onPressed: state.busy ? null : controller.dislike,
                icon: const Icon(Icons.not_interested_rounded),
                label: const Text('不感兴趣'),
              ),
              const SizedBox(width: 12),
              TextButton.icon(
                style: style,
                onPressed: state.busy || state.boosted ? null : controller.more,
                icon: Icon(icon),
                label: Text(more),
              ),
            ],
    );
  }
}
