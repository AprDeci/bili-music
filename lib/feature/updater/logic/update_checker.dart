import 'package:bilimusic/common/logger.dart';
import 'package:bilimusic/common/util/platform_util.dart';
import 'package:bilimusic/common/util/toast_util.dart';
import 'package:bilimusic/feature/updater/data/linux_package.dart';
import 'package:bilimusic/feature/updater/data/linux_update_service.dart';
import 'package:bilimusic/feature/updater/data/macos_updater.dart';
import 'package:bilimusic/feature/updater/data/update_dismissed_store.dart';
import 'package:bilimusic/feature/updater/data/update_repository.dart';
import 'package:bilimusic/feature/updater/domain/update_release.dart';
import 'package:bilimusic/feature/updater/domain/update_version.dart';
import 'package:bilimusic/feature/updater/logic/updater_controller.dart';
import 'package:bilimusic/feature/updater/ui/update_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class UpdateChecker {
  UpdateChecker._();

  static final AppLogger _logger = AppLogger('UpdateChecker');
  static const UpdateDismissedStore _dismissedStore = UpdateDismissedStore();

  static const Duration startupCheckDelay = Duration(milliseconds: 600);
  static bool _startupCheckScheduled = false;

  @visibleForTesting
  static Future<void> Function()? debugStartupCheckRunner;

  @visibleForTesting
  static bool get startupCheckScheduled => _startupCheckScheduled;

  @visibleForTesting
  static void resetStartupCheckForTest() {
    _startupCheckScheduled = false;
    debugStartupCheckRunner = null;
  }

  /// 启动后延迟检查一次更新；同一进程内重复调用只生效一次。
  static void scheduleStartupCheck(BuildContext context) {
    if (_startupCheckScheduled) {
      return;
    }
    _startupCheckScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future<void>.delayed(startupCheckDelay);
      if (!context.mounted) {
        return;
      }
      final Future<void> Function()? runner = debugStartupCheckRunner;
      if (runner != null) {
        await runner();
        return;
      }
      await checkAndPrompt(context);
    });
  }

  static Future<void> checkAndPrompt(
    BuildContext context, {
    bool manual = false,
  }) async {
    _logger.d('checkAndPrompt manual: $manual');
    if (!context.mounted) {
      return;
    }

    final ProviderContainer container = ProviderScope.containerOf(
      context,
      listen: false,
    );

    try {
      final PackageInfo packageInfo = await PackageInfo.fromPlatform();
      final UpdateVersion? currentVersion = UpdateVersion.tryParse(
        packageInfo.version,
      );
      if (currentVersion == null) {
        _toastIfManual(manual, '检查更新失败');
        return;
      }

      final UpdateRelease release = await container
          .read(updateRepositoryProvider)
          .fetchLatestRelease();
      final UpdateVersion? latestVersion = UpdateVersion.tryParse(
        release.tagName,
      );
      if (latestVersion == null) {
        _toastIfManual(manual, '检查更新失败');
        return;
      }

      if (latestVersion.compareTo(currentVersion) <= 0) {
        _toastIfManual(manual, '当前已是最新版本');
        return;
      }

      final String? dismissedTag = _dismissedStore.load();
      if (!manual && dismissedTag == release.tagName) {
        return;
      }

      final UpdateAsset? installAsset = PlatformUtil.isLinux
          ? selectLinuxAsset(release, await detectLinuxPackage())
          : await _resolveInstallAsset(release);
      if (!context.mounted) {
        return;
      }

      final UpdateDialogAction? action = await showUpdateDialog(
        context,
        currentVersion: currentVersion.displayValue,
        latestVersion: latestVersion.displayValue,
        release: release,
        installAsset: installAsset,
      );
      if (!context.mounted || action == null) {
        return;
      }

      await _dismissedStore.save(release.tagName);

      switch (action) {
        case UpdateDialogAction.later:
          break;
        case UpdateDialogAction.openReleasePage:
          await launchUrl(
            Uri.parse(release.htmlUrl),
            mode: LaunchMode.externalApplication,
          );
        case UpdateDialogAction.downloadAndInstall:
          if (installAsset != null) {
            await container
                .read(updaterControllerProvider.notifier)
                .downloadAndInstall(installAsset);
          }
      }
    } on Object catch (error, stackTrace) {
      _logger.e('checkAndPrompt failed', error, stackTrace);
      _toastIfManual(manual, '检查更新失败');
    }
  }

  static Future<UpdateAsset?> _resolveInstallAsset(
    UpdateRelease release,
  ) async {
    if (PlatformUtil.isMacOS &&
        (!release.assets.any((asset) => asset.name == 'appcast.xml') ||
            !await MacOSUpdater.isConfigured())) {
      return null;
    }
    if (!PlatformUtil.isAndroid &&
        !PlatformUtil.isWindows &&
        !PlatformUtil.isMacOS) {
      return null;
    }
    return release.selectAsset(UpdateRepository.installerSuffixCandidates());
  }

  static void _toastIfManual(bool manual, String message) {
    if (manual) {
      ToastUtil.show(message);
    }
  }
}
