import 'package:bilimusic/common/util/format_util.dart';
import 'package:bilimusic/common/util/platform_util.dart';
import 'package:bilimusic/feature/updater/domain/update_release.dart';
import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:url_launcher/url_launcher.dart';

enum UpdateDialogAction { later, openReleasePage, downloadAndInstall }

/// 发现新版本时的弹窗；返回用户选择的动作，点击遮罩关闭时返回 null。
Future<UpdateDialogAction?> showUpdateDialog(
  BuildContext context, {
  required String currentVersion,
  required String latestVersion,
  required UpdateRelease release,
  required UpdateAsset? installAsset,
}) {
  final ThemeData theme = Theme.of(context);
  final String title = release.title.isEmpty
      ? '发现新版本 ${release.tagName}'
      : release.title;
  final String body = release.body.isEmpty ? '暂无更新说明' : release.body;

  return showDialog<UpdateDialogAction>(
    context: context,
    builder: (BuildContext context) {
      return AlertDialog(
        title: Text(title),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420, maxHeight: 420),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '当前版本 $currentVersion → $latestVersion',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                Text('更新内容', style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                _ReleaseNotes(body),
                if (installAsset != null) ...<Widget>[
                  const SizedBox(height: 12),
                  Text(
                    '安装包：${installAsset.name}'
                    '（${formatBytes(installAsset.sizeBytes)}）',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () =>
                Navigator.of(context).pop(UpdateDialogAction.later),
            child: const Text('稍后'),
          ),
          if (PlatformUtil.isMacOS &&
              installAsset != null &&
              release.htmlUrl.isNotEmpty)
            TextButton(
              onPressed: () =>
                  Navigator.of(context).pop(UpdateDialogAction.openReleasePage),
              child: const Text('手动下载'),
            ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(
              installAsset == null
                  ? UpdateDialogAction.openReleasePage
                  : UpdateDialogAction.downloadAndInstall,
            ),
            child: Text(installAsset == null ? '前往更新' : '下载更新'),
          ),
        ],
      );
    },
  );
}

class _ReleaseNotes extends StatelessWidget {
  const _ReleaseNotes(this.body);

  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final heading = theme.textTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.bold,
    );
    return SelectionArea(
      child: MarkdownBody(
        data: body,
        styleSheet: MarkdownStyleSheet.fromTheme(theme).copyWith(
          h1: heading,
          h2: heading,
          h3: theme.textTheme.titleSmall,
          p: theme.textTheme.bodyMedium,
          listIndent: 20,
          blockquotePadding: const EdgeInsets.all(10),
          blockquoteDecoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        imageBuilder: (_, _, alt) => Text(alt ?? ''),
        onTapLink: (_, href, _) async {
          final uri = Uri.tryParse(href ?? '');
          if (uri == null ||
              uri.host.isEmpty ||
              (uri.scheme != 'https' && uri.scheme != 'http')) {
            return;
          }
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        },
      ),
    );
  }
}
