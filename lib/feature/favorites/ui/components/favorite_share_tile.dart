import 'package:bilimusic/feature/favorites/domain/favorite_entry.dart';
import 'package:bilimusic/feature/favorites/ui/components/favorite_current_track_overlay.dart';
import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:bilimusic/feature/player/domain/player_display_info.dart';
import 'package:bilimusic/feature/player/logic/display/player_display_provider.dart';
import 'package:bilimusic/feature/player/logic/player_controller.dart';
import 'package:bilimusic/feature/player/ui/components/player_share_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hugeicons/hugeicons.dart';

class FavoriteShareTile extends ConsumerWidget {
  const FavoriteShareTile({
    super.key,
    required this.entry,
    required this.item,
    required this.pageContext,
  });

  final FavoriteEntry entry;
  final PlayableItem item;
  final BuildContext pageContext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListTile(
      leading: const HugeIcon(icon: HugeIcons.strokeRoundedShare01),
      title: const Text('分享'),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      onTap: () async {
        final player = ref.read(playerControllerProvider);
        final current = findCurrentFavoriteEntry([entry], player.currentItem);
        final display = current == null
            ? const PlayerDisplayInfo()
            : ref.read(playerDisplayProvider);
        Navigator.of(context).pop();
        if (!pageContext.mounted) return;
        await showPlayerShareSheet(
          pageContext,
          item,
          current == null ? Duration.zero : player.position,
          display,
        );
      },
    );
  }
}
