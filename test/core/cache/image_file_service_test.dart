import 'dart:io';

import 'package:bilimusic/core/cache/app_cache_manager.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('only NetEase artwork omits the User-Agent header', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final agents = <String?>[];
    server.listen((request) {
      agents.add(request.headers.value(HttpHeaders.userAgentHeader));
      request.response.close();
    });
    final overrides = HttpOverrides.current;
    await HttpOverrides.runZoned(
      () async {
        final service = ImageFileService();
        for (final host in [
          'p1.music.126.net',
          'p2.music.126.net',
          'y.gtimg.cn',
        ]) {
          final response = await service.get('http://$host/cover.jpg');
          await response.content.drain<void>();
        }
      },
      createHttpClient: (context) {
        final client =
            overrides?.createHttpClient(context) ??
            _ClientFactory().createHttpClient(context);
        return client..findProxy = (_) => 'PROXY 127.0.0.1:${server.port}';
      },
    );
    expect(agents, [null, null, isNotNull]);
  });
}

class _ClientFactory extends HttpOverrides {}
