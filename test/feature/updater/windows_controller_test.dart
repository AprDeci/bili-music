import 'dart:async';

import 'package:bilimusic/feature/updater/data/update_repository.dart';
import 'package:bilimusic/feature/updater/data/windows_update_service.dart';
import 'package:bilimusic/feature/updater/domain/update_release.dart';
import 'package:bilimusic/feature/updater/domain/updater_state.dart';
import 'package:bilimusic/feature/updater/logic/updater_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Service extends WindowsUpdateService {
  final result = Completer<bool>();
  int downloads = 0;
  int installs = 0;

  @override
  Future<bool> download({
    required void Function(int, int) onProgress,
    void Function(String)? onMirrorSelected,
    UpdateAsset? expectedAsset,
  }) {
    downloads++;
    onProgress(10, 40);
    return result.future;
  }

  @override
  void cancel() => result.complete(false);

  @override
  Future<void> install() async {
    installs++;
    throw const UpdateDownloadException('安装器不可用');
  }
}

void main() {
  const asset = UpdateAsset(
    name: 'test.zip',
    downloadUrl: 'https://example.com/test.zip',
    sizeBytes: 40,
  );
  late _Service service;
  late ProviderContainer container;
  late UpdaterController controller;
  UpdaterState state() => container.read(updaterControllerProvider);

  setUp(() {
    service = _Service();
    container = ProviderContainer.test(
      overrides: [windowsUpdateServiceProvider.overrideWithValue(service)],
    );
    controller = container.read(updaterControllerProvider.notifier);
  });

  test('同一时间仅下载一次，就绪后必须确认才安装，失败可恢复', () async {
    final task = controller.downloadWindows(asset);
    await controller.downloadWindows(asset);
    expect(service.downloads, 1);
    expect(state().percent, 25);
    await controller.installWindows();
    expect(service.installs, 0);
    service.result.complete(true);
    await task;
    expect(state().phase, UpdatePhase.readyToInstall);
    expect(state().percent, 100);
    await controller.downloadWindows(asset);
    expect(service.downloads, 1);
    expect(service.installs, 0);
    await controller.installWindows();
    expect(service.installs, 1);
    expect(state().errorMessage, '安装器不可用');
    expect(state().isBusy, isFalse);
  });

  test('取消更新后不能启动安装', () async {
    final task = controller.downloadWindows(asset);
    await Future<void>.delayed(Duration.zero);
    controller.cancelWindowsDownload();
    await task;
    await controller.installWindows();
    expect(state().phase, UpdatePhase.idle);
    expect(service.installs, 0);
  });
}
