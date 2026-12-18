import 'package:bilimusic/core/theme/theme_colors.dart';
import 'package:flutter/material.dart';

class PlayerLandscapeControls extends StatelessWidget {
  const PlayerLandscapeControls({
    super.key,
    required this.isFavorite,
    required this.onFavoriteToggle,
  });

  final bool isFavorite;
  final VoidCallback? onFavoriteToggle;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: isFavorite ? '取消喜欢' : '喜欢',
      onPressed: onFavoriteToggle,
      style: IconButton.styleFrom(
        foregroundColor: neutralColorOf(context),
        fixedSize: const Size.square(48),
        padding: EdgeInsets.zero,
        iconSize: 28,
      ),
      icon: Icon(
        isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
      ),
    );
  }
}
