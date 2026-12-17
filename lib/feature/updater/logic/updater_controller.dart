import 'dart:async';
import 'dart:io';

import 'package:bilimusic/common/logger.dart';
import 'package:bilimusic/common/util/toast_util.dart';
import 'package:bilimusic/core/window/desktop_app_lifecycle.dart';
import 'package:bilimusic/feature/updater/data/update_installer.dart';
import 'package:bilimusic/feature/updater/data/update_progress_reporter.dart';
import 'package:bilimusic/feature/updater/data/update_repository.dart';
import 'package:bilimusic/feature/updater/data/windows_update_service.dart';
import 'package:bilimusic/feature/updater/domain/update_release.dart';
import 'package:bilimusic/feature/updater/domain/updater_state.dart';
import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'updater_controller.g.dart';

@riverpod
UpdateRepository updateRepository(Ref ref) => UpdateRepository();

@Riverpod(keepAlive: true)
WindowsUpdateService windowsUpdateService(Ref ref) {
  final service = WindowsUpdateService();
  ref.onDispose(service.dispose);
  return service;
}

@Riverpod(keepAlive: true)
class UpdaterController extends _$UpdaterController {
  static const Duration _reportInterval = Duration(milliseconds: 500);

  final AppLogger _logger = AppLogger('UpdaterController');

  DateTime _lastReportAt = DateTime.fromMillisecondsSinceEpoch(0);
  int _lastReportPercent = -1;

  @override
  UpdaterState build() => const UpdaterState();

  Future<void> downloadWindows(UpdateAsset asset) async {
    if (state.isBusy) return;
    final service = ref.read(windowsUpdateServiceProvider);
    final progress = UpdateProgressReporter();
    _resetProgressThrottle();
    state = UpdaterState(
      phase: UpdatePhase.downloading,
      totalBytes: asset.sizeBytes,
      mirrorHost: Uri.tryParse(asset.downloadUrl)?.host,
    );
    try {
      await progress.prepare();
      if (!ref.mounted) return;
      final ready = await service.download(
        expectedAsset: asset,
        onMirrorSelected: (url) {
          if (ref.mounted) _notifyMirrorSelected(url, progress);
        },
        onProgress: (received, total) {
          if (ref.mounted) _notifyProgress(received, total, progress);
        },
      );
      if (!ref.mounted) return;
      state = ready
          ? state.copyWith(
              phase: UpdatePhase.readyToInstall,
              receivedBytes: state.totalBytes,
            )
          : const UpdaterState();
    } on Object catch (error) {
      _windowsFailure(error);
    } finally {
      await progress.finish();
    }
  }

  void cancelWindowsDownload() {
    if (state.phase == UpdatePhase.downloading) {
      ref.read(windowsUpdateServiceProvider).cancel();
    }
  }

  Future<void> installWindows() async {
    if (state.phase != UpdatePhase.readyToInstall) return;
    state = state.copyWith(phase: UpdatePhase.installing);
    try {
      await ref.read(windowsUpdateServiceProvider).install();
      await DesktopAppLifecycle.current?.requestExit();
    } on Object catch (error) {
      _windowsFailure(error);
    }
  }

  void _windowsFailure(Object error) {
    _logger.e('Windows update failed', error);
    if (!ref.mounted) return;
    state = UpdaterState(
      phase: UpdatePhase.failed,
      errorMessage: error is UpdateDownloadException
          ? error.message
          : '更新失败，请重试或手动安装',
    );
  }

  /// 探测镜像、后台下载、校验并在完成后调起平台安装程序。
  Future<void> downloadAndInstall(UpdateAsset asset) => _download(
    asset,
    UpdateRepository.buildDownloadCandidates(asset.downloadUrl),
  );

  Future<void> debugDownload(
    UpdateAsset asset, {
    required Directory directory,
  }) async {
    if (!kDebugMode) {
      return;
    }
    await _download(asset, <String>[
      asset.downloadUrl,
    ], debugDirectory: directory);
  }

  Future<void> _download(
    UpdateAsset asset,
    List<String> candidates, {
    Directory? debugDirectory,
  }) async {
    if (state.isBusy) {
      return;
    }

    final UpdateRepository repository = ref.read(updateRepositoryProvider);
    final UpdateProgressReporter progress = UpdateProgressReporter();

    try {
      state = const UpdaterState(phase: UpdatePhase.probing);
      final List<String> ordered = await repository.orderCandidatesByLatency(
        candidates,
        expectedBytes: asset.sizeBytes,
      );

      state = UpdaterState(
        phase: UpdatePhase.downloading,
        totalBytes: asset.sizeBytes,
      );
      final File file = await repository.downloadInstaller(
        asset: asset,
        candidates: ordered,
        onMirrorSelected: (String url) => _notifyMirrorSelected(url, progress),
        onProgress: (int received, int total) =>
            _notifyProgress(received, total, progress),
        directory: debugDirectory,
      );

      if (debugDirectory != null) {
        await _finish('测试下载及校验成功，未启动安装');
        await progress.finish();
        state = const UpdaterState();
        return;
      }

      state = const UpdaterState(phase: UpdatePhase.installing);
      await _finish('下载完成，正在调起安装');
      await progress.finish();
      // 状态先收尾：Windows 上安装器会紧接着让应用退出，不能再动已销毁的 notifier。
      state = const UpdaterState();
      await UpdateInstaller.install(file);
    } on Object catch (error) {
      final String message = error is UpdateDownloadException
          ? error.message
          : '更新失败：$error';
      _logger.e('downloadAndInstall failed', error);
      state = const UpdaterState();
      await _finish(message);
      await progress.fail(message);
    }
  }

  /// 收尾提示：先关掉兜底的进度 toast，再给一次性结果提示。
  Future<void> _finish(String message) async {
    await ToastUtil.dismissProgress();
    ToastUtil.show(message);
  }

  void _notifyMirrorSelected(String url, UpdateProgressReporter progress) {
    final String host = Uri.tryParse(url)?.host ?? url;
    state = state.copyWith(mirrorHost: host);
    // 换线路后重新计数，让新线路的首个进度立刻可见。
    _resetProgressThrottle();
    unawaited(progress.prepare());
  }

  void _notifyProgress(
    int received,
    int total,
    UpdateProgressReporter progress,
  ) {
    final int effectiveTotal = total > 0 ? total : state.totalBytes;
    if (effectiveTotal <= 0) {
      return;
    }

    final int percent = (received * 100 ~/ effectiveTotal).clamp(0, 100);
    final DateTime now = DateTime.now();
    final bool isFirstReport = _lastReportPercent < 0;
    final bool percentChanged = percent != _lastReportPercent;
    final bool intervalElapsed =
        now.difference(_lastReportAt) >= _reportInterval;
    if (!isFirstReport && (!percentChanged || !intervalElapsed)) {
      return;
    }

    _lastReportAt = now;
    _lastReportPercent = percent;
    state = state.copyWith(receivedBytes: received, totalBytes: effectiveTotal);
    unawaited(progress.report(percent, state.mirrorHost));
  }

  void _resetProgressThrottle() {
    _lastReportAt = DateTime.fromMillisecondsSinceEpoch(0);
    _lastReportPercent = -1;
  }
}
