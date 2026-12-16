import 'dart:ui' as ui;

import 'package:bilimusic/common/components/desktop/pingpong_marquee_plus.dart';
import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:bilimusic/feature/player/domain/player_display_info.dart';
import 'package:bilimusic/feature/player/logic/display/immersive_artwork_url.dart';
import 'package:bilimusic/feature/player/logic/display/immersive_player_palette.dart';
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
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ImmersivePlayerView extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final MediaQueryData media = MediaQuery.of(context);
    final bool isCompact = media.size.height < 600;
    final EdgeInsets pageInset = EdgeInsets.symmetric(
      horizontal: (media.size.width * 0.077).clamp(20.0, 32.0),
    );
    final double artworkFraction = isCompact ? 0.48 : 0.55;
    final double artworkHeight = media.size.height * artworkFraction;
    final double artworkSpace =
        (artworkHeight - media.padding.top - PlayerTopBar.height - _topBarGap)
            .clamp(0.0, artworkHeight);
    final String coverUrl = data.display.coverUrl?.trim() ?? '';
    final ImmersivePlayerPalette palette =
        coverUrl.isEmpty || artworkHeight <= 0
        ? fallbackImmersivePlayerPalette
        : ref
                  .watch(
                    immersivePlayerPaletteProvider(
                      coverUrl,
                      media.size.width / artworkHeight,
                    ),
                  )
                  .value ??
              fallbackImmersivePlayerPalette;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Theme(
        data: ThemeData.dark(useMaterial3: Theme.of(context).useMaterial3)
            .copyWith(
              colorScheme: const ColorScheme.dark(onSurface: Colors.white),
            ),
        child: PlayerPortraitLayout(
          background: AnimatedBuilder(
            animation: controller,
            builder: (context, child) {
              final double page =
                  controller.hasClients && controller.positions.length == 1
                  ? controller.page ?? currentPage.toDouble()
                  : currentPage.toDouble();
              final double distance = (page - 1).abs().clamp(0.0, 1.0);
              final double sigma = distance * 18;
              return Stack(
                fit: StackFit.expand,
                children: [
                  ImageFiltered(
                    key: const Key('immersivePageBlur'),
                    enabled: distance > 0,
                    imageFilter: ui.ImageFilter.blur(
                      sigmaX: sigma,
                      sigmaY: sigma,
                      tileMode: TileMode.clamp,
                    ),
                    child: child,
                  ),
                  if (distance > 0)
                    ColoredBox(
                      color: Colors.black.withValues(
                        alpha:
                            distance *
                            (0.20 + 0.32 * palette.edge.computeLuminance()),
                      ),
                    ),
                ],
              );
            },
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                ImmersivePlayerBackdrop(
                  palette: palette,
                  artworkFraction: artworkFraction,
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: artworkHeight,
                  child: _ImmersiveArtwork(coverUrl: coverUrl),
                ),
              ],
            ),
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
              padding: pageInset,
              child: _buildMainPage(context, artworkSpace, isCompact),
            ),
            Padding(
              padding: pageInset,
              child: PlayerLyricPage(
                state: data.state,
                item: data.item,
                isActive: currentPage == 2,
                onSeek: data.onSeekLyrics,
                immersive: true,
                activeColor: palette.lyricActiveColor,
                playbackIconColor: Color.alphaBlend(
                  Colors.black26,
                  palette.edge,
                ),
                onTogglePlayback: data.state.hasQueue && !data.state.isLoading
                    ? data.onTogglePlayback
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final PlayerDisplayInfo display = data.display;
    final String title = display.title ?? '还没有选择播放内容';
    const double size = 24;
    return PlayerTrackHeader(
      title: title,
      subtitle: display.stableId == null
          ? '从搜索页选一条视频或音频后，这里会显示当前播放信息。'
          : display.artist ?? '',
      titleWidget: SizedBox(
        height: MediaQuery.textScalerOf(context).scale(size) * 1.6,
        child: Align(
          alignment: Alignment.centerLeft,
          child: PingPongMarqueePlus(
            text: title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: size,
              fontWeight: FontWeight.w600,
              height: 1.2,
            ),
          ),
        ),
      ),
      fullWidthSubtitle: true,
      subtitleSize: 16,
      subtitleOpacity: 1,
      titleGap: 2,
      favoriteIconSize: 32,
      isFavoriteEnabled: data.item != null,
      isFavorite: data.isFavorite,
      onFavoriteToggle: data.onFavoriteToggle,
      onSubtitleTap: playerArtistTap(context, display.artistUpMid),
    );
  }

  Widget _buildMainPage(
    BuildContext context,
    double artworkSpace,
    bool isCompact,
  ) {
    return PlayerMainScroll(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          GestureDetector(
            onDoubleTap: data.display.canToggleSource
                ? data.onToggleSource
                : null,
            behavior: HitTestBehavior.opaque,
            child: SizedBox(height: artworkSpace),
          ),
          _buildHeader(context),
          if (!isCompact) const SizedBox(height: 8),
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
          SizedBox(height: isCompact ? 8 : 14),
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
          const SizedBox(height: 12),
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
  const ImmersivePlayerBackdrop({
    super.key,
    required this.palette,
    required this.artworkFraction,
  });

  final ImmersivePlayerPalette palette;
  final double artworkFraction;

  @override
  Widget build(BuildContext context) {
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
                palette.edge,
                palette.edge,
                palette.ambient,
                palette.edge,
              ],
              stops: <double>[0, artworkFraction * 0.60, artworkFraction, 0.93],
            ),
          ),
        ),
      ),
    );
  }
}

