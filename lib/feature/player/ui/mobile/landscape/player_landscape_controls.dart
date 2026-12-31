import 'package:bilimusic/core/theme/theme_colors.dart';
import 'package:bilimusic/feature/fm/ui/fm_controls.dart';
import 'package:bilimusic/feature/player/ui/mobile/player_orientation_button.dart';
import 'package:flutter/material.dart';
import 'package:kubai_icons/line.dart';

class PlayerLandscapeControls extends StatelessWidget {
  const PlayerLandscapeControls({
    super.key,
    required this.isFavorite,
    required this.onFavoriteToggle,
    required this.onToggleOrientation,
  });

  final bool isFavorite;
  final VoidCallback? onFavoriteToggle;
  final VoidCallback onToggleOrientation;

  @override
  Widget build(BuildContext context) {
    final ButtonStyle style = IconButton.styleFrom(
      foregroundColor: neutralColorOf(context),
      fixedSize: const Size.square(48),
      padding: EdgeInsets.zero,
      iconSize: 28,
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        PlayerOrientationButton(
          orientation: Orientation.landscape,
          onPressed: onToggleOrientation,
          style: style,
          size: 26,
        ),
        FmDislikeButton(color: neutralColorOf(context), iconSize: 28),
        IconButton(
          tooltip: isFavorite ? '取消喜欢' : '喜欢',
          onPressed: onFavoriteToggle,
          style: style,
          icon: KubaiLineIcon(
            KubaiLineIcons.heart,
            variant: isFavorite
                ? KubaiLineVariant.fill
                : KubaiLineVariant.outline,
          ),
        ),
      ],
    );
  }
}
