import 'dart:io';

import 'package:bilimusic/feature/updater/data/linux_package.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('an unpackaged test executable is not an installed copy', () async {
    expect(await detectLinuxPackage(), isNull);
    expect(currentAppImage(), isNull);
  });

  test('matches only supported Linux release suffixes', () {
    expect(linuxAssetSuffix('appimage'), '-linux-x86_64.AppImage');
    expect(linuxAssetSuffix('deb'), '-linux-amd64.deb');
    expect(linuxAssetSuffix('rpm'), '-linux-x86_64.rpm');
    expect(linuxAssetSuffix('arch'), '-linux-x86_64.pkg.tar.zst');
    expect(() => linuxAssetSuffix('tar.gz'), throwsArgumentError);
  });

  test(
    'AppImage requires its own mounted executable and a type 2 x64 file',
    () {
      final tmp = Directory.systemTemp.createTempSync('linux_package_');
      addTearDown(() => tmp.deleteSync(recursive: true));
      final root = tmp.resolveSymbolicLinksSync();
      final dir = Directory('$root/AppDir')..createSync();
      final image = File('$root/renamed image');
      final env = {'APPDIR': dir.path, 'APPIMAGE': image.path};
      final exe = [
        root,
        'AppDir',
        'usr',
        'bin',
        'bilimusic',
      ].join(Platform.pathSeparator);
      expect(resolveAppImage(exe, env), isNull);
      final bytes = List.filled(64, 0)
        ..setAll(0, '\x7fELF\x02\x01'.codeUnits)
        ..setAll(8, 'AI\x02'.codeUnits)
        ..[18] = 62;
      image.writeAsBytesSync(bytes);
      expect(resolveAppImage(exe, env)?.path, image.resolveSymbolicLinksSync());
      expect(resolveAppImage(exe, {'APPIMAGE': image.path}), isNull);
      expect(resolveAppImage('/opt/bili-music/bilimusic', env), isNull);
      expect(resolveAppImage('$root/bilimusic', env), isNull);
      image.writeAsBytesSync(bytes..[18] = 183);
      expect(resolveAppImage(exe, env), isNull);
      image.writeAsBytesSync(
        bytes
          ..[18] = 62
          ..[8] = 0,
      );
      expect(isAppImage(image), isFalse);
    },
  );

  const path = '/opt/bili-music/bilimusic';
  for (final (format, tool, owner) in [
    ('deb', 'dpkg-query', 'bili-music:amd64: $path'),
    ('rpm', 'rpm', 'bili-music'),
    ('arch', 'pacman', 'bili-music'),
  ]) {
    test('$format checks ownership with and without a marker', () async {
      Future<ProcessResult> run(String command, List<String> args) async {
        if (command != '/usr/bin/$tool') throw ProcessException(command, args);
        expect(args, contains(path));
        return ProcessResult(1, 0, '$owner\n', '');
      }

      expect(await detectSystemPackage(format, run), format);
      expect(await detectSystemPackage(null, run), format);
      expect(await detectSystemPackage('unknown', run), isNull);
      expect(
        await detectSystemPackage(format == 'deb' ? 'rpm' : 'deb', run),
        isNull,
      );
    });
  }

  test('a marker or package tool alone does not prove ownership', () async {
    for (final marker in ['deb', 'rpm', 'arch', null]) {
      expect(
        await detectSystemPackage(
          marker,
          (_, _) async => ProcessResult(1, 0, 'bili-music-fork', ''),
        ),
        isNull,
      );
      expect(
        await detectSystemPackage(
          marker,
          (_, _) async => ProcessResult(1, 1, 'bili-music', ''),
        ),
        isNull,
      );
    }
  });
}
