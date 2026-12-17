import 'package:bilimusic/feature/player/domain/player_style.dart';
import 'package:bilimusic/feature/player/ui/mobile/portrait/classic_player_view.dart';
import 'package:bilimusic/feature/player/ui/mobile/portrait/immersive_player_view.dart';
import 'package:bilimusic/feature/player/ui/mobile/portrait/player_portrait_layout.dart';
import 'package:bilimusic/feature/player/ui/mobile/portrait/vinyl/vinyl_player_view.dart';
import 'package:flutter/material.dart';

class PlayerStyleView extends StatelessWidget {
  const PlayerStyleView({
    super.key,
    required this.style,
    required this.data,
    required this.controller,
    required this.currentPage,
    required this.onPageChanged,
  });

  final PlayerStyle style;
  final PlayerPortraitData data;
  final PageController controller;
  final int currentPage;
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context) => switch (style) {
    PlayerStyle.vinyl => VinylPlayerView(
      data: data,
      controller: controller,
      currentPage: currentPage,
      onPageChanged: onPageChanged,
    ),
    PlayerStyle.classic => ClassicPlayerView(
      data: data,
      controller: controller,
      currentPage: currentPage,
      onPageChanged: onPageChanged,
    ),
    PlayerStyle.immersiveCover => ImmersivePlayerView(
      data: data,
      controller: controller,
      currentPage: currentPage,
      onPageChanged: onPageChanged,
    ),
  };
}
