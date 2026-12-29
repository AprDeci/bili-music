import 'package:bilimusic/common/components/cached_image.dart';
import 'package:bilimusic/common/util/toast_util.dart';
import 'package:bilimusic/feature/daily/logic/daily_controller.dart';
import 'package:bilimusic/feature/favorites/domain/favorite_collection.dart';
import 'package:bilimusic/feature/favorites/logic/favorite_entry_metadata.dart';
import 'package:bilimusic/feature/fm/logic/fm_controller.dart';
import 'package:bilimusic/feature/home/ui/components/recommendation_card.dart';
import 'package:bilimusic/feature/player/logic/player_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class DailyCard extends ConsumerStatefulWidget {
  const DailyCard({super.key, this.car = false});

  final bool car;

  @override
  ConsumerState<DailyCard> createState() => _DailyCardState();
}

class _DailyCardState extends ConsumerState<DailyCard>
    with WidgetsBindingObserver {
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = TickerMode.valuesOf(context).enabled;
    if (visible && !_visible) {
      ref.read(dailyControllerProvider.notifier).checkDay();
    }
    _visible = visible;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(dailyControllerProvider.notifier).checkDay();
    }
  }

  @override
  Widget build(BuildContext context) {
    final daily = ref.watch(dailyControllerProvider);
    final first = daily.tracks.firstOrNull;
    final date = daily.date ?? DateTime.now();
    String? artwork;
    if (first != null) {
      final cached = ref.watch(favoriteEntryMetadataProvider(first.contentId));
      artwork = cached.asData?.value?.albumArtUrl?.trim();
      if (!cached.isLoading && (artwork == null || artwork.isEmpty)) {
        artwork = ref.watch(fmPreviewCoverProvider(first)).asData?.value;
      }
    }
    final cover = artwork == null || artwork.isEmpty
        ? first?.coverUrl
        : artwork;
    return RecommendationCard(
      car: widget.car,
      title: '每日推荐',
      label: first != null
          ? '${daily.tracks.length} 首歌曲'
          : daily.busy
          ? '正在挑选歌曲…'
          : '暂无推荐',
      tooltip: '播放每日推荐',
      loading: first == null && daily.busy,
      onTap: () {
        ref.read(dailyControllerProvider.notifier).checkDay();
        if (first == null) {
          ToastUtil.show(daily.error ?? '正在挑选歌曲…');
          return;
        }
        context.push(
          '/profile/favorites/${FavoriteCollection.dailyCollectionId}',
        );
      },
      onPlay: first == null
          ? null
          : () async {
              try {
                await ref
                    .read(playerControllerProvider.notifier)
                    .setQueue(daily.tracks, sourceLabel: '每日推荐');
              } on Object {
                if (context.mounted) ToastUtil.show('播放失败，请重试');
              }
            },
      artwork: (width, height) => Stack(
        fit: StackFit.expand,
        children: [
          CommonCachedImage(
            imageUrl: cover,
            width: width,
            height: height,
            placeholder: const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFFF9865), Color(0xFFAC365B)],
                ),
              ),
            ),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x33000000), Color(0x99000000)],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(width * .1),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    date.day.toString().padLeft(2, '0'),
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: width * .52,
                      height: 1,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    '${date.month} 月',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: width * .12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
