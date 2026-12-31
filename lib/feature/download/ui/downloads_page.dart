import 'package:bilimusic/common/components/bottom_page_spacer.dart';
import 'package:bilimusic/common/components/cached_image.dart';
import 'package:bilimusic/common/components/selectable_auto_scroll_list_view.dart';
import 'package:bilimusic/common/components/status_view.dart';
import 'package:bilimusic/common/util/format_util.dart';
import 'package:bilimusic/common/util/player_util.dart';
import 'package:bilimusic/common/util/toast_util.dart';
import 'package:bilimusic/core/layout/app_layout.dart';
import 'package:bilimusic/feature/download/data/audio_export.dart';
import 'package:bilimusic/feature/download/domain/download_task.dart';
import 'package:bilimusic/feature/download/domain/downloaded_track.dart';
import 'package:bilimusic/feature/download/logic/download_controller.dart';
import 'package:bilimusic/feature/metadata/data/metadata_cache_repository.dart';
import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kubai_icons/line.dart';
import 'package:lottie/lottie.dart';

class DownloadsPage extends ConsumerStatefulWidget {
  const DownloadsPage({super.key});

  @override
  ConsumerState<DownloadsPage> createState() => _DownloadsPageState();
}

class _DownloadsPageState extends ConsumerState<DownloadsPage> {
  Set<String> _selectedIds = <String>{};
  bool _selectionMode = false;
  bool _busy = false;
  bool _exporting = false;
  bool get _canExport => defaultTargetPlatform == TargetPlatform.android;

