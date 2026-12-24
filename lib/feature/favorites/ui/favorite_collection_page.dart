import 'dart:async';

import 'package:bilimusic/common/components/bottom_page_spacer.dart';
import 'package:bilimusic/common/components/cached_image.dart';
import 'package:bilimusic/common/components/status_view.dart';
import 'package:bilimusic/common/logger.dart';
import 'package:bilimusic/common/util/player_util.dart';
import 'package:bilimusic/common/util/toast_util.dart';
import 'package:bilimusic/feature/download/logic/download_controller.dart';
import 'package:bilimusic/feature/favorites/domain/favorite_collection.dart';
import 'package:bilimusic/feature/favorites/domain/favorite_entry.dart';
import 'package:bilimusic/feature/favorites/domain/favorites_state.dart';
import 'package:bilimusic/feature/favorites/domain/remote_collection_sync_state.dart';
import 'package:bilimusic/feature/favorites/logic/favorite_collection_entries.dart';
import 'package:bilimusic/feature/favorites/logic/favorite_entry_search.dart';
import 'package:bilimusic/feature/favorites/logic/remote_collection_sync_controller.dart';
import 'package:bilimusic/feature/favorites/logic/favorites_controller.dart';
import 'package:bilimusic/feature/favorites/logic/favorites_view_mode_logic.dart';
import 'package:bilimusic/feature/favorites/ui/components/collection_kind_tag.dart';
import 'package:bilimusic/feature/favorites/ui/components/favorite_collection_items_list.dart';
import 'package:bilimusic/feature/favorites/ui/components/favorite_collection_search_field.dart';
import 'package:bilimusic/feature/favorites/ui/components/favorite_entry_subtitle.dart';
import 'package:bilimusic/feature/favorites/ui/components/favorite_duplicates_button.dart';
import 'package:bilimusic/feature/favorites/ui/components/favorite_sort_button.dart';
import 'package:bilimusic/feature/favorites/ui/components/favorite_current_track_overlay.dart';
import 'package:bilimusic/feature/favorites/ui/components/favorited_seasons_list.dart';
import 'package:bilimusic/feature/favorites/ui/components/favorites_metadata_toolbar_buttons.dart';
import 'package:bilimusic/feature/favorites/ui/components/remote_collection_sync_status_bar.dart';
import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:bilimusic/feature/player/logic/player_controller.dart';
import 'package:bilimusic/feature/player/ui/components/player_collection_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class FavoriteCollectionPage extends ConsumerStatefulWidget {
  const FavoriteCollectionPage({super.key, required this.collectionId});

  static final AppLogger _logger = AppLogger('FavoriteCollectionPage');

  final String collectionId;

  @override
  ConsumerState<FavoriteCollectionPage> createState() =>
      _FavoriteCollectionPageState();
}

