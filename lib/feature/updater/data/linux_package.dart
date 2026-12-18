import 'dart:async';
import 'dart:ffi';
import 'dart:io';

String linuxAssetSuffix(String format) => switch (format) {
  'appimage' => '-linux-x86_64.AppImage',
  'deb' => '-linux-amd64.deb',
  'rpm' => '-linux-x86_64.rpm',
  'arch' => '-linux-x86_64.pkg.tar.zst',
  _ => throw ArgumentError.value(format, 'format'),
};

bool isAppImage(File file) {
  try {
    if (file.statSync().type != FileSystemEntityType.file) return false;
    final RandomAccessFile input = file.openSync();
    try {
      final String header = String.fromCharCodes(input.readSync(64));
      return header.length == 64 &&
          header.startsWith('\x7fELF\x02\x01') &&
          header.startsWith('AI\x02', 8) &&
          header.startsWith('\x3e\x00', 18);
    } finally {
      input.closeSync();
    }
  } on FileSystemException {
    return false;
  }
}

File? currentAppImage() => Abi.current() == Abi.linuxX64
    ? resolveAppImage(Platform.resolvedExecutable, Platform.environment)
    : null;

File? resolveAppImage(String executable, Map<String, String> environment) {
  final String? dir = environment['APPDIR'];
  final String? image = environment['APPIMAGE'];
  if (dir == null ||
      image == null ||
      !Directory(dir).isAbsolute ||
      !File(image).isAbsolute) {
    return null;
  }
  try {
    final String root = Directory(dir).resolveSymbolicLinksSync();
    final String sep = Platform.pathSeparator;
    if (executable != [root, 'usr', 'bin', 'bilimusic'].join(sep)) return null;
    final File file = File(File(image).resolveSymbolicLinksSync());
    return !file.path.startsWith('$root$sep') && isAppImage(file) ? file : null;
  } on FileSystemException {
    return null;
  }
}

const _installed = '/opt/bili-music/bilimusic';

Future<String?> detectLinuxPackage() async {
  if (Abi.current() != Abi.linuxX64) return null;
  if (currentAppImage() != null) return 'appimage';
  if (Platform.resolvedExecutable != _installed) return null;
  try {
    final File marker = File('/opt/bili-music/package-format');
    return await detectSystemPackage(
      await marker.exists() ? (await marker.readAsString()).trim() : null,
      Process.run,
    );
  } on FileSystemException {
    return null;
  }
}

Future<String?> detectSystemPackage(
  String? marker,
  Future<ProcessResult> Function(String, List<String>) run,
) async {
  const queries = {
    'deb': ('/usr/bin/dpkg-query', ['-S', _installed]),
    'rpm': ('/usr/bin/rpm', ['-qf', _installed, '--queryformat', '%{NAME}']),
    'arch': ('/usr/bin/pacman', ['-Qqo', _installed]),
  };
  for (final format in queries.keys) {
    if (marker != null && marker != format) continue;
    final (command, args) = queries[format]!;
    try {
      final result = await run(
        command,
        args,
      ).timeout(const Duration(seconds: 3));
      if (result.exitCode != 0) continue;
      final String owner = (result.stdout as String).trim();
      if (format == 'deb'
          ? owner == 'bili-music: $_installed' ||
                owner == 'bili-music:amd64: $_installed'
          : owner == 'bili-music') {
        return format;
      }
    } on ProcessException {
      continue;
    } on TimeoutException {
      continue;
    } on FormatException {
      continue;
    }
  }
  return null;
}
