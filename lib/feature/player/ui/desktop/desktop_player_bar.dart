import 'package:bilimusic/common/components/badged_icon_button.dart';
import 'package:bilimusic/common/components/bar_icon_button.dart';
import 'package:bilimusic/common/components/cached_image.dart';
import 'package:bilimusic/common/components/desktop/pingpong_marquee_plus.dart';
import 'package:bilimusic/common/components/desktop/volumn_attach.dart';
import 'package:bilimusic/common/icons/bm_icon.dart';
import 'package:bilimusic/common/util/color_util.dart';
import 'package:bilimusic/common/util/platform_util.dart';
import 'package:bilimusic/feature/comment/domain/comment_target.dart';
import 'package:bilimusic/feature/favorites/logic/favorites_controller.dart';
import 'package:bilimusic/feature/fm/ui/fm_controls.dart';
import 'package:bilimusic/feature/player/domain/audio_stream_info.dart';
import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:bilimusic/feature/player/domain/player_display_info.dart';
import 'package:bilimusic/feature/player/domain/player_state.dart';
import 'package:bilimusic/feature/player/logic/player_controller.dart';
import 'package:bilimusic/feature/player/logic/display/player_display_provider.dart';
import 'package:bilimusic/feature/player/logic/lyrics/desktop_lyrics_controller.dart';
import 'package:bilimusic/feature/player/ui/desktop/components/add_to_playlist_button.dart';
import 'package:bilimusic/feature/player/ui/desktop/components/quality_attach.dart';
import 'package:bilimusic/feature/player/ui/desktop/components/play_pause_button.dart';
import 'package:bilimusic/feature/player/ui/desktop/components/queue_mode_attach.dart';
import 'package:bilimusic/feature/player/ui/components/player_controls.dart';
import 'package:bilimusic/feature/player/ui/components/player_jump_selector.dart';
import 'package:bilimusic/feature/player/ui/components/player_queue_sheet.dart';
import 'package:bilimusic/feature/player/logic/utils/player_ui_helpers.dart';
import 'package:bilimusic/router/util/player_navigation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kubai_icons/line.dart';

class DesktopPlayerBar extends ConsumerWidget {
  const DesktopPlayerBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final PlayerState state = ref.watch(playerControllerProvider);
    final PlayerDisplayInfo display = ref.watch(playerDisplayProvider);
    final PlayerController controller = ref.read(
      playerControllerProvider.notifier,
    );
    final PlayableItem? item = state.currentItem;
    final bool isFavorite = item != null
        ? ref.watch(favoritesControllerProvider).isLiked(item)
        : false;
    final Duration total =
        state.duration ?? state.audioStream?.duration ?? Duration.zero;
    final bool canTogglePlayback = state.hasQueue && !state.isLoading;
    final bool canGoPrevious = state.isReady && state.hasPrevious;
    final bool canGoNext =
        state.isReady &&
        (state.queueMode == PlayerQueueMode.singleRepeat || state.hasNext);

