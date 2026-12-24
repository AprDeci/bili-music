import 'package:bilimusic/feature/updater/data/macos_updater.dart';
import 'package:bilimusic/feature/updater/data/update_repository.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const MethodChannel channel = MethodChannel('bilimusic/sparkle');
  const String dmg = 'bili-music-v1.17.0-macos.dmg';
  const String base = '${UpdateRepository.releaseListUrl}/download/v1.17.0/';

  testWidgets('原生桥接缺失或无公钥时不提供自动更新', (tester) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      throw MissingPluginException();
    });
    expect(await MacOSUpdater.isConfigured(), isFalse);
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'isConfigured');
      return false;
    });
    expect(await MacOSUpdater.isConfigured(), isFalse);
  });

  testWidgets('Sparkle 更新清单与下载使用相同镜像、相同版本', (tester) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    for (final String url in UpdateRepository.buildDownloadCandidates(
      '$base$dmg',
    )) {
      MethodCall? received;
      messenger.setMockMethodCallHandler(channel, (call) async {
        received = call;
        return null;
      });
      await MacOSUpdater.start(url);
      expect(received?.method, 'checkForUpdates');
      expect(received?.arguments, <String, String>{
        'feed': url.replaceFirst(dmg, 'appcast.xml'),
        'download': url,
      });
    }
  });

  testWidgets('不安全地址及原生失败均不会自动打开 DMG', (tester) async {
    int calls = 0;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      calls++;
      throw PlatformException(code: 'update');
    });
    for (final String url in [
      'http://example.org/$dmg',
      '${base}bad.zip',
      '$base$dmg',
    ]) {
      await expectLater(
        MacOSUpdater.start(url),
        throwsA(isA<UpdateDownloadException>()),
      );
    }
    expect(calls, 1);
  });
}
