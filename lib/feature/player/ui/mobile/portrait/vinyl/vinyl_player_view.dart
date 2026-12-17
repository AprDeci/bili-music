import 'dart:math' as math;

import 'package:bilimusic/feature/player/logic/display/vinyl_color.dart';
import 'package:bilimusic/feature/player/logic/player_progress_provider.dart';
import 'package:bilimusic/feature/player/logic/utils/player_progress_ui_helpers.dart';
import 'package:bilimusic/feature/player/ui/components/player_controls.dart';
import 'package:bilimusic/feature/player/ui/lyrics/player_lyric_page.dart';
import 'package:bilimusic/feature/player/ui/lyrics/player_lyric_preview.dart';
import 'package:bilimusic/feature/player/ui/mobile/portrait/player_main_scroll.dart';
import 'package:bilimusic/feature/player/ui/mobile/portrait/player_meta_page.dart';
import 'package:bilimusic/feature/player/ui/mobile/portrait/player_portrait_layout.dart';
import 'package:bilimusic/feature/player/ui/mobile/portrait/player_shared.dart';
import 'package:bilimusic/feature/player/ui/mobile/portrait/player_tool_bar.dart';
import 'package:bilimusic/feature/player/ui/mobile/portrait/player_top_bar.dart';
import 'package:bilimusic/feature/player/ui/mobile/portrait/vinyl/vinyl_record.dart';
import 'package:bilimusic/feature/player/ui/mobile/portrait/vinyl/vinyl_tonearm.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Color _accent(Color? seed, bool dark) {
  final hsl = HSLColor.fromColor(seed ?? Colors.grey);
  if (hsl.saturation < .12 || hsl.lightness < .035 || hsl.lightness > .96) {
    return dark ? Colors.white : Colors.black;
  }
  return hsl
      .withSaturation(hsl.saturation.clamp(.48, .76))
      .withLightness(dark ? .7 : hsl.lightness.clamp(.66, .72))
      .toColor();
}

class VinylPlayerView extends ConsumerStatefulWidget {
  const VinylPlayerView({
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
  ConsumerState<VinylPlayerView> createState() => _VinylPlayerViewState();
}

class _VinylPlayerViewState extends ConsumerState<VinylPlayerView> {
  final _angle = ValueNotifier<double>(0);

  @override
  void dispose() {
    _angle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final currentPage = widget.currentPage;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final url = data.display.coverUrl?.trim() ?? '';
    final seed = ref.watch(vinylColorProvider(url)).asData?.value;
    final color = _accent(seed, dark);
    final base = dark ? const Color(0xff191b21) : const Color(0xfff0f1f5);
    return PlayerPortraitLayout(
      background: ColoredBox(
        color: base,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: AspectRatio(
            aspectRatio: 1.55,
            child: RepaintBoundary(
              child: TweenAnimationBuilder<Color?>(
                tween: ColorTween(end: color),
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 500),
                builder: (context, tint, _) =>
                    _VinylGlow(angle: _angle, color: tint!, dark: dark),
              ),
            ),
          ),
        ),
      ),
      topBar: PlayerTopBar(
        currentPage: currentPage,
        onBack: () => Navigator.of(context).maybePop(),
        onOpenMenu: data.onOpenMenu,
      ),
      topBarGap: 0,
      controller: widget.controller,
      onPageChanged: widget.onPageChanged,
      pages: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
          child: PlayerMetaPage(
            state: data.state,
            item: data.item,
            activeColor: color,
          ),
        ),
        ClipRect(
          child: _VinylMain(
            data: data,
            color: color,
            active: currentPage == 1,
            angle: _angle,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 18, 4, 0),
          child: PlayerLyricPage(
            state: data.state,
            item: data.item,
            isActive: currentPage == 2,
            onSeek: data.onSeekLyrics,
            onTogglePlayback: data.onTogglePlayback,
            activeColor: color,
          ),
        ),
      ],
    );
  }
}

class _VinylGlow extends StatelessWidget {
  const _VinylGlow({
    required this.angle,
    required this.color,
    required this.dark,
  });

  final ValueNotifier<double> angle;
  final Color color;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: angle,
      builder: (context, radians, _) {
        final wave = math.sin(radians);
        final opacity = (dark ? .13 : .21) + .025 * wave;
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(
                -.08 + .54 * math.cos(radians),
                1.18 - .12 * wave,
              ),
              radius: .97,
              colors: [
                color.withValues(alpha: opacity),
                color.withValues(alpha: opacity * .74),
                color.withValues(alpha: opacity * .16),
                color.withValues(alpha: 0),
              ],
              stops: const [0, .35, .74, 1],
            ),
          ),
        );
      },
    );
  }
}

