import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:bilimusic/feature/download/data/dio_download_transport.dart';
import 'package:bilimusic/feature/download/data/download_transport.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const DioDownloadTransport transport = DioDownloadTransport();
  late HttpServer server;
  late Directory directory;
  late File output;
  late List<String?> ranges;
  late List<String?> validators;
  late void Function(HttpRequest) serve;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('dio_audio_');
    output = File('${directory.path}/track.m4a.part');
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    ranges = [];
    validators = [];
    server.listen((request) {
      ranges.add(request.headers.value('range'));
      validators.add(request.headers.value('if-range'));
      serve(request);
    });
  });

  tearDown(() async {
    await server.close(force: true);
    await directory.delete(recursive: true);
  });

  Future<void> fetch({
    CancelToken? token,
    String path = 'music?token=secret',
    void Function(int, int)? progress,
  }) {
    return transport.fetch(
      DownloadRequest(
        url: 'http://127.0.0.1:${server.port}/$path',
        savePath: output.path,
        headers: const {'Cookie': 'session=secret'},
        cancelToken: token ?? CancelToken(),
        onProgress: progress ?? (_, _) {},
      ),
    );
  }

  void reply(
    HttpRequest request,
    String text, {
    int code = 200,
    String? range,
    String? tag,
  }) {
    final HttpResponse response = request.response;
    response.statusCode = code;
    if (tag != null) response.headers.set('etag', tag);
    if (range != null) response.headers.set('content-range', range);
    response.contentLength = text.length;
    response.add(ascii.encode(text));
    unawaited(response.close());
  }

  Future<void> interrupt({
    String? tag = '"original"',
    String? modified,
    bool cancel = false,
    bool disconnect = false,
  }) async {
    final CancelToken token = CancelToken();
    serve = (request) async {
      final Socket socket = await request.response.detachSocket(
        writeHeaders: false,
      );
      addTearDown(socket.destroy);
      socket.add(
        ascii.encode(
          'HTTP/1.1 200 OK\r\nContent-Length: 6\r\n'
          '${tag == null ? '' : 'ETag: $tag\r\n'}'
          '${modified == null ? '' : 'Last-Modified: $modified\r\n'}'
          'Connection: close\r\n\r\nabc',
        ),
      );
      await socket.flush();
      if (disconnect) await socket.close();
    };
    await expectLater(
      fetch(
        token: token,
        progress: (count, total) {
          expect(count, 3);
          expect(total, 6);
          if (!disconnect) token.cancel(cancel ? 'cancel' : 'pause');
        },
      ),
      throwsA(
        disconnect
            ? isA<DioException>()
            : predicate((error) => identical(error, token.cancelError)),
      ),
    );
    expect(await output.exists(), isFalse);
  }

  for (final bool disconnect in [false, true]) {
    test(
      'resume exact range after ${disconnect ? 'network loss' : 'pause'}',
      () async {
        await interrupt(disconnect: disconnect);
        for (final FileSystemEntity file in directory.listSync()) {
          final String content = await File(file.path).readAsString();
          expect(content, isNot(contains('secret')));
          expect(content, isNot(contains('http://')));
        }
        serve = (request) => reply(
          request,
          'def',
          code: 206,
          range: 'bytes 3-5/6',
          tag: '"original"',
        );
        int received = 0;
        await fetch(
          path: 'music?token=fresh',
          progress: (count, total) {
            expect(total, 6);
            received = count;
          },
        );
        expect(received, 6);
        expect(ranges, ['bytes=0-', 'bytes=3-']);
        expect(validators, [null, '"original"']);
        expect(await output.readAsString(), 'abcdef');
        expect(directory.listSync(), hasLength(1));
      },
    );
  }

  test(
    'a full response replaces the partial file rather than appending',
    () async {
      await interrupt();
      serve = (request) => reply(request, 'replacement', tag: '"new"');
      await fetch();
      expect(ranges.last, 'bytes=3-');
      expect(await output.readAsString(), 'replacement');
    },
  );

  for (final (String name, int code, String? range, String? tag) in [
    ('416', 416, 'bytes */6', null),
    ('invalid offset', 206, 'bytes 1-3/6', '"original"'),
    ('inconsistent length', 206, 'bytes 3-6/7', '"original"'),
    ('changed validator', 206, 'bytes 3-5/6', '"new"'),
    ('missing validator', 206, 'bytes 3-5/6', null),
  ]) {
    test('$name retries without Range and never mixes bytes', () async {
      await interrupt();
      serve = (request) {
        if (ranges.last == null) {
          reply(request, 'replacement');
        } else {
          reply(request, 'bad', code: code, range: range, tag: tag);
        }
      };
      await fetch();
      expect(ranges, ['bytes=0-', 'bytes=3-', null]);
      expect(validators.last, isNull);
      expect(await output.readAsString(), 'replacement');
    });
  }

  test('never trusts a partial from another resource', () async {
    await interrupt();
    serve = (request) => reply(
      request,
      'new',
      code: 206,
      range: 'bytes 0-2/3',
      tag: '"original"',
    );
    await fetch(path: 'other');
    expect(ranges.last, 'bytes=0-');
    expect(await output.readAsString(), 'new');
  });

  test('no resume without a strong validator', () async {
    await interrupt(tag: 'W/"weak"');
    expect(directory.listSync(), isEmpty);
    await interrupt(tag: null);
    expect(directory.listSync(), isEmpty);
  });

  test(
    'uses a matching modification date when the ETag is unavailable',
    () async {
      const String modified = 'Wed, 21 Oct 2015 07:28:00 GMT';
      await interrupt(tag: null, modified: modified);
      serve = (request) {
        request.response.headers.set('last-modified', modified);
        reply(request, 'def', code: 206, range: 'bytes 3-5/6');
      };
      await fetch();
      expect(validators.last, modified);
      expect(await output.readAsString(), 'abcdef');
    },
  );

  test(
    'an HTTP failure preserves its status and the resumable prefix',
    () async {
      await interrupt();
      serve = (request) => reply(request, 'denied', code: 403);
      await expectLater(
        fetch(),
        throwsA(
          isA<DioException>().having(
            (error) => error.response?.statusCode,
            'status',
            403,
          ),
        ),
      );
      serve = (request) => reply(
        request,
        'def',
        code: 206,
        range: 'bytes 3-5/6',
        tag: '"original"',
      );
      await fetch();
      expect(ranges, ['bytes=0-', 'bytes=3-', 'bytes=3-']);
      expect(await output.readAsString(), 'abcdef');
    },
  );

  test('cancel and discard remove the resume state', () async {
    await interrupt(cancel: true);
    expect(directory.listSync(), isEmpty);
    await interrupt();
    await transport.discard(output.path);
    await transport.discard(output.path);
    expect(directory.listSync(), isEmpty);
  });

  test('rejects invalid range or HTML even with success status', () async {
    serve = (request) => reply(request, 'bad', code: 206, range: 'bytes 0-1/3');
    await expectLater(fetch(), throwsA(isA<DownloadFailure>()));
    serve = (request) {
      request.response.headers.contentType = ContentType.html;
      reply(request, 'bad');
    };
    await expectLater(fetch(), throwsA(isA<DownloadFailure>()));
    expect(directory.listSync(), isEmpty);
  });
}
