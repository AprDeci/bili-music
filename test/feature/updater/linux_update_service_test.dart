import 'dart:io';

import 'package:bilimusic/feature/updater/data/linux_package.dart';
import 'package:bilimusic/feature/updater/data/linux_update_service.dart';
import 'package:bilimusic/feature/updater/data/update_repository.dart';
import 'package:bilimusic/feature/updater/domain/update_release.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const tag = 'v1.2.3';
  const url = '${UpdateRepository.releaseListUrl}/download/$tag';
  final assets =
      [
            for (final format in ['appimage', 'deb', 'rpm', 'arch'])
              'bili-music-$tag${linuxAssetSuffix(format)}',
            'bili-music-$tag-linux-x86_64.tar.gz',
          ]
          .map(
            (name) => UpdateAsset(
              name: name,
              downloadUrl: '$url/$name',
              sizeBytes: 42,
              sha256Hex: 'a' * 64,
            ),
          )
          .toList();
  final release = UpdateRelease(
    tagName: tag,
    title: '',
    body: '',
    htmlUrl: '',
    assets: assets,
  );

  test('only the exact official package for this release can be installed', () {
    for (final (index, format) in ['appimage', 'deb', 'rpm', 'arch'].indexed) {
      final asset = assets[index];
      expect(selectLinuxAsset(release, format), asset);
      for (final invalid in [
        asset.copyWith(sha256Hex: null),
        asset.copyWith(downloadUrl: 'https://example.org'),
        asset.copyWith(sizeBytes: 0),
        assets.last,
      ]) {
        expect(
          selectLinuxAsset(release.copyWith(assets: [invalid]), format),
          isNull,
        );
      }
    }
    expect(selectLinuxAsset(release, null), isNull);
    expect(
      selectLinuxAsset(release.copyWith(tagName: 'v1.2.4'), 'deb'),
      isNull,
    );
  });

  if (!Platform.isLinux) return;
  for (final success in [true, false]) {
    test('AppImage startup ${success ? 'confirmation' : 'rollback'}', () async {
      final dir = await Directory.systemTemp.createTemp('音乐 update ');
      addTearDown(() => dir.delete(recursive: true));
      final stage = await dir.createTemp('.bilimusic-');
      final app = File('${dir.path}/player \$test');
      final previous = File('${stage.path}/previous');
      await previous.writeAsString('#!/bin/sh\necho restored\n');
      await app.writeAsString(
        success
            ? '#!/bin/sh\ntouch "\$BILIMUSIC_UPDATE_DIR/ready"\n'
            : '#!/bin/sh\nexit 1\n',
      );
      await Process.run('chmod', ['755', app.path, previous.path]);
      final result = await Process.run('/bin/sh', [
        '-c',
        linuxRestartScript,
        'test',
        '99999999',
        app.path,
        stage.path,
      ]);
      expect(result.exitCode, 0, reason: result.stderr.toString());
      expect(result.stdout, success ? '' : 'restored\n');
      expect(await stage.exists(), isFalse);
      expect((await app.readAsString()).contains('restored'), !success);
    });
  }
}
