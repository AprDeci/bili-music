import 'dart:io';

import 'package:bilimusic/common/logger.dart';
import 'package:bilimusic/common/util/platform_util.dart';
import 'package:bilimusic/common/util/toast_util.dart';
import 'package:bilimusic/core/window/desktop_app_lifecycle.dart';
import 'package:bilimusic/feature/updater/data/linux_update_service.dart';
import 'package:bilimusic/feature/updater/data/update_repository.dart';
import 'package:bilimusic/feature/updater/domain/update_release.dart';
import 'package:open_filex/open_filex.dart';

// 调起平台安装程序。
class UpdateInstaller {
  UpdateInstaller._();

  static const Duration _exitDelay = Duration(milliseconds: 800);

  static final AppLogger _logger = AppLogger('UpdateInstaller');

  static Future<void> install(File file, UpdateAsset asset) async {
    if (PlatformUtil.isLinux) {
      final DesktopAppLifecycle? lifecycle = DesktopAppLifecycle.current;
      if (lifecycle == null) {
        throw const UpdateDownloadException('无法自动重启，请手动升级');
      }
      await installLinuxUpdate(file, asset);
      await lifecycle.requestExit();
      return;
    }
    if (PlatformUtil.isAndroid) {
      await _installOnAndroid(file);
      return;
    }
    if (PlatformUtil.isWindows) {
      await _installOnWindows(file);
      return;
    }
    if (PlatformUtil.isMacOS) {
      await _installOnMacOS(file);
      return;
    }
    throw const UpdateDownloadException('当前平台不支持应用内安装');
  }

  static Future<void> _installOnAndroid(File file) async {
    final OpenResult result = await OpenFilex.open(file.path);
    if (result.type != ResultType.done) {
      throw UpdateDownloadException(
        result.message.isEmpty ? '无法调起安装器' : result.message,
      );
    }
    ToastUtil.show('如未出现安装界面，请先允许本应用「安装未知应用」');
  }

  static Future<void> _installOnWindows(File file) async {
    final Process process = await Process.start(file.path, const <String>[
      '/CLOSEAPPLICATIONS',
      '/RESTARTAPPLICATIONS',
    ], mode: ProcessStartMode.detached);
    _logger.d('installer started, pid: ${process.pid}');

    // 等安装器起来再退出，避免它还没加载完应用就没了。
    await Future<void>.delayed(_exitDelay);
    await DesktopAppLifecycle.current?.requestExit();
  }

  /// macOS 只挂载 DMG 交给用户拖拽，不做自动替换。
  // ponytail: 沙箱里写不了 /Applications、也调不了 hdiutil；要自动替换得先关沙箱，
  // 再用脚本等进程退出后整包替换 bundle（macOS 只允许整包替换，不能改包内文件）。
  static Future<void> _installOnMacOS(File file) async {
    final Process process = await Process.start('open', <String>[file.path]);
    final int exitCode = await process.exitCode;
    if (exitCode != 0) {
      throw const UpdateDownloadException('无法打开安装包，请到 Release 页面手动下载');
    }
    // 不退出应用：macOS 允许覆盖运行中的 bundle，用户可以先听完这首歌。
    ToastUtil.show('把 bilimusic 拖进「应用程序」覆盖后重新打开即可');
  }
}