  void _setSelectionMode(bool enabled) {
    setState(() {
      _selectionMode = enabled;
      if (!enabled) {
        _selectedIds = <String>{};
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(
      downloadControllerProvider.select(
        (state) => (
          state.queueRevision,
          state.tracks,
          state.totalBytes,
          state.errorMessage,
        ),
      ),
    );
    final DownloadState state = ref.read(downloadControllerProvider);
    ref.listen(downloadControllerProvider.select((state) => state.tracks), (
      _,
      next,
    ) {
      if (!_selectionMode) return;
      final Set<String> availableIds = next
          .map((DownloadedTrack track) => track.contentId)
          .toSet();
      setState(() {
        _selectedIds = _selectedIds.intersection(availableIds);
        if (availableIds.isEmpty) {
          _selectionMode = false;
        }
      });
    });
    final bool desktop = AppLayoutScope.of(context) == AppLayout.desktop;
    int pausedCount = 0;
    int failedCount = 0;
    for (final task in state.tasks.values) {
      if (task.status == DownloadTaskStatus.paused) pausedCount++;
      if (task.status == DownloadTaskStatus.failed) failedCount++;
    }
    final int activeCount = state.tasks.length - pausedCount - failedCount;
    final summary = <String>[
      if (activeCount > 0) '正在下载 $activeCount 首歌曲',
      if (pausedCount > 0) '已暂停 $pausedCount 首歌曲',
      if (failedCount > 0) '$failedCount 首歌曲下载失败',
    ];

    return Scaffold(
      appBar: desktop ? null : AppBar(title: const Text('离线下载')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (desktop)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
              child: Text(
                '离线下载',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          if (state.errorMessage != null)
            ListTile(
              leading: const KubaiLineIcon(KubaiLineIcons.circleAlert),
              title: Text(state.errorMessage!),
            ),
          if (summary.isNotEmpty)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 14),
              leading: activeCount > 0
                  ? ExcludeSemantics(
                      child: ColorFiltered(
                        colorFilter: ColorFilter.mode(
                          Theme.of(context).colorScheme.onSurfaceVariant,
                          BlendMode.srcIn,
                        ),
                        child: Lottie.asset(
                          'assets/lottie/download_v2.json',
                          width: 24,
                          height: 24,
                          animate: !MediaQuery.disableAnimationsOf(context),
                          repeat: true,
                          errorBuilder: (context, error, stackTrace) =>
                              const KubaiLineIcon(
                                KubaiLineIcons.circleArrowDown,
                              ),
                        ),
                      ),
                    )
                  : KubaiLineIcon(
                      pausedCount > 0
                          ? KubaiLineIcons.pause
                          : KubaiLineIcons.circleAlert,
                    ),
              title: Text(summary.first),
              subtitle: summary.length > 1
                  ? Text(summary.skip(1).join(' · '))
                  : null,
              trailing: const KubaiLineIcon(KubaiLineIcons.chevronRight),
              onTap: () =>
                  context.push('${GoRouterState.of(context).uri.path}/queue'),
            ),
          if (state.tracks.isNotEmpty) _buildToolbar(state),
          if (_exporting) const LinearProgressIndicator(),
          Expanded(
            child: state.tracks.isEmpty && state.tasks.isEmpty
                ? const StatusView(
                    imageAsset: 'assets/empty/downloads.webp',
                    title: '还没有下载的歌曲',
                  )
                : IgnorePointer(
                    ignoring: _busy,
                    child:
                        SelectableAutoScrollListView<DownloadedTrack, String>(
                          items: state.tracks,
                          itemKeyOf: (DownloadedTrack track) => track.contentId,
                          selectedKeys: _selectedIds,
                          multiSelectEnabled: _selectionMode,
                          onMultiSelectModeChanged: _setSelectionMode,
                          onSelectionChanged: (Set<String> ids) =>
                              setState(() => _selectedIds = ids),
                          onItemTap: (DownloadedTrack track) => _playFrom(
                            state.tracks,
                            state.tracks.indexOf(track),
                          ),
                          padding: EdgeInsets.zero,
                          footer: const BottomPageSpacer(),
                          titleBuilder: (context, track, itemState) =>
                              Text(track.title),
                          itemBuilder: (context, track, itemState) =>
                              _buildTrackTile(track, itemState, desktop),
                          selectionItemBuilder: (context, track, itemState) =>
                              _buildTrackTile(track, itemState, desktop),
                        ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildToolbar(DownloadState state) {
    final bool allSelected = _selectedIds.length == state.tracks.length;
    final List<DownloadedTrack> selected = state.tracks
        .where((track) => _selectedIds.contains(track.contentId))
        .toList(growable: false);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              _selectionMode
                  ? '已选 ${_selectedIds.length} 项'
                  : '已下载 ${state.tracks.length} 首 · ${formatBytes(state.totalBytes)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
          if (_selectionMode) ...<Widget>[
            TextButton(
              onPressed: _busy
                  ? null
                  : () => setState(() {
                      _selectedIds = allSelected
                          ? <String>{}
                          : state.tracks
                                .map((DownloadedTrack track) => track.contentId)
                                .toSet();
                    }),
              child: Text(allSelected ? '取消全选' : '全选'),
            ),
            if (_canExport)
              IconButton(
                tooltip: '导出所选音频',
                onPressed: _busy || selected.isEmpty
                    ? null
                    : () => _export(selected),
                icon: const KubaiLineIcon(KubaiLineIcons.share),
              ),
            IconButton(
              tooltip: '删除所选下载',
              onPressed: _busy || selected.isEmpty
                  ? null
                  : () => _confirmDelete(selected),
              color: Theme.of(context).colorScheme.error,
              icon: const KubaiLineIcon(KubaiLineIcons.trash),
            ),
            IconButton(
              tooltip: '退出批量操作',
              onPressed: _busy ? null : () => _setSelectionMode(false),
              icon: const KubaiLineIcon(KubaiLineIcons.x),
            ),
          ] else ...<Widget>[
            IconButton(
              tooltip: '多选',
              onPressed: _busy ? null : () => _setSelectionMode(true),
              icon: const KubaiLineIcon(KubaiLineIcons.listChecks),
            ),
            IconButton(
              tooltip: '清空下载',
              onPressed: _busy
                  ? null
                  : () => _confirmDelete(state.tracks, clearAll: true),
              icon: const KubaiLineIcon(KubaiLineIcons.listX),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTrackTile(
    DownloadedTrack track,
    SelectableListItemState<DownloadedTrack, String> state,
    bool desktop,
  ) {
    return _DownloadedTrackTile(
      track: track,
      desktop: desktop,
      selected: state.selected,
      selectionMode: state.multiSelectEnabled,
      index: state.index,
      onTap: state.handleTap,
      onLongPress: state.enterMultiSelectAndToggle,
      onToggle: state.toggleSelected,
    );
  }

  Future<void> _playFrom(List<DownloadedTrack> tracks, int index) async {
    final List<PlayableItem> items = tracks
        .map((DownloadedTrack track) => track.toPlayableItem())
        .toList(growable: false);
    await PlayerUtil.playQueueAndOpenPlayer(
      context,
      ref,
      items: items,
      startIndex: index,
      sourceLabel: '离线下载',
    );
  }

  Future<void> _export(List<DownloadedTrack> tracks) async {
    if (_busy || tracks.isEmpty) return;
    setState(() {
      _busy = true;
      _exporting = true;
    });
    try {
      final int? count = await exportAudio(
        tracks,
        (id) => ref
            .read(metadataCacheRepositoryProvider)
            .getCachedMetadataByContentId(id),
      );
      if (!mounted || count == null) return;
      final int failed = tracks.length - count;
      if (failed == 0) {
        _setSelectionMode(false);
        ToastUtil.show('已导出 $count 首音频');
      } else {
        ToastUtil.show('已导出 $count 首，$failed 首失败，请检查文件、目录权限和存储空间');
      }
    } on Object {
      if (mounted) ToastUtil.show('导出失败，请重新选择可写目录');
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _exporting = false;
        });
      }
    }
  }

  Future<void> _confirmDelete(
    List<DownloadedTrack> tracks, {
    bool clearAll = false,
  }) async {
    if (_busy || tracks.isEmpty) {
      return;
    }
    setState(() => _busy = true);
    try {
      final bool? confirmed = await showDialog<bool>(
        context: context,
        builder: (BuildContext context) => AlertDialog(
          title: Text(clearAll ? '清空下载' : '删除下载'),
          content: Text(
            clearAll
                ? '将删除全部已下载的歌曲文件，确认继续？'
                : '将删除所选的 ${tracks.length} 首歌曲文件，确认继续？',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('取消'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error,
                foregroundColor: Theme.of(context).colorScheme.onError,
              ),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(clearAll ? '清空' : '删除'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) {
        return;
      }
      final DownloadController controller = ref.read(
        downloadControllerProvider.notifier,
      );
      for (final DownloadedTrack track in tracks) {
        await controller.removeTrack(track);
      }
      if (mounted) {
        _setSelectionMode(false);
        ToastUtil.show(clearAll ? '已清空下载' : '已删除 ${tracks.length} 首下载');
      }
    } on Object {
      if (mounted) {
        ToastUtil.show('删除下载失败，请重试');
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }
}

class _DownloadedTrackTile extends StatelessWidget {
  const _DownloadedTrackTile({
    required this.track,
    required this.desktop,
    required this.selected,
    required this.selectionMode,
    required this.index,
    required this.onTap,
    required this.onLongPress,
    required this.onToggle,
  });

  final DownloadedTrack track;
  final bool desktop;
  final bool selected;
  final bool selectionMode;
  final int index;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final List<String> subtitleParts = <String>[
      if (track.author.trim().isNotEmpty) track.author,
      if (track.qualityLabel?.trim().isNotEmpty ?? false) track.qualityLabel!,
      formatBytes(track.byteLength),
    ];

    return Material(
      color: Colors.transparent,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14),
        shape: desktop
            ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(4))
            : null,
        tileColor: desktop && index.isOdd
            ? Color.alphaBlend(
                const Color(0xFFBDBDBD).withValues(alpha: 0.1),
                colors.surface,
              )
            : null,
        leading: CommonCachedImage(
          imageUrl: track.coverUrl,
          width: 44,
          height: 44,
          fit: BoxFit.cover,
          borderRadius: BorderRadius.circular(desktop ? 14 : 8),
          fallbackIcon: KubaiLineIcons.music,
          iconColor: colors.primary,
          backgroundColor: colors.primary.withValues(alpha: 0.14),
        ),
        title: Text(
          track.title.isEmpty ? '未命名歌曲' : track.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: desktop ? FontWeight.w400 : FontWeight.w500,
          ),
        ),
        subtitle: Text(
          subtitleParts.join(' · '),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colors.onSurfaceVariant,
            height: 1.5,
          ),
        ),
        trailing: selectionMode
            ? Checkbox(
                value: selected,
                semanticLabel: '选择 ${track.title}',
                onChanged: (_) => onToggle(),
              )
            : null,
        selected: selected,
        onTap: onTap,
        onLongPress: onLongPress,
      ),
    );
  }
}
