import 'package:bilimusic/feature/player/logic/display/player_cover_color_provider.dart';
import 'package:bilimusic/feature/player/ui/components/player_dynamic_backdrop.dart';
import 'package:bilimusic/feature/player/ui/lyrics/player_lyric_page.dart';
import 'package:bilimusic/feature/player/ui/mobile/portrait/classic_player_main_page.dart';
import 'package:bilimusic/feature/player/ui/mobile/portrait/player_meta_page.dart';
import 'package:bilimusic/feature/player/ui/mobile/portrait/player_portrait_layout.dart';
import 'package:bilimusic/feature/player/ui/mobile/portrait/player_top_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ClassicPlayerView extends ConsumerWidget {
  const ClassicPlayerView({
    super.key,
    required this.data,
    required this.controller,
    required this.currentPage,
    required this.onPageChanged,
  });

  final PlayerPortraitData data;
  final PageController controller;
  final int currentPage;
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<Color>? palette = ref
        .watch(mobilePlayerBackdropPaletteProvider)
        .value;
    return PlayerPortraitLayout(
      background: PlayerDynamicBackdrop(
        baseColor: palette?.firstOrNull ?? data.coverColor,
        transitionColor: palette?.skip(1).firstOrNull,
        variant: PlayerBackdropVariant.mobile,
      ),
      topBar: PlayerTopBar(
        currentPage: currentPage,
        onBack: () => Navigator.of(context).maybePop(),
        onToggleOrientation: data.onToggleOrientation,
        onOpenMenu: data.onOpenMenu,
      ),
      topBarGap: 0,
      controller: controller,
      onPageChanged: onPageChanged,
      pages: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
          child: PlayerMetaPage(state: data.state, item: data.item),
        ),
        ClassicPlayerMainPage(data: data),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 18, 4, 0),
          child: PlayerLyricPage(
            state: data.state,
            item: data.item,
            isActive: currentPage == 2,
            onSeek: data.onSeekLyrics,
            onTogglePlayback: data.onTogglePlayback,
            activeColor: data.coverColor,
          ),
        ),
      ],
    );
  }
}
