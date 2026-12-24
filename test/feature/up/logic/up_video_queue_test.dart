import 'package:bilimusic/common/domain/paged_state.dart';
import 'package:bilimusic/core/net/bili_client.dart';
import 'package:bilimusic/feature/up/data/bili_up_repository.dart';
import 'package:bilimusic/feature/up/domain/up_page_state.dart';
import 'package:bilimusic/feature/up/domain/up_video_item.dart';
import 'package:bilimusic/feature/up/domain/up_video_page_result.dart';
import 'package:bilimusic/feature/up/logic/up_video_queue.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'reuses loaded posts, fills to 90, and starts at the tapped post',
    () async {
      final repository = _Repository();
      final queue = await collectUpVideoQueue(
        repository: repository,
        mid: 1,
        state: _state(30),
        isActive: () => true,
        startItem: _video(12).toPlayableItem(),
      );

      expect(repository.pages, [2, 3]);
      expect(
        queue!.items.map((item) => item.aid),
        List.generate(90, (i) => i + 1),
      );
      expect(queue.items[queue.startIndex].aid, 12);
    },
  );

  test(
    'play all starts at the first post without fetching past the cap',
    () async {
      final repository = _Repository();
      final queue = await collectUpVideoQueue(
        repository: repository,
        mid: 1,
        state: _state(120),
        isActive: () => true,
      );

      expect(repository.pages, isEmpty);
      expect(queue!.startIndex, 0);
      expect(queue.items.first.aid, 1);
      expect(queue.items.last.aid, 90);
    },
  );

  test('a post past the cap starts a queue from that post', () async {
    final repository = _Repository();
    final queue = await collectUpVideoQueue(
      repository: repository,
      mid: 1,
      state: _state(120, hasMore: false),
      isActive: () => true,
      startItem: _video(102).toPlayableItem(),
    );

    expect(repository.pages, isEmpty);
    expect(queue!.startIndex, 0);
    expect(queue.items.first.aid, 102);
    expect(queue.items.last.aid, 120);
  });

  test('a failed page does not return a partial queue', () async {
    final repository = _Repository(failOnPage: 3);

    await expectLater(
      collectUpVideoQueue(
        repository: repository,
        mid: 1,
        state: _state(30),
        isActive: () => true,
      ),
      throwsStateError,
    );
    expect(repository.pages, [2, 3]);
  });
}

UpPageState _state(int count, {bool hasMore = true}) => UpPageState(
  videoFeed: const PagedState<UpVideoItem>().withFirstPage(
    List.generate(count, (i) => _video(i + 1)),
    page: count ~/ 30,
    hasMore: hasMore,
  ),
);

UpVideoItem _video(int id) => UpVideoItem(
  aid: id,
  bvid: 'BV$id',
  title: '$id',
  coverUrl: '',
  durationText: '',
  playCountText: '',
  danmakuCountText: '',
  publishTimeText: '',
  ownerMid: 1,
  ownerName: 'UP',
);

class _Repository extends BiliUpRepository {
  _Repository({this.failOnPage}) : super(_UnusedClient());

  final int? failOnPage;
  final pages = <int>[];

  @override
  Future<UpVideoPageResult> fetchVideos({
    required int mid,
    required int page,
    int pageSize = 30,
    String ownerName = '',
  }) async {
    pages.add(page);
    if (page == failOnPage) throw StateError('Failed to fetch page $page');
    return UpVideoPageResult(
      items: List.generate(
        pageSize,
        (i) => _video((page - 1) * pageSize + i + 1),
      ),
      page: page,
      hasMore: true,
    );
  }
}

class _UnusedClient implements BiliHttpClient {
  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