class _FavoriteCollectionPageState
    extends ConsumerState<FavoriteCollectionPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String? _scrollToItemId;
  int _scrollRequest = 0;
  Set<String> _selectedItemIds = <String>{};
  bool _selectionMode = false;
  int _selectionRevision = 0;

  @override
  void initState() {
    super.initState();
    _scheduleSync();
  }

  @override
  void didUpdateWidget(covariant FavoriteCollectionPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.collectionId != widget.collectionId) {
      _resetSearchState();
      _scrollToItemId = null;
      _scrollRequest = 0;
      _selectedItemIds = <String>{};
      _selectionMode = false;
      _selectionRevision++;
      _scheduleSync();
    }
  }

  RemoteCollectionSyncState get _syncState =>
      ref.watch(remoteCollectionSyncControllerProvider(widget.collectionId));

  Future<void> _triggerSync({bool force = false}) {
    return ref
        .read(
          remoteCollectionSyncControllerProvider(widget.collectionId).notifier,
        )
        .sync(force: force);
  }

  Future<void> _forceSync() => _triggerSync(force: true);

  void _scheduleSync() {
    final String collectionId = widget.collectionId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || widget.collectionId != collectionId) {
        return;
      }
      unawaited(_triggerSync());
    });
  }

  @override
  void deactivate() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _resetSearchState();
    });
    super.deactivate();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _updateSearchQuery(String value) {
    setState(() {
      _searchQuery = value;
    });
  }

  void _clearSearchQuery() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
    });
  }

  void _resetSearchState() {
    if (_searchQuery.isEmpty && _searchController.text.isEmpty) {
      return;
    }

    _searchController.clear();
    setState(() {
      _searchQuery = '';
    });
  }

  void _locateCurrentItem(String itemId) {
    FocusScope.of(context).unfocus();
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _scrollToItemId = itemId;
      _scrollRequest++;
    });
  }

  void _setSelectionMode(bool enabled) {
    setState(() {
      _selectionMode = enabled;
      _selectionRevision++;
      if (!enabled) {
        _selectedItemIds = <String>{};
      }
    });
  }

  void _setSelectedItemIds(Set<String> itemIds) {
    setState(() {
      _selectedItemIds = itemIds;
      _selectionRevision++;
    });
  }

  List<FavoriteEntry> _selectedItems(List<FavoriteEntry> items) {
    return items
        .where((FavoriteEntry item) => _selectedItemIds.contains(item.itemId))
        .toList(growable: false);
  }

  Future<void> _addSelectedItems(
    FavoriteCollection collection,
    List<FavoriteEntry> items,
  ) async {
    final int selectionRevision = _selectionRevision;
    final List<PlayableItem> selectedItems = _selectedItems(items)
        .map(
          (FavoriteEntry item) => item.toPlayableItem(collection: collection),
        )
        .toList(growable: false);
    if (selectedItems.isEmpty) {
      return;
    }

    final bool? added = await showPlayerCollectionItemsSheet(
      context: context,
      items: selectedItems,
    );
    if (added == true && mounted && selectionRevision == _selectionRevision) {
      _setSelectionMode(false);
    }
  }

  Future<void> _downloadSelectedItems(
    FavoriteCollection collection,
    List<FavoriteEntry> items,
  ) async {
    final int selectionRevision = _selectionRevision;
    final List<PlayableItem> selectedItems = _selectedItems(items)
        .map(
          (FavoriteEntry item) => item.toPlayableItem(collection: collection),
        )
        .toList(growable: false);
    if (selectedItems.isEmpty) {
      return;
    }
    try {
      final int count = await ref
          .read(downloadControllerProvider.notifier)
          .downloadAll(selectedItems);
      if (mounted && widget.collectionId == collection.id) {
        if (selectionRevision == _selectionRevision) _setSelectionMode(false);
        ToastUtil.show(count > 0 ? '已加入 $count 首歌曲到下载队列' : '已下载或正在下载');
      }
    } on Object {
      if (mounted && widget.collectionId == collection.id) {
        ToastUtil.show('加入下载队列失败，请重试');
      }
    }
  }

  Future<void> _deleteSelectedItems({
    required FavoriteCollection collection,
    required List<FavoriteEntry> items,
  }) async {
    final int selectionRevision = _selectionRevision;
    final List<FavoriteEntry> selectedItems = _selectedItems(items);
    if (selectedItems.isEmpty) {
      return;
    }

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('删除收藏'),
          content: Text(
            '确定从“${collection.name}”移除 ${selectedItems.length} 项吗？',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('删除'),
            ),
          ],
        );
      },
    );
    if (confirmed != true ||
        !mounted ||
        selectionRevision != _selectionRevision) {
      return;
    }

    final FavoritesController controller = ref.read(
      favoritesControllerProvider.notifier,
    );
    int removedCount = 0;
    for (final FavoriteEntry item in selectedItems) {
      final bool removed = await controller.removeFromCollection(
        collectionId: collection.id,
        itemId: item.itemId,
      );
      if (removed) {
        removedCount++;
      }
    }

    if (!mounted || widget.collectionId != collection.id) {
      return;
    }
    if (selectionRevision == _selectionRevision) _setSelectionMode(false);
    ToastUtil.show(
      removedCount == selectedItems.length
          ? '已移除 $removedCount 项'
          : '已移除 $removedCount / ${selectedItems.length} 项',
    );
  }

  @override
  Widget build(BuildContext context) {
    final FavoritesState state = ref.watch(favoritesControllerProvider);
    final FavoriteCollection? collection = _findCollection(state);
    if (collection == null) {
      return _buildMissingCollectionPage();
    }

    final FavoriteCollection resolvedCollection = collection;
    final entriesProvider = sortedCollectionEntriesProvider(
      resolvedCollection.id,
    );
    final AsyncValue<List<FavoriteEntry>> entries = ref.watch(entriesProvider);
    final List<FavoriteEntry> items = entries.value ?? const <FavoriteEntry>[];
    final List<FavoriteEntry> visibleItems = filterFavoriteEntries(
      items,
      _searchQuery,
    );
    return _buildPage(
      collection: resolvedCollection,
      items: items,
      visibleItems: visibleItems,
      entries: entries,
    );
  }

  FavoriteCollection? _findCollection(FavoritesState state) {
    for (final FavoriteCollection collection in state.collections) {
      if (collection.id == widget.collectionId) {
        return collection;
      }
    }
    return null;
  }

  Widget _buildMissingCollectionPage() {
    return Scaffold(
      appBar: AppBar(title: const Text('歌单')),
      body: const StatusView(icon: Icons.folder_off_outlined, title: '歌单不存在'),
    );
  }

  Widget _buildPage({
    required FavoriteCollection collection,
    required List<FavoriteEntry> items,
    required List<FavoriteEntry> visibleItems,
    required AsyncValue<List<FavoriteEntry>> entries,
  }) {
    final bool showLikedTabs = collection.isLikedCollection;

    return DefaultTabController(
      length: showLikedTabs ? 2 : 1,
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Flexible(
                child: Text(
                  collection.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              CollectionKindTag(kind: collection.kind),
            ],
          ),
          bottom: showLikedTabs
              ? const TabBar(
                  tabs: <Widget>[
                    Tab(text: '歌曲'),
                    Tab(text: '合集'),
                  ],
                )
              : null,
        ),
        body: showLikedTabs
            ? TabBarView(
                children: <Widget>[
                  _buildSongsBody(collection, items, visibleItems, entries),
                  const FavoritedSeasonsList(),
                ],
              )
            : _buildSongsBody(collection, items, visibleItems, entries),
      ),
    );
  }

  Widget _buildSongsBody(
    FavoriteCollection collection,
    List<FavoriteEntry> items,
    List<FavoriteEntry> visibleItems,
    AsyncValue<List<FavoriteEntry>> entries,
  ) {
    return FavoriteCurrentTrackOverlay(
      items: items,
      selectionMode: _selectionMode,
      onLocate: _locateCurrentItem,
      child: Column(
        children: <Widget>[
          RemoteCollectionSyncStatusBar(status: _syncState.status),
          Expanded(
            child: _buildCollectionItemsContent(
              collection,
              items,
              visibleItems,
              entries,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCollectionItemsContent(
    FavoriteCollection collection,
    List<FavoriteEntry> items,
    List<FavoriteEntry> visibleItems,
    AsyncValue<List<FavoriteEntry>> entries,
  ) {
    if (!entries.hasValue && entries.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (!entries.hasValue && entries.hasError) {
      return StatusView(
        icon: Icons.error_outline_rounded,
        iconColor: Theme.of(context).colorScheme.error,
        title: '加载歌单失败',
        onRetry: () =>
            ref.invalidate(favoriteCollectionEntriesProvider(collection.id)),
      );
    }
    if (items.isEmpty && _syncState.hasFailed) {
      return StatusView(
        imageAsset: 'assets/empty/network.webp',
        title: '网络歌单同步失败',
        isRetrying: _syncState.isSyncing,
        onRetry: _forceSync,
      );
    }
    if (items.isEmpty) {
      return _buildEmptyCollectionState(collection);
    }
    return Column(
      children: <Widget>[
        _buildItemsToolbar(collection, visibleItems),
        Expanded(
          child: visibleItems.isEmpty
              ? _buildSearchEmptyState(context, collection.isRemote)
              : _buildItemsList(collection, visibleItems),
        ),
      ],
    );
  }

  Widget _buildItemsToolbar(
    FavoriteCollection collection,
    List<FavoriteEntry> visibleItems,
  ) {
    if (_selectionMode) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
        child: _FavoriteBatchActionBar(
          selectedCount: _selectedItemIds.length,
          allSelected: visibleItems.every(
            (item) => _selectedItemIds.contains(item.itemId),
          ),
          onToggleAll: () => _setSelectedItemIds(
            visibleItems.every((item) => _selectedItemIds.contains(item.itemId))
                ? <String>{}
                : visibleItems.map((item) => item.itemId).toSet(),
          ),
          onAdd: () => _addSelectedItems(collection, visibleItems),
          onDownload: () => _downloadSelectedItems(collection, visibleItems),
          onDelete: () =>
              _deleteSelectedItems(collection: collection, items: visibleItems),
          onExit: () => _setSelectionMode(false),
        ),
      );
    }

    final bool isSpoken = collection.isSpoken;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
      child: Row(
        children: <Widget>[
          Expanded(
            child: FavoriteCollectionSearchField(
              controller: _searchController,
              query: _searchQuery,
              onChanged: _updateSearchQuery,
              onClear: _clearSearchQuery,
            ),
          ),
          if (!isSpoken) ...<Widget>[
            const SizedBox(width: 6),
            MetadataViewModeButton(
              viewMode: ref.watch(
                favoritesViewModeLogicProvider(collection.id),
              ),
              onPressed: () => ref
                  .read(favoritesViewModeLogicProvider(collection.id).notifier)
                  .toggle(),
            ),
            const SizedBox(width: 2),
            MetadataBackfillButton(
              items: visibleItems.map(
                (item) => item.toPlayableItem(collection: collection),
              ),
            ),
          ],
          FavoriteSortButton(collection: collection),
          if (!isSpoken) FavoriteDuplicatesButton(collection: collection),
        ],
      ),
    );
  }

  Widget _buildItemsList(
    FavoriteCollection collection,
    List<FavoriteEntry> visibleItems,
  ) {
    return FavoriteCollectionItemsList(
      key: ValueKey<String>(collection.id),
      items: visibleItems,
      scrollToKey: _scrollToItemId,
      scrollRequest: _scrollRequest,
      footer: const BottomPageSpacer(),
      selectedItemIds: _selectedItemIds,
      selectionMode: _selectionMode,
      onSelectionModeChanged: _setSelectionMode,
      onSelectionChanged: _setSelectedItemIds,
      viewMode: ref.watch(effectiveFavoritesViewModeProvider(collection.id)),
      onRefresh: collection.isRemote ? _forceSync : null,
      onTapItem: (int itemIndex, FavoriteEntry item) async {
        await _playCollectionItem(
          context,
          ref,
          collection: collection,
          entries: visibleItems,
          item: item,
          index: itemIndex,
        );
      },
      onPlayItem: (int itemIndex, FavoriteEntry item) async {
        await _playCollectionItem(
          context,
          ref,
          collection: collection,
          entries: visibleItems,
          item: item,
          index: itemIndex,
        );
      },
      onMoreItem: (int itemIndex, FavoriteEntry item) async {
        await _showItemActionSheet(
          context,
          ref,
          collection: collection,
          item: item,
        );
      },
    );
  }

  Widget _buildEmptyCollectionState(FavoriteCollection collection) {
    final Widget list = CustomScrollView(
      physics: collection.isRemote
          ? const AlwaysScrollableScrollPhysics()
          : null,
      slivers: <Widget>[
        SliverStatusView(
          child: StatusView(
            imageAsset: collection.isLikedCollection
                ? 'assets/empty/favorites.webp'
                : 'assets/empty/playlist.webp',
            title: '这个歌单还是空的',
          ),
        ),
      ],
    );
    return collection.isRemote
        ? RefreshIndicator(onRefresh: _forceSync, child: list)
        : list;
  }

  Widget _buildSearchEmptyState(BuildContext context, bool isRemote) {
    final Widget list = CustomScrollView(
      physics: isRemote ? const AlwaysScrollableScrollPhysics() : null,
      slivers: <Widget>[
        SliverStatusView(
          child: StatusView(
            icon: Icons.search_off_rounded,
            title: '没有结果？前往在线搜索试试',
            actions: <Widget>[
              TextButton.icon(
                onPressed: () => context.go('/search'),
                label: const Text('搜索'),
              ),
            ],
          ),
        ),
      ],
    );
    return isRemote
        ? RefreshIndicator(onRefresh: _forceSync, child: list)
        : list;
  }

  Future<void> _playCollectionItem(
    BuildContext context,
    WidgetRef ref, {
    required FavoriteCollection collection,
    required List<FavoriteEntry> entries,
    required FavoriteEntry item,
    required int index,
  }) async {
    final List<PlayableItem> queueItems = entries
        .map((entry) => entry.toPlayableItem(collection: collection))
        .toList(growable: false);
    final PlayableItem playableItem = item.toPlayableItem(
      collection: collection,
    );
    final int stableIndex = queueItems.indexWhere(
      (PlayableItem candidate) =>
          candidate.stableId == playableItem.stableId ||
          candidate.stableId == item.itemId,
    );
    if (stableIndex >= 0) {
      index = stableIndex;
    }
    if (index < 0 || index >= queueItems.length) return;
    FavoriteCollectionPage._logger.d(
      '[FavoriteDebug] tapPlay | collection=${collection.name}, '
      'index=$index, queueLength=${queueItems.length}, '
      'itemStableId=${queueItems[index].stableId}, '
      'itemTitle=${queueItems[index].title}',
    );
    if (!context.mounted) {
      return;
    }
    await PlayerUtil.playQueueAndOpenPlayer(
      context,
      ref,
      items: queueItems,
      startIndex: index,
      sourceLabel: collection.name,
    );
  }

  Future<void> _showItemActionSheet(
    BuildContext context,
    WidgetRef ref, {
    required FavoriteCollection collection,
    required FavoriteEntry item,
  }) async {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final PlayableItem playableItem = item.toPlayableItem(
      collection: collection,
    );

    await showModalBottomSheet<void>(
      useRootNavigator: true,
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: colorScheme.surface,
      builder: (BuildContext sheetContext) {
        final double bottomInset = MediaQuery.of(sheetContext)
            .viewInsets
            .bottom;

        return SafeArea(
          child: SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 24 + bottomInset),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  ListTile(
                    contentPadding: const EdgeInsets.fromLTRB(14, 0, 14, 20),
                    leading: CommonCachedImage(
                      imageUrl: item.coverUrl,
                      width: 44,
                      height: 44,
                      fit: BoxFit.cover,
                      borderRadius: BorderRadius.circular(14),
                      fallbackIcon: Icons.music_note_rounded,
                      iconColor: colorScheme.primary,
                      backgroundColor: colorScheme.primary.withValues(
                        alpha: 0.14,
                      ),
                    ),
                    title: Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    subtitle: Text(
                      buildFavoriteEntrySubtitle(item),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(height: 2),
                  _FavoriteActionTile(
                    icon: Icons.heart_broken_rounded,
                    title: '取消收藏',
                    onTap: () async {
                      Navigator.of(sheetContext).pop();
                      final bool removed = await ref
                          .read(favoritesControllerProvider.notifier)
                          .removeFromCollection(
                            collectionId: collection.id,
                            itemId: item.itemId,
                          );
                      if (!context.mounted) {
                        return;
                      }
                      ToastUtil.show(
                        removed ? '已从“${collection.name}”移除' : '取消收藏失败',
                      );
                    },
                  ),
                  _FavoriteActionTile(
                    icon: Icons.playlist_add_rounded,
                    title: '加到歌单',
                    onTap: () async {
                      Navigator.of(sheetContext).pop();
                      await showPlayerCollectionSheet(
                        context: context,
                        item: playableItem,
                      );
                    },
                  ),
                  _FavoriteActionTile(
                    icon: Icons.download_rounded,
                    title: '下载',
                    onTap: () async {
                      Navigator.of(sheetContext).pop();
                      try {
                        final bool queued = await ref
                            .read(downloadControllerProvider.notifier)
                            .download(playableItem);
                        if (context.mounted) {
                          ToastUtil.show(queued ? '已加入下载队列' : '已下载或正在下载');
                        }
                      } on Object {
                        if (context.mounted) {
                          ToastUtil.show('加入下载队列失败，请重试');
                        }
                      }
                    },
                  ),
                  _FavoriteActionTile(
                    icon: Icons.person_rounded,
                    title: '查看UP主',
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      _openOwnerPage(context, item);
                    },
                  ),
                  _FavoriteActionTile(
                    icon: Icons.bar_chart_rounded,
                    title: '统计',
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      if (context.mounted) {
                        context.push('/statistics/song', extra: playableItem);
                      }
                    },
                  ),
                  _FavoriteActionTile(
                    icon: Icons.skip_next_rounded,
                    title: '下一首播放',
                    onTap: () async {
                      Navigator.of(sheetContext).pop();
                      await ref
                          .read(playerControllerProvider.notifier)
                          .playNext(playableItem);
                      if (!context.mounted) {
                        return;
                      }
                      ToastUtil.show('已加入下一首');
                    },
                  ),
                  _FavoriteActionTile(
                    icon: Icons.library_add_rounded,
                    title: '添加全部分P',
                    onTap: () async {
                      Navigator.of(sheetContext).pop();
                      await _enqueueAllParts(
                        context,
                        ref,
                        playableItem: playableItem,
                      );
                    },
                  ),
                  _FavoriteActionTile(
                    icon: Icons.share_rounded,
                    title: '分享',
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      ToastUtil.show('分享功能暂未开放');
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _enqueueAllParts(
    BuildContext context,
    WidgetRef ref, {
    required PlayableItem playableItem,
  }) async {
    try {
      final int addedCount = await PlayerUtil.enqueueAllParts(
        ref,
        playableItem,
      );
      if (!context.mounted) {
        return;
      }
      ToastUtil.show(addedCount > 0 ? '已加入 $addedCount 个分P' : '全部分P已在播放队列中');
    } on Object catch (error) {
      if (!context.mounted) {
        return;
      }
      ToastUtil.show('操作失败: $error');
    }
  }

  void _openOwnerPage(BuildContext context, FavoriteEntry item) {
    final int? ownerMid = item.ownerMid;
    if (ownerMid == null || ownerMid <= 0) {
      ToastUtil.show('暂无UP主信息');
      return;
    }
    context.push('/up/$ownerMid');
  }
}

class _FavoriteBatchActionBar extends StatelessWidget {
  const _FavoriteBatchActionBar({
    required this.selectedCount,
    required this.allSelected,
    required this.onToggleAll,
    required this.onAdd,
    required this.onDownload,
    required this.onDelete,
    required this.onExit,
  });

  final int selectedCount;
  final bool allSelected;
  final VoidCallback onToggleAll;
  final VoidCallback onAdd;
  final VoidCallback onDownload;
  final VoidCallback onDelete;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final bool hasSelection = selectedCount > 0;

    return Wrap(
      alignment: WrapAlignment.end,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        Text(
          '已选 $selectedCount 项',
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        TextButton(
          onPressed: onToggleAll,
          child: Text(allSelected ? '取消全选' : '全选'),
        ),
        IconButton(
          tooltip: '添加到歌单',
          onPressed: hasSelection ? onAdd : null,
          icon: const Icon(Icons.playlist_add_rounded),
        ),
        IconButton(
          tooltip: '下载所选歌曲',
          onPressed: hasSelection ? onDownload : null,
          icon: const Icon(Icons.download_rounded),
        ),
        IconButton(
          tooltip: '删除',
          onPressed: hasSelection ? onDelete : null,
          color: colorScheme.error,
          icon: const Icon(Icons.delete_outline_rounded),
        ),
        IconButton(
          tooltip: '退出批量操作',
          onPressed: onExit,
          icon: const Icon(Icons.close_rounded),
        ),
      ],
    );
  }
}

class _FavoriteActionTile extends StatelessWidget {
  const _FavoriteActionTile({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      onTap: onTap,
    );
  }
}
