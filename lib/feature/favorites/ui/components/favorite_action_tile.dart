import 'package:bilimusic/common/icons/bm_icon.dart';
import 'package:flutter/material.dart';
import 'package:kubai_icons/line.dart';

enum FavoriteAction {
  remove('取消收藏', KubaiLineIcon(KubaiLineIcons.bookmarkMinus)),
  addToPlaylist('加到歌单', BmIcon.folderPlus()),
  download('下载', KubaiLineIcon(KubaiLineIcons.download)),
  owner('查看UP主', KubaiLineIcon(KubaiLineIcons.userRound)),
  statistics('统计', KubaiLineIcon(KubaiLineIcons.chartBar)),
  playNext('下一首播放', KubaiLineIcon(KubaiLineIcons.skipForward)),
  addParts('添加全部分P', KubaiLineIcon(KubaiLineIcons.layersPlus)),
  share('分享', KubaiLineIcon(KubaiLineIcons.share));

  const FavoriteAction(this.title, this.icon);

  final String title;
  final Widget icon;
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
        leading: IconTheme.merge(
          data: const IconThemeData(size: 22),
          child: action.icon,
        ),
        title: Text(action.title),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        onTap: onTap,
      ),
    );
  }
}
