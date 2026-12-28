import 'package:bilimusic/common/components/status_view.dart';
import 'package:bilimusic/common/util/player_util.dart';
import 'package:bilimusic/common/util/toast_util.dart';
import 'package:bilimusic/feature/fm/ui/fm_card.dart';
import 'package:bilimusic/feature/home/domain/music_ranking_item.dart';
import 'package:bilimusic/feature/home/logic/music_ranking_controller.dart';
import 'package:bilimusic/common/components/car/car_content_widgets.dart';
import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class CarHomePage extends ConsumerWidget {
  const CarHomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final ranking = ref.watch(musicRankingControllerProvider);
    return Column(
      children: <Widget>[
        const CarContentHeader(title: '为你推荐'),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () =>
                ref.read(musicRankingControllerProvider.notifier).refresh(),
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
                        Expanded(
                          child: Text(
                            '近期音乐榜',
                            style: theme.textTheme.titleLarge,
                          ),
                        ),
                        IconButton(
                          tooltip: '刷新排行榜',
                          constraints: const BoxConstraints(
                            minWidth: 56,
                            minHeight: 56,
                          ),
                          onPressed: ranking.isLoading
                              ? null
                              : () => ref
                                    .read(
                                      musicRankingControllerProvider.notifier,
                                    )
                                    .refresh(),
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
                      onRetry: () => ref
                          .read(musicRankingControllerProvider.notifier)
                          .refresh(),
                    ),
                  ),
                  data: (List<MusicRankingItem> items) {
                    if (items.isEmpty) {
                      return SliverToBoxAdapter(
                        child: StatusView(
                          title: '暂无排行榜内容',
                          icon: Icons.music_note_rounded,
                          onRetry: () => ref
                              .read(musicRankingControllerProvider.notifier)
                              .refresh(),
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
                          onTap: () =>
                              _play(context, ref, queue, index, '近期音乐榜'),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ],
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
