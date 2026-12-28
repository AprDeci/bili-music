import 'package:bilimusic/common/components/cached_image.dart';
import 'package:bilimusic/common/components/status_view.dart';
import 'package:bilimusic/common/util/player_util.dart';
import 'package:bilimusic/common/util/toast_util.dart';
import 'package:bilimusic/feature/fm/ui/fm_card.dart';
import 'package:bilimusic/feature/home/domain/music_ranking_item.dart';
import 'package:bilimusic/feature/home/logic/chart_selection.dart';
import 'package:bilimusic/feature/home/logic/qq_hot_chart.dart';
import 'package:bilimusic/feature/home/ui/components/chart_controls.dart';
import 'package:bilimusic/feature/home/logic/music_ranking_controller.dart';
import 'package:bilimusic/common/components/car/car_content_widgets.dart';
import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class CarHomePage extends ConsumerWidget {
  const CarHomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final qq = ref.watch(chartSelectionProvider) == ChartSource.qq;
    final selection = ref.read(chartSelectionProvider.notifier);
    final ranking = qq
        ? ref
              .watch(qqHotChartProvider)
              .whenData<Widget>(
                (tracks) => SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverList.builder(
                    itemCount: tracks.length,
                    itemBuilder: (context, index) {
                      final track = tracks[index];
                      return ListTile(
                        leading: CommonCachedImage(
                          imageUrl: track.coverUrl,
                          width: 56,
                          height: 56,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        title: Text(
                          track.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          track.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: Text('${index + 1}'),
                        onTap: () => playChartTrack(context, ref, track),
                      );
                    },
                  ),
                ),
              )
        : ref
              .watch(musicRankingControllerProvider)
              .whenData<Widget>((items) => _biliList(context, ref, items));
    return Column(
      children: <Widget>[
        const CarContentHeader(title: '为你推荐'),
        Expanded(
          child: RefreshIndicator(
            onRefresh: selection.refresh,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: <Widget>[
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(20, 0, 20, 16),
                    child: FmCard(car: true),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                    child: Row(
                      children: <Widget>[
                        const Expanded(child: ChartSelector()),
                        IconButton(
                          tooltip: '刷新排行榜',
                          constraints: const BoxConstraints(
                            minWidth: 56,
                            minHeight: 56,
                          ),
                          onPressed: ranking.isLoading
                              ? null
                              : selection.refresh,
                          icon: const Icon(Icons.refresh_rounded),
                        ),
                      ],
                    ),
                  ),
                ),
                ranking.when(
                  skipLoadingOnRefresh: false,
                  loading: () => const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.all(40),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  ),
                  error: (error, stackTrace) => SliverToBoxAdapter(
                    child: StatusView(
                      title: '排行榜加载失败',
                      imageAsset: 'assets/empty/network.webp',
                      onRetry: selection.refresh,
                    ),
                  ),
                  data: (list) => list,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _biliList(
    BuildContext context,
    WidgetRef ref,
    List<MusicRankingItem> items,
  ) {
    if (items.isEmpty) {
      return SliverToBoxAdapter(
        child: StatusView(
          title: '暂无排行榜内容',
          icon: Icons.music_note_rounded,
          onRetry: () =>
              ref.read(musicRankingControllerProvider.notifier).refresh(),
        ),
      );
    }
    final List<PlayableItem> queue = items
        .map((item) => item.toPlayableItem())
        .toList(growable: false);
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      sliver: SliverList.builder(
        itemCount: queue.length,
        itemBuilder: (context, index) => CarSongTile(
          item: queue[index],
          index: index,
          onTap: () => _play(context, ref, queue, index, '近期音乐榜'),
        ),
      ),
    );
  }

  Future<void> _play(
    BuildContext context,
    WidgetRef ref,
    List<PlayableItem> items,
    int index,
    String sourceLabel,
  ) async {
    try {
      await PlayerUtil.playQueueAndOpenPlayer(
        context,
        ref,
        items: items,
        startIndex: index,
        sourceLabel: sourceLabel,
      );
    } on Object {
      if (context.mounted) {
        ToastUtil.show('播放失败，请重试');
      }
    }
  }
}
