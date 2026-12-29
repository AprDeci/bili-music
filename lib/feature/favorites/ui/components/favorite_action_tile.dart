import 'package:flutter/material.dart';
import 'package:kubai_icons/line.dart';

enum FavoriteAction {
  remove('取消收藏', KubaiLineIcons.bookmarkMinus),
  addToPlaylist('加到歌单', KubaiLineIcons.listPlus),
  download('下载', KubaiLineIcons.download),
  owner('查看UP主', KubaiLineIcons.userRound),
  statistics('统计', KubaiLineIcons.chartBar),
  playNext('下一首播放', KubaiLineIcons.skipForward),
  addParts('添加全部分P', KubaiLineIcons.layersPlus),
  share('分享', KubaiLineIcons.share);

  const FavoriteAction(this.title, this.icon);

  final String title;
  final KubaiLineIconData icon;
}

class FavoriteActionTile extends StatelessWidget {
  const FavoriteActionTile({
    super.key,
    required this.action,
    required this.onTap,
  });

  final FavoriteAction action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return KubaiMotionArea(
      child: ListTile(
        leading: KubaiLineIcon(action.icon, size: 22),
        title: Text(action.title),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        onTap: onTap,
      ),
    );
  }
}
