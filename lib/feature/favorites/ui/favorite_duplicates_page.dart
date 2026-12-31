import 'package:bilimusic/common/components/status_view.dart';
import 'package:bilimusic/common/util/toast_util.dart';
import 'package:bilimusic/core/layout/shell_content_insets.dart';
import 'package:bilimusic/feature/favorites/domain/favorite_collection.dart';
import 'package:bilimusic/feature/favorites/domain/favorite_entry.dart';
import 'package:bilimusic/feature/favorites/logic/favorite_collection_entries.dart';
import 'package:bilimusic/feature/favorites/logic/favorite_duplicates.dart';
import 'package:bilimusic/feature/favorites/logic/favorites_controller.dart';
import 'package:bilimusic/feature/player/logic/player_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kubai_icons/line.dart';

class FavoriteDuplicatesPage extends ConsumerWidget {
  const FavoriteDuplicatesPage({super.key, required this.collectionId});

  final String collectionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final collection = ref.watch(
      favoriteCollectionDetailProvider(collectionId),
    );
    if (collection == null || collection.isSpoken) {
      return Scaffold(
        appBar: AppBar(title: const Text('重复歌曲')),
        body: StatusView(
          icon: KubaiLineIcons.folderX,
          title: collection == null ? '歌单不存在' : '有声节目歌单不支持歌曲查重',
        ),
      );
    }
    return _FavoriteDuplicatesResults(
      key: ValueKey(collectionId),
      collection: collection,
    );
  }
}

class _FavoriteDuplicatesResults extends ConsumerStatefulWidget {
  const _FavoriteDuplicatesResults({super.key, required this.collection});
  final FavoriteCollection collection;

  @override
  ConsumerState<_FavoriteDuplicatesResults> createState() => _DuplicatesState();
}