class _ImmersiveArtwork extends StatelessWidget {
  const _ImmersiveArtwork({required this.coverUrl});

  static const double _blurStart = 0.77;

  final String coverUrl;

  @override
  Widget build(BuildContext context) {
    final String artworkUrl = resolveImmersiveArtworkUrl(coverUrl);
    final Widget artwork = PlayerArtworkFrame(
      coverUrl: artworkUrl,
      borderRadius: 0,
      fallback: const SizedBox.shrink(),
      errorFallback: artworkUrl == coverUrl
          ? null
          : PlayerArtworkFrame(
              coverUrl: coverUrl,
              borderRadius: 0,
              fallback: const SizedBox.shrink(),
            ),
    );
    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.none,
        children: [
          if (coverUrl.isNotEmpty)
            Transform.scale(
              scaleY: 1.22,
              alignment: Alignment.topCenter,
              child: ClipRect(
                clipper: const _ArtworkBlurClipper(0.55),
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (bounds) => const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Color(0x65FFFFFF),
                      Colors.transparent,
                    ],
                    stops: [0.55, 0.78, 1],
                  ).createShader(bounds),
                  child: ImageFiltered(
                    imageFilter: ui.ImageFilter.blur(
                      sigmaX: 24,
                      sigmaY: 24,
                      tileMode: TileMode.clamp,
                    ),
                    child: artwork,
                  ),
                ),
              ),
            ),
          ShaderMask(
            key: const Key('immersiveArtworkFade'),
            blendMode: BlendMode.dstIn,
            shaderCallback: (Rect bounds) => const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[
                Colors.white,
                Colors.white,
                Color(0x70FFFFFF),
                Colors.transparent,
              ],
              stops: <double>[0, 0.69, 0.81, 1],
            ).createShader(bounds),
            child: Hero(
              tag: 'artwork',
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  ShaderMask(
                    blendMode: BlendMode.dstIn,
                    shaderCallback: (Rect bounds) => const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: <Color>[
                        Colors.white,
                        Colors.white,
                        Colors.transparent,
                      ],
                      stops: <double>[0, _blurStart, 0.96],
                    ).createShader(bounds),
                    child: artwork,
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: <Color>[
                          Color(0x40000000),
                          Color(0x20000000),
                          Colors.transparent,
                        ],
                        stops: <double>[0, 0.12, 0.24],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ArtworkBlurClipper extends CustomClipper<Rect> {
  const _ArtworkBlurClipper(this.start);

  final double start;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(0, size.height * start, size.width, size.height);

  @override
  bool shouldReclip(_ArtworkBlurClipper oldClipper) =>
      start != oldClipper.start;
}
