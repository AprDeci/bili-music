import 'dart:math' as math;

import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:bilimusic/feature/player/domain/player_display_info.dart';
import 'package:bilimusic/feature/player/domain/player_state.dart';
import 'package:bilimusic/feature/player/logic/player_controller.dart';
import 'package:bilimusic/feature/player/ui/components/player_artwork.dart';
import 'package:bilimusic/feature/player/ui/components/player_controls.dart';
import 'package:bilimusic/feature/player/ui/lyrics/player_lyric_page.dart';
import 'package:bilimusic/feature/player/ui/mobile/landscape/player_cover_browser_page.dart';
import 'package:bilimusic/feature/player/ui/mobile/landscape/player_landscape_controls.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class PlayerLandscapePage extends ConsumerWidget {
  const PlayerLandscapePage({
    super.key,
    required this.state,
    required this.item,
    required this.display,
    required this.isFavorite,
    required this.onFavoriteToggle,
    required this.onToggleOrientation,
    this.activeColor,
  });

  final PlayerState state;
  final PlayableItem? item;
  final PlayerDisplayInfo display;
  final bool isFavorite;
  final VoidCallback? onFavoriteToggle;
  final VoidCallback onToggleOrientation;
  final Color? activeColor;

  Future<void> _browseCovers(BuildContext context, WidgetRef ref) async {
    final PlayerState initial = ref.read(playerControllerProvider);
    if (!initial.hasQueue) {
      return;
    }
    final PlayableItem? selected = await Navigator.of(context)
        .push<PlayableItem>(
          MaterialPageRoute<PlayableItem>(
            builder: (BuildContext context) => PlayerCoverBrowserPage(
              queue: List<PlayableItem>.unmodifiable(initial.queue),
              initialIndex: initial.hasActiveQueueIndex
                  ? initial.currentQueueIndex!
                  : 0,
              activeColor: activeColor,
            ),
          ),
        );
    if (!context.mounted || selected == null) {
      return;
    }
    final PlayerState current = ref.read(playerControllerProvider);
    final int index = current.queue.indexWhere(
      (PlayableItem candidate) => candidate.contentId == selected.contentId,
    );
    if (index < 0 || current.currentQueueIndex == index) {
      return;
    }
    await ref.read(playerControllerProvider.notifier).skipToQueueIndex(index);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PlayerController controller = ref.read(
      playerControllerProvider.notifier,
    );

    return _LandscapeLayout(
      artwork: Semantics(
        button: state.hasQueue,
        label: '浏览播放队列封面',
        child: GestureDetector(
          onTap: state.hasQueue ? () => _browseCovers(context, ref) : null,
          child: Hero(
            tag: 'artwork',
            child: PlayerArtworkFrame(
              coverUrl: display.coverUrl ?? '',
              borderRadius: 12,
            ),
          ),
        ),
      ),
      display: display,
      lyrics: PlayerLyricPage(
        state: state,
        item: item,
        isActive: true,
        onSeek: controller.seek,
        activeColor: activeColor,
        showToolbar: false,
        landscape: true,
      ),
      controls: PlayerLandscapeControls(
        onToggleOrientation: onToggleOrientation,
        isFavorite: isFavorite,
        onFavoriteToggle: onFavoriteToggle,
      ),
      error: state.hasError ? PlayerPlaybackStatusChip(state: state) : null,
      playing: state.isPlaying,
      onPlay: state.hasQueue && !state.isLoading
          ? controller.togglePlayback
          : null,
    );
  }
}

class _LandscapeLayout extends StatefulWidget {
  const _LandscapeLayout({
    required this.artwork,
    required this.display,
    required this.lyrics,
    required this.controls,
    required this.error,
    required this.playing,
    required this.onPlay,
  });
  final Widget artwork;
  final PlayerDisplayInfo display;
  final Widget lyrics;
  final Widget controls;
  final Widget? error;
  final bool playing;
  final VoidCallback? onPlay;

  @override
  State<_LandscapeLayout> createState() => _LandscapeLayoutState();
}

class _LandscapeLayoutState extends State<_LandscapeLayout> {
  bool _visible = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final ink = dark ? Colors.white : Colors.black;
    final surface = dark ? const Color(0xff202124) : Colors.white;
    final artist = widget.display.artist?.trim() ?? '';
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 220);
    final safe = MediaQuery.paddingOf(context);
    final size = MediaQuery.sizeOf(context);
    final side = (size.width * .05).clamp(16.0, 48.0);
    final left = math.max(safe.left + 12, size.width * .096);
    final right = math.max(safe.right + 8, side);
    final width = size.width - left - right;
    final gap = (width * .055).clamp(16.0, 44.0);
    final height = size.height - safe.vertical;
    final edge = math.min(
      math.min(size.height * .782, height - 16),
      width * .43,
    );
    final top = ((size.height - edge) / 2).clamp(
      safe.top,
      size.height - safe.bottom - edge,
    );
    final bottom = math.max(safe.bottom + 4, size.height - top - edge);
    final buttonWidth = (size.width * .106).clamp(72.0, 96.0);
    final buttonHeight = (size.height * .147).clamp(48.0, 60.0);
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned(
          left: left,
          right: right,
          top: top,
          height: edge,
          child: Row(
            children: [
              SizedBox.square(
                dimension: edge,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: dark ? .38 : .2),
                        offset: Offset(0, edge * .085),
                        blurRadius: edge * .14,
                        spreadRadius: -edge * .045,
                      ),
                    ],
                  ),
                  child: widget.artwork,
                ),
              ),
              SizedBox(width: gap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        text: widget.display.title ?? '还没有选择播放内容',
                        children: [
                          if (artist.isNotEmpty)
                            TextSpan(
                              text: '  –  $artist',
                              style: TextStyle(
                                fontWeight: FontWeight.w400,
                                fontSize: 14,
                                color: ink.withValues(alpha: .7),
                              ),
                            ),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (widget.error != null) widget.error!,
                    const SizedBox(height: 8),
                    Expanded(child: widget.lyrics),
                  ],
                ),
              ),
            ],
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: math.max(56.0, top + 20),
          child: Semantics(
            button: true,
            label: _visible ? '收起工具栏' : '展开工具栏',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => _visible = !_visible),
            ),
          ),
        ),
        IgnorePointer(
          ignoring: !_visible,
          child: AnimatedSwitcher(
            duration: duration,
            child: !_visible
                ? const SizedBox.shrink()
                : Stack(
                    fit: StackFit.expand,
                    children: [
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height: safe.top + 110,
                        child: const IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Color(0x72000000), Colors.transparent],
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: safe.top,
                        right: right,
                        child: widget.controls,
                      ),
                    ],
                  ),
          ),
        ),
        Positioned(
          right: right,
          bottom: bottom,
          child: IconButton.filled(
            tooltip: widget.playing ? '暂停' : '播放',
            onPressed: widget.onPlay,
            style: IconButton.styleFrom(
              fixedSize: Size(buttonWidth, buttonHeight),
              shape: const StadiumBorder(),
              backgroundColor: surface.withValues(alpha: .82),
              foregroundColor: ink,
              side: BorderSide(color: ink.withValues(alpha: .05)),
              elevation: 1,
              shadowColor: Colors.black26,
            ),
            icon: Icon(
              widget.playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
              size: 34,
            ),
          ),
        ),
      ],
    );
  }
}
