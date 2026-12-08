import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:bilimusic/feature/updater/domain/update_release.dart';
import 'package:crypto/crypto.dart';

class DebugUpdateDownload {
  DebugUpdateDownload._();

  static const int _chunkBytes = 64 * 1024;
  static const int _chunkCount = 8;
  static const int sizeBytes = _chunkBytes * _chunkCount;
  static const String fileName = 'bilimusic-update-test.bin';

  static Future<void> run({
    required bool failDownload,
    required Future<void> Function(UpdateAsset asset) download,
  }) async {
    final Uint8List payload = Uint8List(sizeBytes);
    final HttpServer server = await HttpServer.bind(
      InternetAddress.loopbackIPv4,
      0,
    );
    server.listen((HttpRequest request) async {
      final HttpResponse response = request.response;
      try {
        if (failDownload) {
          response.statusCode = HttpStatus.serviceUnavailable;
        } else {
          response.bufferOutput = false;
          response.headers.contentLength = payload.length;
          await response.addStream(
            Stream<List<int>>.periodic(const Duration(milliseconds: 650), (
              int index,
            ) {
              final int start = index * _chunkBytes;
              return Uint8List.sublistView(payload, start, start + _chunkBytes);
            }).take(_chunkCount),
          );
        }
        await response.close();
      } on IOException {
        return;
      }
    });

    try {
      await download(
        UpdateAsset(
          name: fileName,
          downloadUrl: 'http://127.0.0.1:${server.port}/$fileName',
          sizeBytes: sizeBytes,
          sha256Hex: sha256.convert(payload).toString(),
        ),
      );
    } finally {
      await server.close(force: true);
    }
  }
}
