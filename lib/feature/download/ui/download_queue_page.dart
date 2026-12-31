import 'package:bilimusic/common/components/bottom_page_spacer.dart';
import 'package:bilimusic/common/components/cached_image.dart';
import 'package:bilimusic/common/components/status_view.dart';
import 'package:bilimusic/common/util/format_util.dart';
import 'package:bilimusic/common/util/toast_util.dart';
import 'package:bilimusic/core/layout/app_layout.dart';
import 'package:bilimusic/feature/download/domain/download_task.dart';
import 'package:bilimusic/feature/download/logic/download_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kubai_icons/line.dart';

class DownloadQueuePage extends ConsumerWidget {
  const DownloadQueuePage({super.key});

  Future<void> _setPaused(
    WidgetRef ref,
    bool paused, [
    String? contentId,
  ]) async {
    try {
      final controller = ref.read(downloadControllerProvider.notifier);
      if (contentId == null) {
        await (paused ? controller.pauseAll() : controller.resumeAll());
      } else {
        await (paused
            ? controller.pause(contentId)
            : controller.resume(contentId));
      }
    } on Object {
      ToastUtil.show(paused ? '暂停下载失败，请重试' : '继续下载失败，请重试');
    }
  }

  Future<void> _cancel(WidgetRef ref, String contentId) async {
    try {
      await ref.read(downloadControllerProvider.notifier).cancel(contentId);
    } on Object {
      ToastUtil.show('取消下载失败，请重试');
    }
  }

  Future<void> _retry(WidgetRef ref, String contentId) async {
    try {
      final bool queued = await ref
          .read(downloadControllerProvider.notifier)
          .retry(contentId);
      ToastUtil.show(queued ? '已加入下载队列' : '已下载或正在下载');
    } on Object {
      ToastUtil.show('重试下载失败，请重试');
    }
  }

  Future<void> _retryFailed(WidgetRef ref) async {
    try {
      final int count = await ref
          .read(downloadControllerProvider.notifier)
          .retryFailed();
      ToastUtil.show(count > 0 ? '已加入 $count 首歌曲到下载队列' : '没有可重试的下载');
    } on Object {
      ToastUtil.show('重试下载失败，请重试');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(
      downloadControllerProvider.select(
        (state) => (state.queueRevision, state.errorMessage),
      ),
    );
    final DownloadState state = ref.read(downloadControllerProvider);
    final taskIds = state.tasks.keys.toList(growable: false);
    final statuses = state.tasks.values.map((task) => task.status).toSet();
    final bool desktop = AppLayoutScope.of(context) == AppLayout.desktop;
    final actions = <Widget>[
      if (statuses.contains(DownloadTaskStatus.running) ||
          statuses.contains(DownloadTaskStatus.queued))
        IconButton(
          tooltip: '全部暂停',
          onPressed: () => _setPaused(ref, true),
          icon: const Icon(Icons.pause_rounded),
        ),
      if (statuses.contains(DownloadTaskStatus.paused))
        IconButton(
          tooltip: '全部继续',
          onPressed: () => _setPaused(ref, false),
          icon: const Icon(Icons.play_arrow_rounded),
        ),
      if (statuses.contains(DownloadTaskStatus.failed))
        TextButton(
          onPressed: () => _retryFailed(ref),
          child: const Text('重试失败项'),
        ),
    ];

    return Scaffold(
      appBar: desktop
          ? null
          : AppBar(title: const Text('正在下载'), actions: actions),
      body: Column(
        children: <Widget>[
          if (desktop)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 14, 4),
              child: Row(
                children: <Widget>[
                  const BackButton(),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      '正在下载',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  ...actions,
                ],
              ),
            ),
          Expanded(
            child: taskIds.isEmpty
                ? StatusView(
                    icon: state.errorMessage == null
                        ? KubaiLineIcons.circleCheck
                        : KubaiLineIcons.circleAlert,
                    title: state.errorMessage ?? '暂无下载任务',
                  )
                : ListView.builder(
                    padding: EdgeInsets.zero,
                    itemCount: taskIds.length + 1,
                    itemBuilder: (BuildContext context, int index) {
                      if (index == taskIds.length) {
                        return const BottomPageSpacer();
                      }
                      final String id = taskIds[index];
                      final String contentId = state.tasks[id]!.contentId;
                      return _DownloadTaskTile(
                        taskId: id,
                        onCancel: () => _cancel(ref, contentId),
                        onRetry: () => _retry(ref, contentId),
                        onPauseChanged: (paused) =>
                            _setPaused(ref, paused, contentId),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _DownloadTaskTile extends ConsumerWidget {
  const _DownloadTaskTile({
    required this.taskId,
    required this.onCancel,
    required this.onRetry,
    required this.onPauseChanged,
  });

  final String taskId;
  final VoidCallback onCancel;
  final VoidCallback onRetry;
  final ValueChanged<bool> onPauseChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DownloadTask? task = ref.watch(
      downloadControllerProvider.select((state) => state.taskFor(taskId)),
    );
    if (task == null) return const SizedBox.shrink();
    final ThemeData theme = Theme.of(context);
    final bool failed = task.status == DownloadTaskStatus.failed;
    final bool paused = task.status == DownloadTaskStatus.paused;
    final double? progress = task.progress;
    final String partTitle = task.item.pageTitle?.trim() ?? '';
    final String title = <String>[
      task.item.title.isEmpty ? '未命名歌曲' : task.item.title,
      if ((task.item.page ?? 1) > 1 || partTitle.isNotEmpty)
        'P${task.item.page ?? 1}${partTitle.isEmpty ? '' : ' $partTitle'}',
    ].join(' · ');
    final String status = switch (task.status) {
      DownloadTaskStatus.queued => '等待下载',
      DownloadTaskStatus.running =>
        task.errorMessage ??
            (progress == null
                ? '下载中'
                : '下载中 ${(progress * 100).toStringAsFixed(0)}%'),
      DownloadTaskStatus.paused => '已暂停',
      DownloadTaskStatus.failed => '下载失败',
    };
    final String bytes = task.totalBytes > 0
        ? '${formatBytes(task.receivedBytes)} / ${formatBytes(task.totalBytes)}'
        : formatBytes(task.receivedBytes);

    return ListTile(
      key: ValueKey<String>(task.contentId),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      leading: CommonCachedImage(
        imageUrl: task.item.coverUrl,
        width: 44,
        height: 44,
        fit: BoxFit.cover,
        borderRadius: BorderRadius.circular(8),
        fallbackIcon: KubaiLineIcons.music,
      ),
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.titleSmall,
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(task.item.author, maxLines: 1, overflow: TextOverflow.ellipsis),
          Text('$status · $bytes', style: theme.textTheme.bodySmall),
          if (failed && (task.errorMessage?.isNotEmpty ?? false))
            Text(
              task.errorMessage!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          if (task.status == DownloadTaskStatus.running ||
              (paused && progress != null))
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 4,
                semanticsLabel: '${task.item.title}下载进度',
              ),
            ),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (failed)
            IconButton(
              tooltip: '重试下载',
              icon: const KubaiLineIcon(KubaiLineIcons.rotateCw),
              onPressed: onRetry,
            )
          else
            IconButton(
              tooltip: paused ? '继续下载' : '暂停下载',
              icon: Icon(
                paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
              ),
              onPressed: () => onPauseChanged(!paused),
            ),
          IconButton(
            tooltip: '取消下载',
            icon: const KubaiLineIcon(KubaiLineIcons.x),
            onPressed: onCancel,
          ),
        ],
      ),
    );
  }
}
