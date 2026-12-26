import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:bilimusic/feature/player/domain/player_display_info.dart';

class PlayerShare {
  const PlayerShare(this.item, this.position, this.display);

  static const String project = 'AprDeci/bili-music';
  static const String slogan = '把 B 站听成歌单';

  final PlayableItem item;
  final Duration position;
  final PlayerDisplayInfo display;

  String get title =>
      display.title ?? item.lyricSearchTitles.firstOrNull ?? videoId;
  String get artist => display.artist ?? item.author;
  String get systemText =>
      '$title\n$link\n\n来自 BiliMusic · GitHub: $project';
  String get cover => display.coverUrl ?? item.coverUrl;
  String get videoId => item.bvid.isEmpty ? 'av${item.aid}' : item.bvid;
  int get page => (item.page ?? 0) > 0 ? item.page! : 1;
  Uri get link =>
      Uri.https('www.bilibili.com', '/video/$videoId', <String, String>{
        'p': '$page',
        't': '${position.isNegative ? 0 : position.inSeconds}',
      });
}
