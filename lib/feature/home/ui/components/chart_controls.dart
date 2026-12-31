import 'package:bilimusic/common/util/player_util.dart';
import 'package:bilimusic/common/util/toast_util.dart';
import 'package:bilimusic/core/layout/app_layout.dart';
import 'package:bilimusic/feature/home/domain/chart_track.dart';
import 'package:bilimusic/feature/home/logic/netease_hot_chart.dart';
import 'package:bilimusic/feature/home/logic/qq_hot_chart.dart';
import 'package:bilimusic/feature/home/logic/chart_selection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ChartSelector extends ConsumerWidget {
  const ChartSelector({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(chartSelectionProvider);
    final matching = ref.watch(chartMatchesProvider) != null;
    final theme = Theme.of(context);
    final mobile = AppLayoutScope.of(context) == AppLayout.mobile;
    final selectedWeight = mobile ? FontWeight.w600 : FontWeight.w800;
    final normalWeight = mobile ? FontWeight.w400 : FontWeight.w500;
    return Wrap(
      spacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final source in ChartSource.values)
          TextButton(
            onPressed: () =>
                ref.read(chartSelectionProvider.notifier).select(source),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              foregroundColor: selected == source
                  ? theme.colorScheme.primary
                  : theme.colorScheme.onSurfaceVariant,
              textStyle: theme.textTheme.titleMedium?.copyWith(
                fontWeight: selected == source ? selectedWeight : normalWeight,
              ),
            ),
            child: Text(source.label),
          ),
        if (matching)
          const SizedBox.square(
            dimension: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              semanticsLabel: '正在匹配歌曲',
            ),
          ),
      ],
    );
  }
}

AsyncValue<List<ChartTrack>> watchExternalChart(
  WidgetRef ref,
  ChartSource source,
) => source == ChartSource.netease
    ? ref.watch(neteaseHotChartProvider)
    : ref.watch(qqHotChartProvider);

Future<void> playChartTrack(
  BuildContext context,
  WidgetRef ref,
  ChartTrack track,
) async {
  void report(String message) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  final source = ref.read(chartSelectionProvider);
  await ref.read(chartMatchesProvider.notifier).matchLatest(track, (
    item,
  ) async {
    if (!context.mounted) return;
    if (item == null) {
      report('未找到《${track.title}》的匹配视频');
      return;
    }
    try {
      await PlayerUtil.playItemAndOpenPlayer(
        context,
        ref,
        item: item,
        sourceLabel: source.label,
      );
    } on Object {
      if (context.mounted) ToastUtil.show('播放失败，请重试');
    }
  }, () => report('搜索失败，请稍后重试'));
}
