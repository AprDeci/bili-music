import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:bilimusic/feature/up/data/bili_up_exception.dart';
import 'package:bilimusic/feature/up/data/bili_up_repository.dart';
import 'package:bilimusic/feature/up/domain/up_page_state.dart';

const int upVideoQueueLimit = 90;
const int _maxAdditionalPages = 3;

typedef UpVideoQueue = ({List<PlayableItem> items, int startIndex});

Future<UpVideoQueue?> collectUpVideoQueue({
  required BiliUpRepository repository,
  required int mid,
  required UpPageState state,
  required bool Function() isActive,
  PlayableItem? startItem,
}) async {
  final loaded = <String, PlayableItem>{};
  for (final video in state.videos) {
    final item = video.toPlayableItem();
    loaded.putIfAbsent(item.stableId, () => item);
  }
  final items = loaded.values.toList();
  var startIndex = 0;
  if (startItem != null) {
    startIndex = items.indexWhere(
      (item) => item.stableId == startItem.stableId,
    );
    if (startIndex < 0) {
      return null;
    }
    if (startIndex >= upVideoQueueLimit) {
      items.removeRange(0, startIndex);
      startIndex = 0;
    }
  }

  var pageNumber = state.videoPage;
  var hasMore = state.hasMoreVideos;
  final seen = items.map((item) => item.stableId).toSet();
  for (
    var fetched = 0;
    fetched < _maxAdditionalPages &&
        isActive() &&
        hasMore &&
        items.length < upVideoQueueLimit;
    fetched++
  ) {
    final page = await repository.fetchVideos(
      mid: mid,
      page: pageNumber + 1,
      ownerName: state.profile?.name ?? '',
    );
    if (!isActive()) {
      return null;
    }
    if (page.page <= pageNumber || (page.items.isEmpty && page.hasMore)) {
      throw const BiliUpException('无法继续加载投稿');
    }
    pageNumber = page.page;
    hasMore = page.hasMore;
    for (final video in page.items) {
      final item = video.toPlayableItem();
      if (seen.add(item.stableId)) {
        items.add(item);
      }
    }
  }

  if (!isActive() || items.isEmpty) {
    return null;
  }
  return (
    items: items.take(upVideoQueueLimit).toList(),
    startIndex: startIndex,
  );
}
