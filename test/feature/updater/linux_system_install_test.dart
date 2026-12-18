import 'dart:io';

import 'package:bilimusic/feature/updater/data/linux_system_install.dart';
import 'package:bilimusic/feature/updater/data/update_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late File file;
  late String digest;

  setUp(() async {
    final Directory dir = await Directory.systemTemp.createTemp('update-test-');
    addTearDown(() => dir.delete(recursive: true));
    file = await File('${dir.path}/test \$(exit 1)').writeAsString('verified');
    digest = await UpdateRepository.sha256HexOfFile(file);
  });

  Future<void> install(String format, String stubs, {String? checksum}) {
    return installLinuxSystemPackage(
      format,
      file,
      sha256Hex: checksum ?? digest,
      start: (program, args) {
        expect(program, '/usr/bin/pkexec');
        expect(args.take(3), ['--disable-internal-agent', '/bin/sh', '-ec']);
        expect(args.join(' '), isNot(contains(file.path)));
        final String script = args[3]
            .replaceAll('/var/tmp/', '/tmp/')
            .replaceAll('dpkg-deb', 'dpkg_deb')
            .replaceAll('dpkg-query', 'dpkg_query')
            .replaceAll('apt-get', 'apt_get')
            .replaceAll('[ -x /usr/bin/dnf ]', 'command -v stub_dnf')
            .replaceAll('[ -x /usr/bin/zypper ]', 'command -v stub_zypper');
        return Process.start('sh', ['-ec', '$stubs\n$script', ...args.skip(4)]);
      },
    );
  }

  final failure = throwsA(isA<UpdateDownloadException>());

  test('rejects invalid digest or format before authorization', () async {
    await expectLater(install('deb', '', checksum: 'bad'), failure);
    await expectLater(install('appimage', ''), failure);
  });

  if (!Platform.isLinux) return;

  test('checks private copy, package identity and installed version', () async {
    const String deb = r'''
dpkg_deb() { case "$3" in Package) echo bili-music ;; Version) echo 2 ;; esac; }
apt_get() { [ "$DEBIAN_FRONTEND $*" = "noninteractive -y --no-remove install $pkg" ]; }
dpkg_query() { echo 'install ok installed 2'; }
''';
    await install('deb', deb);
    await expectLater(
      install('deb', deb.replaceFirst('echo bili-music', 'echo other')),
      failure,
    );
    await expectLater(
      install('deb', deb.replaceFirst('installed 2', 'installed 1')),
      failure,
    );
    await file.writeAsString('substituted');
    await expectLater(install('deb', deb), failure);
  });

  test('uses dnf or zypper and propagates manager failure', () async {
    const String rpm = r'''
rpm() { case "$3" in '%{NAME}') echo bili-music ;; *) echo 2.x86_64 ;; esac; }
dnf() { [ "$*" = "-y install $pkg" ]; }
zypper() { [ "$*" = "--non-interactive install $pkg" ]; }
''';
    await install('rpm', '${rpm}stub_dnf() { :; }');
    await install('rpm', '${rpm}stub_zypper() { :; }');
    await expectLater(
      install('rpm', '${rpm}stub_dnf() { :; }; dnf() { return 1; }'),
      failure,
    );
  });

  test('uses pacman upgrade and fails on authorization cancellation', () async {
    await install('arch', r'''
pacman() {
  case "$*" in
    "-Qp $pkg"|'-Q bili-music') echo 'bili-music 2' ;;
    "--noconfirm -U $pkg") : ;;
    *) return 1 ;;
  esac
}
''');
    await file.writeAsBytes(List<int>.filled(1024 * 1024, 0));
    await expectLater(
      install('arch', 'exit 126'),
      throwsA(
        isA<UpdateDownloadException>().having(
          (e) => e.message,
          'message',
          contains('取消'),
        ),
      ),
    );
  });
}
