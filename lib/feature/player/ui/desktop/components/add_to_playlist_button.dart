import 'package:bilimusic/common/components/bar_icon_button.dart';
import 'package:bilimusic/common/icons/bm_icon.dart';
import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:bilimusic/feature/player/ui/components/player_collection_sheet.dart';
import 'package:flutter/material.dart';

class DesktopAddToPlaylistButton extends StatelessWidget {
  const DesktopAddToPlaylistButton({
    super.key,
    required this.item,
    this.size = 30,
    this.iconSize = 20,
  });

  final PlayableItem? item;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final PlayableItem? current = item;
    return BarIconButton(
      width: size,
      height: size,
      iconSize: iconSize,
      icon: IgnorePointer(
        ignoring: current == null,
        child: const BmIcon.folderPlus(),
      ),
      tooltip: '添加到歌单',
      onPressed: current == null
          ? null
          : () => showPlayerCollectionSheet(context: context, item: current),
    );
  }
}