class _DuplicatesState extends ConsumerState<_FavoriteDuplicatesResults> {
  final selected = <String>{};
  List<DuplicateGroup>? groups;
  String? error;
  bool removing = false;
  FavoriteCollection get collection => widget.collection;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _scan();
    });
  }

  Future<void> _scan() async {
    setState(() {
      error = null;
      groups = null;
      selected.clear();
    });
    try {
      final id = collection.id;
      if (collection.isRemote) {
        final result = await ref
            .read(favoritesControllerProvider.notifier)
            .syncRemoteCollectionIfStale(id, force: true);
        if (!mounted) return;
        if (result != RemoteCollectionSyncResult.completed) {
          setState(() => error = '网络歌单同步未完成，请重试');
          return;
        }
      }
      final entries = await ref.read(
        favoriteCollectionEntriesProvider(id).future,
      );
      if (!mounted) return;
      final subscription = ref.listenManual(
        collectionMetadataProvider(id).future,
        (_, _) {},
      );
      final metadata = await subscription.read().whenComplete(
        subscription.close,
      );
      if (!mounted) return;
      if (!collection.isReadOnly) {
        final members = ref
            .read(favoritesControllerProvider)
            .membershipsForCollection(id);
        final ids = members.map((m) => m.itemId).toSet();
        if (ids.length != entries.length ||
            entries.any((e) => !ids.contains(e.itemId))) {
          setState(() => error = '歌单未完整加载，请重试');
          return;
        }
      }
      final found = findDuplicates(entries, metadata);
      if (collection.isRemote) {
        found.removeWhere(
          (group) =>
              group.entries.map((e) => e.aid).toSet().length !=
              group.entries.length,
        );
      }
      setState(() => groups = found);
    } on Object {
      if (mounted) setState(() => error = '读取歌单失败，请重试');
    }
  }

  Future<void> _remove() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('移除已选歌曲？'),
        content: Text(
          '将从“${collection.name}”移除 ${selected.length} 项。${collection.isRemote ? '这会同步取消 B 站收藏夹中整个视频的收藏，包括所有分 P。' : '其他歌单不受影响。'}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('确认移除'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => removing = true);
    var count = 0;
    try {
      final controller = ref.read(favoritesControllerProvider.notifier);
      for (final group in groups!) {
        final keep = group.entries.where((e) => !selected.contains(e.itemId));
        for (final item in group.entries.where(
          (e) => selected.contains(e.itemId),
        )) {
          if (!mounted) return;
          final state = ref.read(favoritesControllerProvider);
          bool present(FavoriteEntry e) => state.isItemInCollection(
            collectionId: collection.id,
            itemId: e.itemId,
          );
          if (!present(item) ||
              !keep.any(
                (e) =>
                    present(e) && (!collection.isRemote || e.aid != item.aid),
              )) {
            continue;
          }
          if (await controller.removeFromCollection(
            collectionId: collection.id,
            itemId: item.itemId,
          )) {
            count++;
          }
        }
      }
    } on Object {
      if (!mounted) return;
      setState(() => error = '移除中断，已移除 $count / ${selected.length} 项');
    }
    if (!mounted) return;
    setState(() => removing = false);
    if (count != selected.length) {
      setState(() => error ??= '仅移除 $count / ${selected.length} 项，请重新检查歌单');
      return;
    }
    Navigator.pop(context);
    ToastUtil.show('已移除 $count 项');
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !removing,
      child: Scaffold(
        appBar: AppBar(title: const Text('重复歌曲')),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: _buildBody(context),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final results = groups;
    final theme = Theme.of(context);
    return error != null
        ? Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(error!),
                TextButton(onPressed: _scan, child: const Text('重新检查')),
              ],
            ),
          )
        : results == null
        ? const Center(child: CircularProgressIndicator())
        : results.isEmpty
        ? const Center(child: Text('未发现重复歌曲'))
        : Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '共 ${results.length} 组 · ${results.fold<int>(0, (n, g) => n + g.entries.length)} 首',
                        style: theme.textTheme.titleSmall,
                      ),
                    ),
                    if (!collection.isReadOnly)
                      TextButton(
                        onPressed: removing
                            ? null
                            : () => setState(() {
                                selected.clear();
                                for (final group in results) {
                                  if (group.label == '高度重复' ||
                                      group.label == '完全重复') {
                                    selected.addAll(
                                      group.entries
                                          .skip(1)
                                          .map((e) => e.itemId),
                                    );
                                  }
                                }
                              }),
                        child: const Text('智能选择'),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: results.length,
                  itemBuilder: (_, index) {
                    final group = results[index];
                    final last =
                        group.entries
                            .where((e) => !selected.contains(e.itemId))
                            .length ==
                        1;
                    return Card(
                      margin: const EdgeInsets.fromLTRB(12, 0, 12, 14),
                      elevation: 0,
                      child: Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    group.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleMedium,
                                  ),
                                ),
                                Text(
                                  group.label,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          for (final entry in group.entries)
                            ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                              horizontalTitleGap: 4,
                              leading: collection.isReadOnly
                                  ? null
                                  : Checkbox(
                                      semanticLabel:
                                          '移除 ${entry.title}，${entry.author}',
                                      value: selected.contains(entry.itemId),
                                      onChanged:
                                          removing ||
                                              last &&
                                                  !selected.contains(
                                                    entry.itemId,
                                                  )
                                          ? null
                                          : (checked) => setState(() {
                                              if (checked == true) {
                                                selected.add(entry.itemId);
                                              } else {
                                                selected.remove(entry.itemId);
                                              }
                                            }),
                                    ),
                              title: Text(
                                entry.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyMedium,
                              ),
                              subtitle: Text(
                                [
                                  entry.author,
                                  if (entry.pageTitle?.isNotEmpty == true)
                                    entry.pageTitle!,
                                  if (entry.durationText != null)
                                    entry.durationText!,
                                ].join(' · '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: _Preview(
                                entry: entry,
                                collection: collection,
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              if (!collection.isReadOnly)
                SafeArea(
                  top: false,
                  minimum: EdgeInsets.only(
                    bottom: ShellContentInsets.bottomOf(context),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        TextButton(
                          onPressed: removing || selected.isEmpty
                              ? null
                              : () => setState(selected.clear),
                          child: const Text('取消选择'),
                        ),
                        const Spacer(),
                        FilledButton(
                          onPressed: removing || selected.isEmpty
                              ? null
                              : _remove,
                          child: Text(
                            removing ? '移除中…' : '移除已选 (${selected.length})',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
  }
}

class _Preview extends ConsumerWidget {
  const _Preview({required this.entry, required this.collection});
  final FavoriteEntry entry;
  final FavoriteCollection collection;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = entry.toPlayableItem(collection: collection);
    final playing = ref.watch(
      playerControllerProvider.select(
        (s) => s.isPlaying && s.currentItem?.stableId == item.stableId,
      ),
    );
    return IconButton(
      tooltip: playing ? '暂停' : '试听',
      icon: Icon(
        playing ? Icons.pause_circle_outline : Icons.play_circle_outline,
      ),
      onPressed: () async {
        try {
          final player = ref.read(playerControllerProvider.notifier);
          final state = ref.read(playerControllerProvider);
          if (state.currentItem?.stableId == item.stableId) {
            await player.togglePlayback();
            return;
          }
          final index = state.queue.indexWhere(
            (e) => e.stableId == item.stableId,
          );
          if (index >= 0) {
            await player.skipToQueueIndex(index);
          } else {
            await player.enqueue([item]);
            if (!context.mounted) return;
            final next = ref
                .read(playerControllerProvider)
                .queue
                .indexWhere((e) => e.stableId == item.stableId);
            if (next >= 0) await player.skipToQueueIndex(next);
          }
        } on Object {
          ToastUtil.show('试听失败，请重试');
        }
      },
    );
  }
}
