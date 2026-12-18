import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:bilimusic/feature/player/domain/player_display_info.dart';
import 'package:bilimusic/feature/player/domain/player_state.dart';
import 'package:flutter/material.dart';

typedef PlayerPortraitData = ({
  PlayerState state,
  PlayableItem? item,
  PlayerDisplayInfo display,
  Color? coverColor,
  bool isFavorite,
  VoidCallback? onFavoriteToggle,
  VoidCallback onToggleSource,
  VoidCallback onToggleOrientation,
  ValueChanged<double> onSeek,
  ValueChanged<Duration> onSeekLyrics,
  VoidCallback onToggleQueueMode,
  VoidCallback onBackward,
  VoidCallback onTogglePlayback,
  VoidCallback onForward,
  VoidCallback onOpenQueue,
  VoidCallback? onPartTap,
  VoidCallback? onOpenCollectionSheet,
  VoidCallback? onOpenComments,
  void Function({WidgetBuilder? leading}) onOpenMenu,
});

class PlayerPortraitLayout extends StatelessWidget {
  const PlayerPortraitLayout({
    super.key,
    required this.background,
    required this.topBar,
    required this.topBarGap,
    required this.controller,
    required this.onPageChanged,
    required this.pages,
  });

  final Widget background;
  final Widget topBar;
  final double topBarGap;
  final PageController controller;
  final ValueChanged<int> onPageChanged;
  final List<Widget> pages;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: Stack(
        children: <Widget>[
          Positioned.fill(child: background),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  children: <Widget>[
                    topBar,
                    SizedBox(height: topBarGap),
                    Expanded(
                      child: PageView(
                        key: const PageStorageKey<String>('playerPages'),
                        controller: controller,
                        onPageChanged: onPageChanged,
                        children: pages,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
