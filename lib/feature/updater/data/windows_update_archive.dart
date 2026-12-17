import 'dart:io';
import 'dart:isolate';

import 'package:archive/archive.dart';
import 'package:bilimusic/feature/updater/data/update_repository.dart';
import 'package:bilimusic/feature/updater/domain/update_release.dart';
import 'package:crypto/crypto.dart';
import 'package:desktop_updater/desktop_updater.dart';

abstract final class WindowsUpdateArchive {
  static const int maximumSize = 256 * 1024 * 1024;

  static UpdateRelease release(ReleaseDescriptor descriptor, String arch) {
    final artifact = descriptor.artifact;
    final tag = 'v${descriptor.version}';
    final name = 'bilimusic-$tag-windows-$arch-update.zip';
    const releases = UpdateRepository.releaseListUrl;
    if ((arch != 'x64' && arch != 'arm64') ||
        descriptor.packageId != 'bilimusic.$arch' ||
        descriptor.platform != 'windows' ||
        descriptor.channel != 'stable' ||
        descriptor.install.strategy != 'bilimusicInno' ||
        !RegExp(r'^\d+\.\d+\.\d+$').hasMatch(descriptor.version) ||
        artifact.kind != 'zip' ||
        artifact.url.toString() != '$releases/download/$tag/$name' ||
        artifact.length <= 0 ||
        artifact.length > maximumSize ||
        !RegExp(r'^[0-9a-f]{64}$').hasMatch(artifact.sha256)) {
      throw const UpdateDownloadException('Windows 更新包与当前应用不匹配');
    }
    return UpdateRelease(
      tagName: tag,
      title: tag,
      body: '',
      htmlUrl: '$releases/tag/$tag',
      assets: [
        UpdateAsset(
          name: name,
          downloadUrl: artifact.url.toString(),
          sizeBytes: artifact.length,
          sha256Hex: artifact.sha256,
        ),
      ],
    );
  }

  static Future<File> extract(File zip, UpdateAsset asset) => Isolate.run(() {
    if (asset.sizeBytes <= 0 ||
        asset.sizeBytes > maximumSize ||
        zip.lengthSync() != asset.sizeBytes) {
      throw const UpdateDownloadException('更新包大小异常');
    }
    final bytes = zip.readAsBytesSync();
    if (bytes.length != asset.sizeBytes ||
        sha256.convert(bytes).toString() != asset.sha256Hex) {
      throw const UpdateDownloadException('更新包校验失败，请重新下载');
    }
    final directory = ZipDirectory();
    final headers = directory
        .headers(InputMemoryStream(bytes), verify: true)
        .take(2)
        .toList();
    const invalid = UpdateDownloadException('更新包格式不正确，请手动安装');
    if (headers.length != 1 || directory.totalCentralDirectoryEntries != 1) {
      throw invalid;
    }
    final header = headers.single;
    final type = (header.externalFileAttributes >> 16) & 0xf000;
    if (header.filename != 'setup.exe' ||
        (type != 0 && type != 0x8000) ||
        (header.externalFileAttributes & 0x10) != 0 ||
        header.compressionMethod != ZipFile.zipCompressionStore ||
        header.generalPurposeBitFlag.isOdd ||
        header.uncompressedSize != header.compressedSize ||
        header.uncompressedSize < 2 ||
        header.uncompressedSize > bytes.length) {
      throw invalid;
    }
    final file = header.file;
    if (file == null ||
        file.filename != 'setup.exe' ||
        file.flags.isOdd ||
        file.compressionMethod != CompressionType.none ||
        file.unsupportedMethod != null) {
      throw invalid;
    }
    final content = file.getStream().toUint8List();
    if (content.length != header.uncompressedSize ||
        content[0] != 0x4d ||
        content[1] != 0x5a) {
      throw invalid;
    }
    final stage = zip.parent.createTempSync('install-');
    final setup = File.fromUri(stage.uri.resolve('setup.exe'));
    setup.writeAsBytesSync(content, flush: true);
    return setup;
  });
}