    return Container(
      height: 76,
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer.withValues(alpha: 0.52),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Row(
          children: <Widget>[
            SizedBox(
              width: 220,
              child: _TrackSection(
                item: item,
                display: display,
                state: state,
                isFavorite: isFavorite,
                onFavoritePressed: item == null
                    ? null
                    : () {
                        ref
                            .read(favoritesControllerProvider.notifier)
                            .toggleLiked(item);
                      },
                onCommentPressed: item == null || item.aid <= 0
                    ? null
                    : () {
                        context.push(
                          '/comments',
                          extra: CommentTarget.video(
                            aid: item.aid,
                            bvid: item.bvid,
                            title: item.title,
                            coverUrl: item.coverUrl,
                          ),
                        );
                      },
              ),
            ),

            const SizedBox(width: 20),
            Expanded(
              flex: 6,
              child: _PlaybackSection(
                state: state,
                total: total,
                canGoPrevious: canGoPrevious,
                canGoNext: canGoNext,
                canTogglePlayback: canTogglePlayback,
                onSeek: (double value) {
                  final Duration target = Duration(
                    milliseconds: (total.inMilliseconds * value).round(),
                  );
                  controller.seekFromProgressBar(target);
                },
                onSelectQueueMode: controller.setQueueMode,
                onPrevious: controller.skipToPrevious,
                onTogglePlayback: controller.togglePlayback,
                onNext: controller.skipToNext,
                onVolumeChanged: controller.setVolume,
                onToggleMute: controller.toggleMute,
              ),
            ),
            Expanded(
              flex: 4,
              child: _ActionSection(
                item: item,
                state: state,
                onOpenParts:
                    item == null ||
                        (state.availableParts.length < 2 &&
                            state.chapters.length < 2)
                    ? null
                    : () {
                        showDesktopPlayerJumpSelectorPanel(
                          context: context,
                          state: state.copyWith(currentItem: item),
                          controller: controller,
                        );
                      },
                onOpenQueue: () =>
                    showDesktopPlayerQueuePanel(context: context, state: state),
                onSelectQuality: (int? qualityId) {
                  controller.switchCurrentAudioQuality(qualityId);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrackSection extends StatelessWidget {
  const _TrackSection({
    required this.item,
    required this.display,
    required this.state,
    required this.isFavorite,
    required this.onFavoritePressed,
    required this.onCommentPressed,
  });

  final PlayableItem? item;
  final PlayerDisplayInfo display;
  final PlayerState state;
  final bool isFavorite;
  final VoidCallback? onFavoritePressed;
  final VoidCallback? onCommentPressed;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Row(
      children: <Widget>[
        _ArtworkHoverButton(item: item, display: display),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const SizedBox(height: 6),
              Semantics(
                child: ExcludeSemantics(
                  child: PingPongMarqueePlus(
                    text: display.title ?? '未选择播放内容',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w400,
                    ),
                    speed: 40,
                    pauseDuration: const Duration(seconds: 2),
                  ),
                ),
              ),
              Row(
                children: <Widget>[
                  BarIconButton(
                    onPressed: onFavoritePressed,
                    iconSize: 18,
                    icon: KubaiLineIcon(
                      KubaiLineIcons.heart,
                      variant: isFavorite
                          ? KubaiLineVariant.fill
                          : KubaiLineVariant.outline,
                    ),
                    activeColor: const Color(0xFFFF5C73),
                    isActive: isFavorite,
                  ),
                  const FmDislikeButton(bar: true),
                  DesktopAddToPlaylistButton(item: item, iconSize: 18),
                  const SizedBox(width: 5),
                  BadgedIconButton(
                    iconSize: 19,
                    enabledColor: theme.colorScheme.onSurfaceVariant,
                    noBadgeIcon: const KubaiLineIcon(
                      KubaiLineIcons.messageSquareText,
                    ),
                    badgeIcon: const BmIcon.commentBadge(),
                    badge: formatCommentBadgeCount(item?.replyCount),
                    onPressed: onCommentPressed,
                    tooltip: '评论',
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ArtworkHoverButton extends StatefulWidget {
  const _ArtworkHoverButton({required this.item, required this.display});

  final PlayableItem? item;
  final PlayerDisplayInfo display;

  @override
  State<_ArtworkHoverButton> createState() => _ArtworkHoverButtonState();
}

class _ArtworkHoverButtonState extends State<_ArtworkHoverButton> {
  static const double _coverSize = 48;
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final bool isEnabled = widget.item != null;

    return MouseRegion(
      cursor: isEnabled ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: isEnabled ? (_) => setState(() => _isHovered = true) : null,
      onExit: isEnabled ? (_) => setState(() => _isHovered = false) : null,
      child: GestureDetector(
        onTap: isEnabled
            ? () => openPlayerPage(context, item: widget.item)
            : null,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: _coverSize,
          height: _coverSize,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: colorScheme.surfaceContainerHigh,
          ),
          child: Stack(
            children: <Widget>[
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: CommonCachedImage(
                    imageUrl: widget.display.coverUrl,
                    thumbnailHeight: _coverSize,
                    fit: BoxFit.cover,
                    fallbackIcon: KubaiLineIcons.music,
                    iconColor: colorScheme.onSurfaceVariant,
                    backgroundColor: colorScheme.surfaceContainerHigh,
                  ),
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 200),
                    opacity: _isHovered ? 1 : 0,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Center(
                        child: KubaiLineIcon(
                          KubaiLineIcons.expand,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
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

class _PlaybackSection extends StatelessWidget {
  const _PlaybackSection({
    required this.state,
    required this.total,
    required this.canGoPrevious,
    required this.canGoNext,
    required this.canTogglePlayback,
    required this.onSeek,
    required this.onSelectQueueMode,
    required this.onPrevious,
    required this.onTogglePlayback,
    required this.onNext,
    required this.onVolumeChanged,
    required this.onToggleMute,
  });

  final PlayerState state;
  final Duration total;
  final bool canGoPrevious;
  final bool canGoNext;
  final bool canTogglePlayback;
  final ValueChanged<double> onSeek;
  final ValueChanged<PlayerQueueMode> onSelectQueueMode;
  final VoidCallback onPrevious;
  final VoidCallback onTogglePlayback;
  final VoidCallback onNext;
  final ValueChanged<double> onVolumeChanged;
  final Future<double> Function() onToggleMute;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        const SizedBox(height: 2),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            DesktopQueueModeAttach(
              enabled: state.hasQueue,
              mode: state.queueMode,
              onSelected: onSelectQueueMode,
            ),
            const SizedBox(width: 8),
            BarIconButton(
              onPressed: canGoPrevious ? onPrevious : null,
              icon: const Icon(Icons.skip_previous_rounded),
              iconSize: 24,
            ),
            const SizedBox(width: 8),
            DesktopPlayPauseButton(
              isPlaying: state.isPlaying,
              onPressed: canTogglePlayback ? onTogglePlayback : null,
              backgroundColor: ColorUtil.getShade(
                Theme.of(context).colorScheme.primary,
                400,
              ),
              foregroundColor: Colors.black,
            ),
            const SizedBox(width: 8),
            BarIconButton(
              onPressed: canGoNext ? onNext : null,
              icon: const Icon(Icons.skip_next_rounded),
              iconSize: 24,
            ),
            const SizedBox(width: 8),
            DesktopVolumnAttach(
              enabled: state.hasQueue,
              volume: state.volume,
              onVolumeChanged: onVolumeChanged,
              onToggleMute: onToggleMute,
            ),
          ],
        ),
        const SizedBox(height: 4),
        PlayerProgressSection(
          key: ValueKey<String?>(state.currentItem?.stableId),
          position: state.position,
          duration: total,
          isReady: state.isReady,
          chapters: state.chapters,
          onChanged: onSeek,
          inlineTimeWidth: 38,
          sliderTheme: SliderTheme.of(context).copyWith(
            trackHeight: 2.5,
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 10),
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 3),
            inactiveTrackColor: colorScheme.outlineVariant,
            activeTrackColor: colorScheme.onSurface,
            thumbColor: colorScheme.onSurface,
            overlayColor: colorScheme.onSurface.withValues(alpha: 0.08),
          ),
        ),
      ],
    );
  }
}

class _ActionSection extends ConsumerWidget {
  const _ActionSection({
    required this.item,
    required this.state,
    required this.onOpenParts,
    required this.onOpenQueue,
    required this.onSelectQuality,
  });

  final PlayableItem? item;
  final PlayerState state;
  final VoidCallback? onOpenParts;
  final VoidCallback onOpenQueue;
  final ValueChanged<int?> onSelectQuality;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<AudioQualityOption> qualities =
        state.audioStream?.availableQualities ?? const <AudioQualityOption>[];
    final bool isDesktopLyricsEnabled = PlatformUtil.isDesktopLyricsSupported
        ? ref.watch(desktopLyricsControllerProvider)
        : false;

    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: <Widget>[
        if (PlatformUtil.isDesktopLyricsSupported) ...[
          BarIconButton(
            iconSize: 28,
            onPressed: () =>
                ref.read(desktopLyricsControllerProvider.notifier).toggle(),
            icon: const BmIcon.desktopLyrics(),
            tooltip: isDesktopLyricsEnabled ? '关闭桌面歌词' : '开启桌面歌词',
            isActive: isDesktopLyricsEnabled,
          ),
        ],
        const SizedBox(width: 10),
        DesktopQualityAttach(qualities: qualities, onSelected: onSelectQuality),
        const SizedBox(width: 10),
        BadgedIconButton(
          noBadgeIcon: const BmIcon.parts(),
          badgeIcon: const BmIcon.parts(badge: true),
          badge: formatJumpBadge(
            item: item,
            chapters: state.chapters,
            position: state.position,
          ),
          onPressed: onOpenParts,
          tooltip: '选择分 P',
        ),
        const SizedBox(width: 10),
        BarIconButton(
          onPressed: state.hasQueue ? onOpenQueue : null,
          icon: const KubaiLineIcon(KubaiLineIcons.playlist, size: 22),
        ),
      ],
    );
  }
}
