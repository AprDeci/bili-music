import 'package:bilimusic/core/net/bili_client.dart';
import 'package:bilimusic/feature/up/data/bili_up_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'requests 30 uploads per page and stops at the reported total',
    () async {
      final client = _FakeBiliHttpClient();
      final repository = BiliUpRepository(client);

      final firstPage = await repository.fetchVideos(mid: 123, page: 1);
      final secondPage = await repository.fetchVideos(mid: 123, page: 2);

      expect(client.queries, <Map<String, dynamic>>[
        <String, dynamic>{'mid': 123, 'pn': 1, 'ps': 30, 'order': 'pubdate'},
        <String, dynamic>{'mid': 123, 'pn': 2, 'ps': 30, 'order': 'pubdate'},
      ]);
      expect(firstPage.page, 1);
      expect(firstPage.hasMore, isTrue);
      expect(secondPage.page, 2);
      expect(secondPage.hasMore, isFalse);
    },
  );
}

class _FakeBiliHttpClient implements BiliHttpClient {
  final queries = <Map<String, dynamic>>[];

  @override
  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool requiresAuth = false,
    bool requiresWbi = false,
    BiliRequestMode mode = BiliRequestMode.defaultCookie,
    Options? options,
  }) async {
    expect(path, '/x/space/wbi/arc/search');
    queries.add(queryParameters!);
    return <String, dynamic>{
      'data': <String, dynamic>{
        'list': <String, dynamic>{'vlist': <Map<String, dynamic>>[]},
        'page': <String, dynamic>{'pn': queryParameters['pn'], 'count': 60},
      },
    };
  }

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
