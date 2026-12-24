import 'package:bilimusic/common/util/player_util.dart';
import 'package:bilimusic/common/util/toast_util.dart';
import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:bilimusic/feature/up/logic/up_page_controller.dart';
import 'package:bilimusic/feature/up/logic/up_video_queue.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class UpVideoPlayback extends ConsumerStatefulWidget {
  const UpVideoPlayback({super.key, required this.mid, required this.builder});

  final int mid;
  final Widget Function(
    bool isPreparing,
    Future<void> Function({PlayableItem? startItem}) play,
  )
  builder;

  @override
  ConsumerState<UpVideoPlayback> createState() => _UpVideoPlaybackState();
}

class _UpVideoPlaybackState extends ConsumerState<UpVideoPlayback> {
  bool _isPreparing = false;

  Future<void> _play({PlayableItem? startItem}) async {
    if (_isPreparing) return;
    final mid = widget.mid;
    final state = ref.read(upPageControllerProvider(mid)).asData?.value;
    if (state == null || state.videos.isEmpty || state.isRefreshing) return;
    setState(() => _isPreparing = true);

    try {
      final queue = await collectUpVideoQueue(
        repository: ref.read(biliUpRepositoryProvider),
        mid: mid,
        state: state,
        isActive: () => mounted && widget.mid == mid,
        startItem: startItem,
      );
      if (!mounted || widget.mid != mid) return;
      if (queue == null) {
        ToastUtil.show('投稿列表已更新，请重试');
        return;
      }
      await PlayerUtil.playQueueAndOpenPlayer(
        context,
        ref,
        items: queue.items,
        startIndex: queue.startIndex,
        sourceLabel: state.profile?.name ?? queue.items.first.author,
      );
    } on Object {
      if (mounted && widget.mid == mid) {
        ToastUtil.show('投稿队列加载失败，请重试');
      }
    } finally {
      if (mounted) setState(() => _isPreparing = false);
    }
  }

  @override
  Widget build(BuildContext context) => widget.builder(_isPreparing, _play);
}
