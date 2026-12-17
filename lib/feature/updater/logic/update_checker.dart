import 'package:bilimusic/common/logger.dart';
import 'package:bilimusic/common/util/platform_util.dart';
import 'package:bilimusic/common/util/toast_util.dart';
import 'package:bilimusic/feature/updater/data/update_dismissed_store.dart';
import 'package:bilimusic/feature/updater/data/update_repository.dart';
import 'package:bilimusic/feature/updater/data/windows_update_service.dart';
import 'package:bilimusic/feature/updater/domain/update_release.dart';
import 'package:bilimusic/feature/updater/domain/update_version.dart';
import 'package:bilimusic/feature/updater/domain/updater_state.dart';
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
  static bool _checkingWindows = false;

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

    final WindowsUpdateService? windows = PlatformUtil.isWindows
        ? container.read(windowsUpdateServiceProvider)
        : null;
    final signed = windows?.isEnabled == true;
    if (signed) {
      if (_checkingWindows) {
        _toastIfManual(manual, '正在检查更新');
        return;
      }
      final state = container.read(updaterControllerProvider);
      if (state.isBusy) {
        if (manual) {
          if (state.phase == UpdatePhase.downloading) {
            _toastIfManual(manual, '更新正在后台下载');
          } else if (state.phase == UpdatePhase.readyToInstall) {
            await _promptRestart(context, container);
          }
        }
        return;
      }
      _checkingWindows = true;
    }

    try {
      if (signed) {
        try {
          await windows!.recover();
        } on UpdateDownloadException catch (error) {
          ToastUtil.show(error.message);
        }
      }
      final PackageInfo packageInfo = await PackageInfo.fromPlatform();
      final UpdateVersion? currentVersion = UpdateVersion.tryParse(
        packageInfo.version,
      );
      if (currentVersion == null) {
        _toastIfManual(manual, '检查更新失败');
        return;
      }

      final UpdateRelease? release = signed
          ? await _signedRelease(windows!, container)
          : await container.read(updateRepositoryProvider).fetchLatestRelease();
      if (release == null) {
        _toastIfManual(manual, '当前已是最新版本');
        return;
      }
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

      if (!context.mounted) {
        return;
      }

      final UpdateAsset? installAsset = signed
          ? release.assets.single
          : _resolveInstallAsset(release);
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

      if (!signed || action == UpdateDialogAction.later) {
        await _dismissedStore.save(release.tagName);
      }

      switch (action) {
        case UpdateDialogAction.later:
          break;
        case UpdateDialogAction.openReleasePage:
          await launchUrl(
            Uri.parse(release.htmlUrl),
            mode: LaunchMode.externalApplication,
          );
        case UpdateDialogAction.downloadAndInstall:
          if (signed && installAsset != null) {
            final task = container
                .read(updaterControllerProvider.notifier)
                .downloadWindows(installAsset);
            await task;
            if (!context.mounted) return;
            final result = container.read(updaterControllerProvider);
            if (result.phase == UpdatePhase.readyToInstall) {
              await _promptRestart(context, container);
            } else if (result.phase == UpdatePhase.failed) {
              await showWindowsUpdateError(context, result.errorMessage!);
            }
          } else if (installAsset != null) {
            await container
                .read(updaterControllerProvider.notifier)
                .downloadAndInstall(installAsset);
          }
      }
    } on Object catch (error, stackTrace) {
      _logger.e('checkAndPrompt failed', error, stackTrace);
      if (signed && manual && context.mounted) {
        await showWindowsUpdateError(context, '无法验证更新信息，请稍后重试或前往发布页手动下载。');
      } else {
        _toastIfManual(manual, '检查更新失败');
      }
    } finally {
      if (signed) _checkingWindows = false;
    }
  }

  static Future<UpdateRelease?> _signedRelease(
    WindowsUpdateService service,
    ProviderContainer container,
  ) async {
    final release = await service.check();
    if (release == null || release.body.isNotEmpty) return release;
    try {
      final notes = await container
          .read(updateRepositoryProvider)
          .fetchLatestRelease()
          .timeout(const Duration(seconds: 3));
      if (UpdateVersion.tryParse(notes.tagName)?.displayValue ==
          UpdateVersion.tryParse(release.tagName)?.displayValue) {
        return release.copyWith(body: notes.body);
      }
    } on Object catch (error) {
      _logger.w('Release notes unavailable: $error');
    }
    return release;
  }

  static Future<void> _promptRestart(
    BuildContext context,
    ProviderContainer container,
  ) async {
    if (await confirmWindowsRestart(context) != true || !context.mounted) {
      return;
    }
    await container.read(updaterControllerProvider.notifier).installWindows();
    if (!context.mounted) return;
    final state = container.read(updaterControllerProvider);
    if (state.phase == UpdatePhase.failed) {
      await showWindowsUpdateError(context, state.errorMessage!);
    }
  }

  /// Android 取 ABI 对应的 APK，Windows 取安装包，macOS 取 DMG；其他平台交给浏览器。
  static UpdateAsset? _resolveInstallAsset(UpdateRelease release) {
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
