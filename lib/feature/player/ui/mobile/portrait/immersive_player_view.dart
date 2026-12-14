import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:bilimusic/feature/player/domain/player_display_info.dart';
import 'package:bilimusic/feature/player/ui/components/player_artwork.dart';
import 'package:bilimusic/feature/player/ui/components/player_controls.dart';
import 'package:bilimusic/feature/player/ui/lyrics/player_lyric_page.dart';
import 'package:bilimusic/feature/player/ui/lyrics/player_lyric_preview.dart';
import 'package:bilimusic/feature/player/ui/mobile/portrait/immersive_player_controls.dart';
import 'package:bilimusic/feature/player/ui/mobile/portrait/player_main_scroll.dart';
import 'package:bilimusic/feature/player/ui/mobile/portrait/player_meta_page.dart';
import 'package:bilimusic/feature/player/ui/mobile/portrait/player_portrait_layout.dart';
import 'package:bilimusic/feature/player/ui/mobile/portrait/player_shared.dart';
import 'package:bilimusic/feature/player/ui/mobile/portrait/player_tool_bar.dart';
import 'package:bilimusic/feature/player/ui/mobile/portrait/player_top_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ImmersivePlayerView extends StatelessWidget {
  const ImmersivePlayerView({
    super.key,
    required this.data,
    required this.controller,
    required this.currentPage,
    required this.onPageChanged,
  });

  static const double _topBarGap = 10;

  final PlayerPortraitData data;
  final PageController controller;
  final int currentPage;
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context) {
    final MediaQueryData media = MediaQuery.of(context);
    final bool isCompact = media.size.height < 600;
    final double artworkHeight = media.size.height * (isCompact ? 0.48 : 0.55);
    final double artworkSpace =
        (artworkHeight - media.padding.top - PlayerTopBar.height - _topBarGap)
            .clamp(0.0, artworkHeight);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Theme(
        data: ThemeData.dark(useMaterial3: Theme.of(context).useMaterial3),
        child: PlayerPortraitLayout(
          background: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              ImmersivePlayerBackdrop(
                baseColor: data.backdropPalette?.firstOrNull ?? data.coverColor,
              ),
              if (currentPage == 1)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: artworkHeight,
                  child: _ImmersiveArtwork(
                    coverUrl: data.display.coverUrl ?? '',
                  ),
                ),
            ],
          ),
          topBar: PlayerTopBar(
            currentPage: currentPage,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            menuIcon: const Icon(Icons.more_vert_rounded),
            onBack: () => Navigator.of(context).maybePop(),
            onOpenMenu: () => data.onOpenMenu(
              leading: data.item == null ? null : _buildMenuLeading,
            ),
          ),
          topBarGap: _topBarGap,
          controller: controller,
          onPageChanged: onPageChanged,
          pages: <Widget>[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: PlayerMetaPage(state: data.state, item: data.item),
            ),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: (media.size.width * 0.077).clamp(20.0, 32.0),
              ),
              child: _buildMainPage(context, artworkSpace, isCompact),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: PlayerLyricPage(
                state: data.state,
                item: data.item,
                isActive: currentPage == 2,
                onSeek: data.onSeekLyrics,
                activeColor: data.coverColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMainPage(
    BuildContext context,
    double artworkSpace,
    bool isCompact,
  ) {
    final PlayerDisplayInfo display = data.display;
    return PlayerMainScroll(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          GestureDetector(
            onDoubleTap: display.canToggleSource ? data.onToggleSource : null,
            behavior: HitTestBehavior.opaque,
            child: SizedBox(height: artworkSpace),
          ),
          PlayerTrackHeader(
            title: display.title ?? '还没有选择播放内容',
            subtitle: display.stableId == null
                ? '从搜索页选一条视频或音频后，这里会显示当前播放信息。'
                : display.artist ?? '',
            titleSize: 25,
            subtitleSize: 16,
            subtitleOpacity: 0.92,
            titleGap: 12,
            favoriteIconSize: 32,
            isFavoriteEnabled: data.item != null,
            isFavorite: data.isFavorite,
            onFavoriteToggle: data.onFavoriteToggle,
            onSubtitleTap: playerArtistTap(context, display.artistUpMid),
          ),
          PlayerLyricPreview(item: data.item),
          const Spacer(),
          PlayerPlaybackStatusChip(state: data.state),
          SizedBox(height: isCompact ? 6 : 10),
          RepaintBoundary(
            child: ImmersivePlayerProgressHost(
              state: data.state,
              onChanged: data.onSeek,
            ),
          ),
          SizedBox(height: isCompact ? 8 : 20),
          RepaintBoundary(
            child: ImmersivePlayerTransportControls(
              state: data.state,
              onToggleQueueMode: data.onToggleQueueMode,
              onBackward: data.onBackward,
              onTogglePlayback: data.onTogglePlayback,
              onForward: data.onForward,
              onOpenQueue: data.onOpenQueue,
            ),
          ),
          SizedBox(height: isCompact ? 12 : 28),
        ],
      ),
    );
  }

  Widget _buildMenuLeading(BuildContext context) {
    final PlayableItem? item = data.item;
    VoidCallback? dismissThen(VoidCallback? action) {
      if (action == null) {
        return null;
      }
      return () {
        Navigator.of(context).pop();
        action();
      };
    }

    return PlayerToolBar(
      state: data.state,
      item: item,
      commentCount: item?.replyCount,
      canOpenJumpPanel: data.onPartTap != null,
      onPartTap: dismissThen(data.onPartTap),
      onOpenCollectionSheet: dismissThen(data.onOpenCollectionSheet),
      onOpenComments: dismissThen(data.onOpenComments),
    );
  }
}

class ImmersivePlayerBackdrop extends StatelessWidget {
  const ImmersivePlayerBackdrop({super.key, required this.baseColor});

  final Color? baseColor;

  @override
  Widget build(BuildContext context) {
    final HSLColor seed = HSLColor.fromColor(
      baseColor ?? const Color(0xFF41454C),
    );
    final HSLColor tone = seed.withSaturation(seed.saturation.clamp(0.0, 0.52));
    final double lightness = seed.lightness.clamp(0.24, 0.42);
    Color readableTone(double lightness) {
      final Color color = tone.withLightness(lightness).toColor();
      final double luminance = color.computeLuminance();
      return luminance <= 0.18
          ? color
          : Color.lerp(Colors.black, color, 0.18 / luminance)!;
    }

    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 1000),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[
                readableTone(lightness * 0.76),
                readableTone(lightness * 0.94),
                readableTone(lightness),
              ],
              stops: const <double>[0, 0.58, 1],
            ),
          ),
        ),
      ),
    );
  }
}

class _ImmersiveArtwork extends StatelessWidget {
  const _ImmersiveArtwork({required this.coverUrl});

  final String coverUrl;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ShaderMask(
        key: const Key('immersiveArtworkFade'),
        blendMode: BlendMode.dstIn,
        shaderCallback: (Rect bounds) => const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            Colors.white,
            Colors.white,
            Color(0xDFFFFFFF),
            Colors.transparent,
          ],
          stops: <double>[0, 0.51, 0.68, 1],
        ).createShader(bounds),
        child: Hero(
          tag: 'artwork',
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              PlayerArtworkFrame(
                coverUrl: coverUrl,
                borderRadius: 0,
                fallback: const SizedBox.shrink(),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: <Color>[
                      Color(0xA6000000),
                      Color(0x61000000),
                      Color(0x0E000000),
                    ],
                    stops: <double>[0, 0.22, 0.5],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
