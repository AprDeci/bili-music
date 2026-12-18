import 'dart:io';

import 'package:bilimusic/common/util/toast_util.dart';
import 'package:bilimusic/feature/updater/data/debug_update_download.dart';
import 'package:bilimusic/feature/updater/domain/update_release.dart';
import 'package:bilimusic/feature/updater/logic/updater_controller.dart';
import 'package:bilimusic/feature/updater/ui/update_dialog.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

Future<void> showDebugUpdatePreview(
  BuildContext context, {
  required bool failDownload,
}) async {
  if (!kDebugMode) {
    return;
  }

  final UpdaterController updater = ProviderScope.containerOf(
    context,
    listen: false,
  ).read(updaterControllerProvider.notifier);
  final String scenario = failDownload ? '模拟下载失败' : '下载本地测试文件';
  final UpdateDialogAction? action = await showUpdateDialog(
    context,
    currentVersion: '1.0.0',
    latestVersion: '1.0.1',
    release: UpdateRelease(
      tagName: 'v1.0.1',
      title: '测试：发现新版本',
      body:
          '''
## 播放体验

- 新增 **逐字歌词**，可在 `播放设置` 中开启。
- 切换歌曲时，保留当前播放队列的位置。

## 问题修复

- 修复横屏下专辑封面显示不全的问题。

> 这是示例更新日志。点击「下载更新」将$scenario，**不会启动安装**。

[查看历史版本](https://github.com/AprDeci/bili-music/releases)''',
      htmlUrl: '',
    ),
    installAsset: const UpdateAsset(
      name: DebugUpdateDownload.fileName,
      downloadUrl: '',
      sizeBytes: DebugUpdateDownload.sizeBytes,
    ),
  );
  if (action != UpdateDialogAction.downloadAndInstall || !context.mounted) {
    return;
  }

  try {
    final Directory cache = await getTemporaryDirectory();
    final Directory directory = await cache.createTemp('update-test-');
    try {
      await DebugUpdateDownload.run(
        failDownload: failDownload,
        download: (UpdateAsset asset) =>
            updater.debugDownload(asset, directory: directory),
      );
    } finally {
      await directory.delete(recursive: true);
    }
  } on Object catch (error) {
    ToastUtil.show('测试下载失败：$error');
  }
}
