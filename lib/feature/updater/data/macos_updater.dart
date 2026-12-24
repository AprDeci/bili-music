import 'package:bilimusic/feature/updater/data/update_repository.dart';
import 'package:flutter/services.dart';

class MacOSUpdater {
  MacOSUpdater._();

  static const MethodChannel _channel = MethodChannel('bilimusic/sparkle');

  static Future<bool> isConfigured() async {
    try {
      return await _channel.invokeMethod<bool>('isConfigured') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  static Future<void> start(String downloadUrl) async {
    final Uri? download = Uri.tryParse(downloadUrl);
    if (download == null ||
        download.scheme != 'https' ||
        download.host.isEmpty ||
        download.hasQuery ||
        download.hasFragment ||
        !download.path.endsWith('-macos.dmg')) {
      throw const UpdateDownloadException('无效的 macOS 更新地址');
    }
    try {
      await _channel.invokeMethod<void>('checkForUpdates', <String, String>{
        'feed': UpdateRepository.macOSFeedUrl(downloadUrl),
        'download': downloadUrl,
      });
    } on PlatformException catch (error) {
      if (error.code == 'busy') {
        throw const UpdateDownloadException('更新正在进行中');
      }
      throw const UpdateDownloadException('自动更新不可用，请在检查更新时选择「手动下载」');
    }
  }
}
