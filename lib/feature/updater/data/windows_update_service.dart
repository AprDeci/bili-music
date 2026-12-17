import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:bilimusic/common/logger.dart';
import 'package:bilimusic/feature/updater/data/inno_installer.dart';
import 'package:bilimusic/feature/updater/data/update_repository.dart';
import 'package:bilimusic/feature/updater/data/windows_update_archive.dart';
import 'package:bilimusic/feature/updater/domain/update_release.dart';
import 'package:bilimusic/feature/updater/domain/update_version.dart';
import 'package:desktop_updater/desktop_updater.dart';
import 'package:dio/dio.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

class WindowsUpdateService {
  static const _archive = String.fromEnvironment('WINDOWS_UPDATE_ARCHIVE_URL');
  static const _keys = String.fromEnvironment('WINDOWS_UPDATE_PUBLIC_KEYS');
  final _logger = AppLogger('WindowsUpdateService');
  final _repository = UpdateRepository();
  final String? _arch = switch (Abi.current()) {
    Abi.windowsX64 => 'x64',
    Abi.windowsArm64 => 'arm64',
    _ => null,
  };

  UpdateRelease? _release;
  File? _ready;
  CancelToken? _token;
  bool _checking = false;
  bool _installing = false;

  bool get isEnabled =>
      _arch != null && _archive.isNotEmpty && _keys.isNotEmpty;

  Future<Directory> _directory() async {
    final support = await getApplicationSupportDirectory();
    return Directory.fromUri(support.uri.resolve('windows-updates/$_arch/'))
        .create(recursive: true);
  }

  Future<void> recover() async {
    if (!isEnabled) return;
    final directory = await _directory();
    final marker = File.fromUri(directory.uri.resolve('pending-version'));
    if (!await marker.exists()) return;
    final target = UpdateVersion.tryParse(await marker.readAsString());
    final current = UpdateVersion.tryParse(
      (await PackageInfo.fromPlatform()).version,
    );
    await marker.delete();
    if (target == null || current == null || current.compareTo(target) < 0) {
      throw const UpdateDownloadException('上次升级未完成，请重试或手动安装');
    }
    await directory.delete(recursive: true);
  }

  Future<UpdateRelease?> check() async {
    if (!isEnabled) return null;
    if (_checking || _installing || _token != null || _ready != null) {
      return _release;
    }
    _checking = true;
    _release = null;
    try {
      final url = Uri.parse(_archive);
      final version = DesktopVersionInfo.parse(
        (await PackageInfo.fromPlatform()).version,
      );
      if (url.scheme != 'https' ||
          url.host.isEmpty ||
          version.version == null) {
        throw const FormatException('Invalid Windows updater configuration');
      }
      final session = DesktopUpdater().createZipFirstUpdateSession(
        appArchiveUrl: url,
        currentVersion: version,
        expectedPackageId: 'bilimusic.$_arch',
        trustedReleasePublicKeys: Map<String, String>.from(
          jsonDecode(_keys) as Map,
        ),
      );
      final result = await session.checkForUpdate();
      if (result == null) return null;
      if (result.item.freshInstall != null) {
        throw const UpdateDownloadException('此版本需要手动安装');
      }
      return _release = WindowsUpdateArchive.release(result.descriptor, _arch!);
    } on UpdateDownloadException {
      rethrow;
    } on Object catch (error) {
      _logger.e('check failed', error);
      throw const UpdateDownloadException('无法获取或验证 Windows 更新信息');
    } finally {
      _checking = false;
    }
  }

  Future<bool> download({
    required void Function(int received, int total) onProgress,
    void Function(String url)? onMirrorSelected,
    UpdateAsset? expectedAsset,
  }) async {
    final asset = _release?.assets.single;
    if (asset == null ||
        (expectedAsset != null && expectedAsset != asset) ||
        _token != null ||
        _installing ||
        _checking) {
      throw const UpdateDownloadException('请重新检查更新');
    }
    final token = _token = CancelToken();
    _ready = null;
    try {
      final directory = await _directory();
      final candidates = await _repository.orderCandidatesByLatency(
        UpdateRepository.buildDownloadCandidates(asset.downloadUrl),
        expectedBytes: asset.sizeBytes,
      );
      if (token.isCancelled) return false;
      final zip = await _repository.downloadInstaller(
        asset: asset,
        candidates: candidates,
        directory: directory,
        cancellation: token,
        onMirrorSelected: (url) => onMirrorSelected?.call(url),
        onProgress: (received, _) {
          if (!token.isCancelled) onProgress(received, asset.sizeBytes);
        },
      );
      if (token.isCancelled) return false;
      _ready = zip;
      return true;
    } on Object catch (error) {
      if (token.isCancelled) return false;
      _logger.e('download failed', error);
      throw const UpdateDownloadException('下载或校验失败，请重试或手动安装');
    } finally {
      _token = null;
    }
  }

  void cancel() => _token?.cancel();

  Future<void> install() async {
    final zip = _ready;
    final release = _release;
    if (zip == null || release == null || _installing) {
      throw const UpdateDownloadException('更新包尚未就绪');
    }
    _installing = true;
    try {
      final setup = await WindowsUpdateArchive.extract(
        zip,
        release.assets.single,
      );
      final marker = File.fromUri(zip.parent.uri.resolve('pending-version'));
      await marker.writeAsString(release.tagName, flush: true);
      try {
        await InnoInstaller.install(setup);
      } on Object {
        await marker.delete();
        await setup.parent.delete(recursive: true);
        rethrow;
      }
    } on Object catch (error) {
      _logger.e('install failed', error);
      _ready = null;
      _installing = false;
      if (error is UpdateDownloadException) rethrow;
      throw const UpdateDownloadException('无法启动安装程序，请重试或手动安装');
    }
  }

  void dispose() => cancel();
}
