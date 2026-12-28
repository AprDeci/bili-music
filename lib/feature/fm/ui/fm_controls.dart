import 'package:bilimusic/feature/fm/logic/fm_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
