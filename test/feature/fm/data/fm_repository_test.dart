import 'dart:async';
import 'dart:io';

import 'package:bilimusic/core/net/bili_client.dart';
import 'package:bilimusic/feature/fm/data/fm_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

const _song = <String, dynamic>{
  'aid': 1,
  'cid': 2,
  'bvid': 'BV1234567890',
  'title': '夜曲',
  'owner': {'name': 'UP'},
  'duration': 245,
  'videos': 1,
  'tname': 'MV',
};

class _Client implements BiliHttpClient {
  int calls = 0;
  final seeds = <String>[];
  Completer<void>? gate;
  int code = 0;
  int status = 200;
  @override
  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    BiliRequestMode mode = BiliRequestMode.defaultCookie,
  }) async {
    calls++;
    seeds.add(queryParameters!['bvid'] as String);
    await gate?.future;
    expect(path, '/x/web-interface/archive/related');
    expect(mode, BiliRequestMode.anonymous);
    expect(options?.followRedirects, false);
    final request = RequestOptions(path: path);
    if (status != 200) {
      throw DioException(
        requestOptions: request,
        response: Response<Object?>(
          requestOptions: request,
          statusCode: status,
        ),
      );
    }
    return Response<T>(
      requestOptions: request,
      statusCode: 200,
      data: {
        'code': code,
        'data': [
          _song,
          _song,
          null,
          {'title': 'missing'},
          {..._song, 'bvid': 'BV1234567891', 'title': '枫，但只剩换气声'},
          {..._song, 'bvid': 'BV1234567892', 'videos': 4},
          {..._song, 'bvid': 'BV1234567893', 'duration': 20},
          {..._song, 'bvid': 'BV1234567894', 'tname': '鬼畜'},
          {..._song, 'bvid': 'BV1234567895', 'tname': '翻唱'},
          {..._song, 'bvid': 'BV1234567896', 'title': '夜曲【翻唱】'},
        ],
      } as T,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late Directory dir;
  late Box<String> prefs;
  late DateTime now;
  late _Client client;
  FmRepository repo() =>
      FmRepository(client: client, prefs: prefs, now: () => now);
  DailyRepository daily({Future<void> Function(Duration)? wait}) =>
      DailyRepository(
        client: client,
        prefs: prefs,
        now: () => now,
        wait:
            wait ??
            (duration) async {
              now = now.add(duration);
            },
      );
  const seed = 'BV0000000001';
  const other = 'BV0000000002';
  final rejected = throwsA(isA<FmException>());
  setUp(() async {
    dir = await Directory.systemTemp.createTemp('fm-repo-');
    Hive.init(dir.path);
    prefs = await Hive.openBox<String>('prefs');
    now = DateTime.utc(2026);
    client = _Client();
  });
  tearDown(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });
  test('filters rows and shares requests and cache across instances', () async {
    final first = repo().related(seed);
    final second = repo().related(seed);
    await expectLater(repo().related(other), rejected);
    final songs = await first;
    expect((await second), songs);
    expect(songs.single.title, '夜曲');
    final r = repo();
    expect(await r.related(seed), songs);
    expect(r.hits, 1);
    expect(client.calls, 1);
    now = now.add(const Duration(hours: 24));
    await r.related(seed);
    expect(client.calls, 2);
  });
  test('even clearing cache cannot bypass the FM gap', () async {
    final r = repo();
    await r.related(seed);
    await r.clearCache();
    now = now.add(const Duration(seconds: 4));
    await expectLater(repo().related(seed), rejected);
    now = now.add(const Duration(seconds: 1));
    await repo().related(other);
    expect(client.calls, 2);
  });
  for (final blocked in [429, 412, 403, -352, -509]) {
    test('risk signal $blocked stops all new requests for an hour', () async {
      if (blocked > 0) {
        client.status = blocked;
      } else {
        client.code = blocked;
      }
      await expectLater(repo().related(seed), rejected);
      now = now.add(const Duration(minutes: 59));
      await expectLater(repo().related(other), rejected);
      await expectLater(daily().related(other), rejected);
      expect(client.calls, 1);
      now = now.add(const Duration(minutes: 1));
      client.status = 200;
      client.code = 0;
      await repo().related(other);
      expect(client.calls, 2);
    });
  }
  test('errors back off exponentially without automatic retries', () async {
    client.status = 500;
    for (final minutes in [0, 1, 1]) {
      now = now.add(Duration(minutes: minutes));
      await expectLater(repo().related(seed), rejected);
    }
    expect(client.calls, 2);
  });
  test('rolling budget caps FM requests at forty per hour', () async {
    for (var i = 0; i < 40; i++) {
      await repo().related('BV${i.toString().padLeft(10, '0')}');
      now = now.add(const Duration(minutes: 1));
    }
    await expectLater(repo().related('BV9999999999'), rejected);
    expect(client.calls, 40);
    now = now.add(const Duration(minutes: 20));
    await repo().related('BV9999999999');
    expect(client.calls, 41);
  });

  test('daily quota persists until local midnight, separate from FM', () async {
    now = DateTime(2026, 5, 4, 23, 59);
    for (var i = 0; i < 25; i++) {
      await daily().related('BV${i.toString().padLeft(10, '0')}');
    }
    expect(now.second, 24);
    await expectLater(daily().related('BV9999999999'), rejected);
    await repo().related('BV8888888888');
    await daily().related('BV8888888888');
    expect(client.calls, 26);
    now = DateTime(2026, 5, 5);
    await daily().related('BV9999999999');
    expect(client.calls, 27);
  });

  test('same seed coalesces, FM goes before pending daily work', () async {
    final first = daily().related(seed);
    final copy = repo().related(seed);
    final fm = repo().related(other);
    await Future.wait([first, copy, fm]);
    expect(client.seeds, [other, seed]);
    expect(await repo().related(seed), await first);
    expect(client.calls, 2);
  });

  test(
    'running daily fetch finishes before queued FM and next daily',
    () async {
      client.gate = Completer<void>();
      final first = daily().related(seed);
      await Future<void>.delayed(Duration.zero);
      final next = daily().related(other);
      final fm = repo().related('BV3333333333');
      client.gate!.complete();
      await Future.wait([first, next, fm]);
      expect(client.seeds, [seed, 'BV3333333333', other]);
    },
  );

  test('FM can interrupt a pending daily gap', () async {
    await daily().related(seed);
    final waiting = Completer<void>();
    final pending = daily(
      wait: (duration) async {
        if (!waiting.isCompleted) {
          waiting.complete();
          return Completer<void>().future;
        }
        now = now.add(duration);
      },
    ).related(other);
    await waiting.future;
    await repo().related('BV3333333333');
    await pending;
    expect(client.seeds, [seed, 'BV3333333333', other]);
  });

  test('daily risk is shared but ordinary failure is isolated', () async {
    client.status = 500;
    await expectLater(daily().related(seed), rejected);
    client.status = 200;
    await repo().related(other);
    now = now.add(const Duration(minutes: 1));
    client.code = -352;
    await expectLater(daily().related(seed), rejected);
    await expectLater(repo().related(seed), rejected);
    expect(client.calls, 3);
  });
}
