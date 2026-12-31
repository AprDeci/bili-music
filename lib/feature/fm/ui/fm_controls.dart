import 'package:bilimusic/common/components/bar_icon_button.dart';
import 'package:bilimusic/feature/fm/logic/fm_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kubai_icons/line.dart';

class FmDislikeButton extends ConsumerWidget {
  const FmDislikeButton({
    super.key,
    this.iconSize = 26,
    this.color,
    this.bar = false,
    this.barSize = 30,
  });

  final double iconSize;
  final Color? color;
  final bool bar;
  final double barSize;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (active, busy) = ref.watch(
      fmControllerProvider.select((fm) => (fm.active, fm.busy)),
    );
    if (!active) return const SizedBox.shrink();
    final VoidCallback? onPressed = busy
        ? null
        : ref.read(fmControllerProvider.notifier).dislike;
    if (bar) {
      return BarIconButton(
        width: barSize,
        height: barSize,
        tooltip: '不喜欢',
        icon: const KubaiLineIcon(KubaiLineIcons.thumbsDown),
        onPressed: onPressed,
      );
    }
    return IconButton(
      tooltip: '不喜欢',
      onPressed: onPressed,
      color: color,
      iconSize: iconSize,
      icon: const KubaiLineIcon(KubaiLineIcons.thumbsDown),
    );
  }
}
