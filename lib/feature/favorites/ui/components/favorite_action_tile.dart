import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

enum FavoriteAction {
  remove('取消收藏', HugeIcons.strokeRoundedHeartMinus),
  addToPlaylist('加到歌单', HugeIcons.strokeRoundedPlayListAdd),
  download('下载', HugeIcons.strokeRoundedDownload04),
  owner('查看UP主', HugeIcons.strokeRoundedUserCircle),
  statistics('统计', HugeIcons.strokeRoundedBarChart),
  playNext('下一首播放', HugeIcons.strokeRoundedNext),
  addParts('添加全部分P', HugeIcons.strokeRoundedLayersPlus),
  share('分享', HugeIcons.strokeRoundedShare01);

  const FavoriteAction(this.title, this.icon);

  final String title;
  final List<List<dynamic>> icon;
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
    return ListTile(
      leading: HugeIcon(icon: action.icon, size: 22, strokeWidth: 2),
      title: Text(action.title),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      onTap: onTap,
    );
  }
}
