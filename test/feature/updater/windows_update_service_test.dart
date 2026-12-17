import 'dart:io';

import 'package:archive/archive.dart';
import 'package:bilimusic/feature/updater/data/update_repository.dart';
import 'package:bilimusic/feature/updater/data/windows_update_archive.dart';
import 'package:bilimusic/feature/updater/data/windows_update_service.dart';
import 'package:bilimusic/feature/updater/domain/update_release.dart';
import 'package:crypto/crypto.dart';
import 'package:desktop_updater/desktop_updater.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory temp;
  late File zip;
  const payload = [0x4d, 0x5a, 5, 6, 7];
  final rejected = throwsA(isA<UpdateDownloadException>());

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('windows_updates_test_');
    zip = File.fromUri(temp.uri.resolve('test.zip'));
  });
  tearDown(() => temp.delete(recursive: true));

  UpdateAsset build(List<String> names, {bool compressed = false}) {
    final archive = Archive();
    for (final name in names) {
      archive.addFile(
        ArchiveFile.bytes(name, payload)
          ..compression = compressed
              ? CompressionType.deflate
              : CompressionType.none,
      );
    }
    final bytes = ZipEncoder().encodeBytes(archive);
    zip.writeAsBytesSync(bytes);
    return UpdateAsset(
      name: 'test.zip',
      downloadUrl: '',
      sizeBytes: bytes.length,
      sha256Hex: sha256.convert(bytes).toString(),
    );
  }

  test('only accepts the architecture-specific release asset', () {
    final descriptor = ReleaseDescriptor(
      schemaVersion: 3,
      packageId: 'bilimusic.x64',
      appName: 'bilimusic',
      version: '1.2.3',
      buildNumber: null,
      platform: 'windows',
      channel: 'stable',
      artifact: ReleaseArtifact(
        kind: 'zip',
        url: Uri.parse(
          '${UpdateRepository.releaseListUrl}/download/v1.2.3/bilimusic-v1.2.3-windows-x64-update.zip',
        ),
        sha256: 'a' * 64,
        length: 100,
      ),
      install: const ReleaseInstall(strategy: 'bilimusicInno'),
      minimumUpdaterVersion: '3.2.14',
      generatedAt: DateTime.utc(2026),
    );
    expect(WindowsUpdateArchive.release(descriptor, 'x64').tagName, 'v1.2.3');
    expect(() => WindowsUpdateArchive.release(descriptor, 'arm64'), rejected);
  });

  test(
    'reuses a verified ZIP and extracts into a fresh staging folder',
    () async {
      final asset = build(['setup.exe']);
      final cached = await UpdateRepository().downloadInstaller(
        asset: asset,
        candidates: [],
        directory: temp,
        onMirrorSelected: (_) => fail('unexpected network request'),
        onProgress: (_, _) {},
      );
      final setup = await WindowsUpdateArchive.extract(cached, asset);
      expect(setup.parent.path, isNot(temp.path));
      expect(setup.uri.pathSegments.last, 'setup.exe');
      expect(await setup.readAsBytes(), payload);
    },
  );

  test('rejects a changed ZIP even when size did not change', () async {
    final asset = build(['setup.exe']);
    final bytes = zip.readAsBytesSync()..[0] = 0;
    zip.writeAsBytesSync(bytes);
    await expectLater(WindowsUpdateArchive.extract(zip, asset), rejected);
  });

  test('rejects nested, traversal, extra, and compressed entries', () async {
    for (final names in [
      ['nested/setup.exe'],
      ['../setup.exe'],
      ['setup.exe', 'extra.dll'],
    ]) {
      await expectLater(
        WindowsUpdateArchive.extract(zip, build(names)),
        rejected,
      );
    }
    await expectLater(
      WindowsUpdateArchive.extract(zip, build(['setup.exe'], compressed: true)),
      rejected,
    );
    expect(temp.listSync(), hasLength(1));
  });

  test('cancellation stops the next mirror before any network IO', () async {
    final asset = build(['setup.exe']);
    await zip.delete();
    await expectLater(
      UpdateRepository().downloadInstaller(
        asset: asset,
        candidates: ['https://example.invalid'],
        directory: temp,
        cancellation: CancelToken()..cancel(),
        onMirrorSelected: (_) => fail('unexpected network request'),
        onProgress: (_, _) {},
      ),
      rejected,
    );
  });

  test('unconfigured service cannot download or install', () async {
    final service = WindowsUpdateService();
    addTearDown(service.dispose);
    expect(service.isEnabled, isFalse);
    expect(await service.check(), isNull);
    await service.recover();
    await expectLater(service.download(onProgress: (_, _) {}), rejected);
    await expectLater(service.install(), rejected);
  });
}
