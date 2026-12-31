import 'dart:convert';
import 'dart:io';

import 'package:bilimusic/feature/download/data/download_transport.dart';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';

typedef _Resume = ({int offset, String validator, int total});

class DioDownloadTransport implements DownloadTransport {
  const DioDownloadTransport();

  @override
  Future<void> discard(String savePath) async {
    for (final String suffix in <String>['.resume', '.incomplete', '']) {
      await _remove(File('$savePath$suffix'));
    }
  }

  static Future<void> _remove(File file) async {
    if (await file.exists()) await file.delete();
  }

  @override
  Future<void> fetch(DownloadRequest request) async {
    final File pending = File('${request.savePath}.incomplete');
    final File metadata = File('${request.savePath}.resume');
    final Uri uri = Uri.parse(request.url);
    final String resource = sha256
        .convert(utf8.encode('${uri.origin}${uri.path}'))
        .toString();
    try {
      final _Resume? resume = await _restore(pending, metadata, resource);
      for (final bool range in <bool>[true, false]) {
        _checkCancelled(request);
        final Dio dio = Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 20),
            receiveTimeout: const Duration(seconds: 45),
          ),
        );
        try {
          final Response<ResponseBody> response = await dio.get<ResponseBody>(
            request.url,
            cancelToken: request.cancelToken,
            options: Options(
              responseType: ResponseType.stream,
              receiveDataWhenStatusError: false,
              validateStatus: (code) =>
                  code == 200 || code == 206 || (range && code == 416),
              headers: <String, String>{
                ...request.headers,
                'Accept-Encoding': 'identity',
                if (range) 'Range': 'bytes=${resume?.offset ?? 0}-',
                if (range && resume != null) 'If-Range': resume.validator,
              },
            ),
          );
          final Headers headers = response.headers;
          final bool partial = response.statusCode == 206;
          final int offset = partial && range ? resume?.offset ?? 0 : 0;
          final int length =
              int.tryParse(headers.value('content-length') ?? '') ?? -1;
          final String? validator = _validator(headers);
          final int? total = partial
              ? _rangeTotal(headers.value('content-range'), length, offset)
              : length;
          if (response.statusCode == 416 ||
              total == null ||
              (partial && !range) ||
              (!partial && headers.value('content-range') != null) ||
              (offset > 0 &&
                  (validator != resume!.validator || total != resume.total))) {
            if (range) continue;
            throw DownloadFailure(
              DownloadIssue.invalidFile,
              statusCode: response.statusCode,
            );
          }
          final String type =
              headers.value('content-type')?.toLowerCase() ?? '';
          final String encoding =
              headers.value('content-encoding')?.toLowerCase() ?? 'identity';
          if (type.startsWith('text/html') ||
              type.contains('json') ||
              type.contains('xml') ||
              encoding != 'identity' ||
              total == 0) {
            throw DownloadFailure(
              DownloadIssue.invalidFile,
              statusCode: response.statusCode,
            );
          }
          _checkCancelled(request);
          if (offset == 0) {
            await _remove(metadata);
            await _remove(pending);
            if (validator != null && total > 0) {
              await metadata.writeAsString(
                jsonEncode([resource, validator, total]),
                flush: true,
              );
            }
          }
          await _write(request, response, pending, offset, total);
          await pending.rename(request.savePath);
          await _remove(metadata);
          _checkCancelled(request);
          return;
        } finally {
          dio.close(force: true);
        }
      }
    } on Object {
      if (request.cancelToken.isCancelled && !request.paused) {
        await discard(request.savePath);
      } else if (!await metadata.exists()) {
        await _remove(pending);
      }
      _checkCancelled(request);
      rethrow;
    }
  }

  static void _checkCancelled(DownloadRequest request) {
    if (request.cancelToken.isCancelled) throw request.cancelToken.cancelError!;
  }

  static Future<void> _write(
    DownloadRequest request,
    Response<ResponseBody> response,
    File pending,
    int offset,
    int total,
  ) async {
    final RandomAccessFile output = await pending.open(
      mode: offset > 0 ? FileMode.append : FileMode.write,
    );
    int received = offset;
    try {
      await for (final List<int> bytes in response.data!.stream) {
        _checkCancelled(request);
        received += bytes.length;
        if (total > 0 && received > total) {
          throw const DownloadFailure(DownloadIssue.invalidFile);
        }
        await output.writeFrom(bytes);
        request.onProgress(received, total);
        _checkCancelled(request);
      }
    } on HttpException catch (error) {
      throw DioException(
        requestOptions: response.requestOptions,
        type: DioExceptionType.connectionError,
        error: error,
      );
    } finally {
      await output.close();
    }
    _checkCancelled(request);
    if (received == 0 || (total > 0 && received != total)) {
      throw const DownloadFailure(DownloadIssue.invalidFile);
    }
  }

  static int? _rangeTotal(String? value, int length, int offset) {
    final RegExpMatch? match = RegExp(r'^bytes (\d+)-(\d+)/(\d+)$')
        .firstMatch(value ?? '');
    if (match == null) return null;
    final int? total = int.tryParse(match[3]!);
    if (total == null ||
        total <= offset ||
        int.tryParse(match[1]!) != offset ||
        int.tryParse(match[2]!) != total - 1 ||
        (length >= 0 && length != total - offset)) {
      return null;
    }
    return total;
  }

  static String? _validator(Headers headers) {
    final String? tag = headers.value('etag');
    if (tag != null) return RegExp(r'^"[!#-~]*"$').hasMatch(tag) ? tag : null;
    final String? modified = headers.value('last-modified');
    if (modified == null) return null;
    try {
      return HttpDate.format(HttpDate.parse(modified));
    } on HttpException {
      return null;
    }
  }

  static Future<_Resume?> _restore(
    File pending,
    File metadata,
    String resource,
  ) async {
    if (!await pending.exists() || !await metadata.exists()) return null;
    try {
      final Object? data = jsonDecode(await metadata.readAsString());
      if (data case [String key, String validator, int total]
          when key == resource && !validator.contains(RegExp(r'[\r\n]'))) {
        final int offset = await pending.length();
        if (offset > 0 && offset < total) {
          return (offset: offset, validator: validator, total: total);
        }
      }
    } on FormatException {
      return null;
    }
    return null;
  }
}
