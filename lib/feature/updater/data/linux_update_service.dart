import 'dart:io';

import 'package:bilimusic/feature/updater/data/linux_package.dart';
import 'package:bilimusic/feature/updater/data/linux_system_install.dart';
import 'package:bilimusic/feature/updater/data/update_repository.dart';
import 'package:bilimusic/feature/updater/domain/update_release.dart';

UpdateAsset? selectLinuxAsset(UpdateRelease release, String? format) {
  if (format == null ||
      !RegExp(r'^v\d+\.\d+\.\d+(-[\w.-]+)?$').hasMatch(release.tagName)) {
    return null;
  }
  final String name =
      'bili-music-${release.tagName}${linuxAssetSuffix(format)}';
  final String url =
      '${UpdateRepository.releaseListUrl}/download/${release.tagName}/$name';
  return release.assets
      .where(
        (asset) =>
            asset.name == name &&
            asset.downloadUrl == url &&
            asset.sizeBytes > 0 &&
            RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(asset.sha256Hex ?? ''),
      )
      .firstOrNull;
}

Future<void> installLinuxUpdate(File file, UpdateAsset asset) async {
  final String? format = await detectLinuxPackage();
  if (format == null ||
      !asset.name.endsWith(linuxAssetSuffix(format)) ||
      asset.sha256Hex == null) {
    throw const UpdateDownloadException('无法确认当前安装格式，请手动升级');
  }
  if (format == 'appimage') {
    final File? image = currentAppImage();
    if (image == null) throw const UpdateDownloadException('找不到当前 AppImage');
    await replaceAppImage(image, file, asset);
  } else {
    final String executable = Platform.resolvedExecutable;
    await installLinuxSystemPackage(format, file, sha256Hex: asset.sha256Hex!);
    await _restart(executable);
  }
}

Future<void> replaceAppImage(
  File image,
  File download,
  UpdateAsset asset,
) async {
  final Directory stage = await image.parent.createTemp('.bilimusic-');
  final File backup = File('${stage.path}/previous');
  try {
    final File next = await download.copy('${stage.path}/next');
    await UpdateRepository.verifyInstaller(next, asset);
    if (!isAppImage(next)) {
      throw const UpdateDownloadException('下载的文件不是有效的 AppImage');
    }
    final mode = ((await image.stat()).mode & 0x1ff) | 0x1c0;
    final chmod = await Process.run('/usr/bin/chmod', [
      mode.toRadixString(8),
      next.path,
    ]);
    final link = await Process.run('/usr/bin/ln', [image.path, backup.path]);
    if (chmod.exitCode != 0 || link.exitCode != 0) {
      throw const UpdateDownloadException('无法准备 AppImage，请检查文件格式和目录权限');
    }
    await next.rename(image.path);
    try {
      await _restart(image.path, stage: stage.path);
    } on Object {
      await backup.rename(image.path);
      rethrow;
    }
  } on Object {
    if (!await backup.exists() ||
        await FileSystemEntity.identical(backup.path, image.path)) {
      await stage.delete(recursive: true);
    }
    rethrow;
  }
}

Future<void> _restart(String executable, {String stage = ''}) async {
  await Process.start(
    '/bin/sh',
    ['-c', linuxRestartScript, 'bilimusic-restart', '$pid', executable, stage],
    workingDirectory: '/',
    mode: ProcessStartMode.detached,
  );
}

const linuxRestartScript = r'''
while kill -0 "$1" 2>/dev/null; do sleep 0.2; done
if [ -z "$3" ]; then exec "$2"; fi
unset APPDIR APPIMAGE ARGV0 OWD LD_LIBRARY_PATH
BILIMUSIC_UPDATE_DIR="$3" "$2" &
child=$!
while [ ! -f "$3/ready" ] && kill -0 "$child" 2>/dev/null; do sleep 0.2; done
if [ -f "$3/ready" ]; then
  rm -f -- "$3/previous" "$3/ready"
  rmdir -- "$3"
elif mv -f -- "$3/previous" "$2"; then
  rmdir -- "$3"
  exec "$2"
fi
''';

Future<void> confirmLinuxUpdate() async {
  final String? stage = Platform.environment['BILIMUSIC_UPDATE_DIR'];
  if (stage == null) return;
  final File? image = currentAppImage();
  if (image == null ||
      Directory(stage).parent.path != image.parent.path ||
      !stage.startsWith('${image.parent.path}/.bilimusic-')) {
    return;
  }
  try {
    await File('$stage/ready').create(exclusive: true);
  } on FileSystemException {
    return;
  }
}