class _VinylMain extends StatefulWidget {
  const _VinylMain({
    required this.data,
    required this.color,
    required this.active,
    required this.angle,
  });
  final PlayerPortraitData data;
  final Color color;
  final bool active;
  final ValueNotifier<double> angle;

  @override
  State<_VinylMain> createState() => _VinylMainState();
}

class _VinylMainState extends State<_VinylMain> {
  final _preview = ValueNotifier<double?>(null);

  @override
  void didUpdateWidget(_VinylMain oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.data.item?.stableId != oldWidget.data.item?.stableId ||
        !widget.data.state.isReady) {
      _preview.value = null;
    }
  }

  @override
  void dispose() {
    _preview.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final display = data.display;
    return LayoutBuilder(
      builder: (context, box) {
        final compact = box.maxHeight < 600;
        final margin = compact ? 16.0 : box.maxWidth * .075;
        final diameter = math.min(
          box.maxWidth * .95,
          math.max(150.0, box.maxHeight - (compact ? 274 : 334)),
        );
        return PlayerMainScroll(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: compact ? 8 : 13),
              SizedBox(
                height: diameter,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: box.maxWidth * .5 - diameter * .65,
                      width: diameter,
                      height: diameter,
                      child: GestureDetector(
                        onDoubleTap: display.canToggleSource
                            ? data.onToggleSource
                            : null,
                        child: Stack(
                          fit: StackFit.expand,
                          clipBehavior: Clip.none,
                          children: [
                            VinylRecord(
                              angle: widget.angle,
                              color: widget.color,
                              coverUrl: display.coverUrl,
                              playing: data.state.isPlaying,
                              active: widget.active,
                            ),
                            Consumer(
                              builder: (context, ref, _) {
                                final snapshot = resolvePlayerProgressSnapshot(
                                  ref.watch(playerProgressProvider),
                                  data.state,
                                );
                                final total =
                                    snapshot.duration?.inMilliseconds ?? 0;
                                final progress = total > 0
                                    ? (snapshot.position.inMilliseconds / total)
                                          .clamp(0.0, 1.0)
                                    : 0.0;
                                return ValueListenableBuilder<double?>(
                                  valueListenable: _preview,
                                  builder: (context, value, _) => VinylTonearm(
                                    color: widget.color,
                                    playing: data.state.isPlaying,
                                    trackId: data.item?.stableId,
                                    progress: value ?? progress,
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: compact ? 12 : 26),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: margin),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PlayerTrackHeader(
                      title: display.title ?? '还没有选择播放内容',
                      subtitle: display.artist ?? '',
                      titleSize: compact ? 21 : 24,
                      subtitleSize: 15,
                      isFavoriteEnabled: data.item != null,
                      isFavorite: data.isFavorite,
                      onFavoriteToggle: data.onFavoriteToggle,
                      onSubtitleTap: playerArtistTap(
                        context,
                        display.artistUpMid,
                      ),
                    ),
                    PlayerLyricPreview(item: data.item, singleLine: true),
                  ],
                ),
              ),
              const Spacer(),
              PlayerPlaybackStatusChip(state: data.state),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: PlayerToolBar(
                  state: data.state,
                  item: data.item,
                  commentCount: data.item?.replyCount,
                  canOpenJumpPanel: data.onPartTap != null,
                  onPartTap: data.onPartTap,
                  onOpenCollectionSheet: data.onOpenCollectionSheet,
                  onOpenComments: data.onOpenComments,
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: margin),
                child: PlayerProgressHost(
                  state: data.state,
                  onChanged: data.onSeek,
                  onPreview: (value) => _preview.value = value,
                ),
              ),
              SizedBox(height: compact ? 2 : 6),
              PlayerTransportControls(
                state: data.state,
                playColor: widget.color,
                onToggleQueueMode: data.onToggleQueueMode,
                onBackward: data.onBackward,
                onTogglePlayback: data.onTogglePlayback,
                onForward: data.onForward,
                onOpenQueue: data.onOpenQueue,
              ),
              SizedBox(height: compact ? 8 : 14),
            ],
          ),
        );
      },
    );
  }
}
