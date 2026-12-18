import 'package:bilimusic/common/bm_icons.dart';
import 'package:bilimusic/common/util/color_util.dart';
import 'package:bilimusic/feature/metadata/domain/metadata_state.dart';
import 'package:bilimusic/feature/metadata/logic/metadata_controller.dart';
import 'package:bilimusic/feature/metadata/ui/components/lyric_offset_sheet.dart';
import 'package:bilimusic/feature/metadata/ui/components/lyric_search_sheet.dart';
import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:bilimusic/feature/player/domain/player_state.dart';
import 'package:bilimusic/feature/player/domain/player_subtitle_state.dart';
import 'package:bilimusic/feature/player/logic/lyrics/player_subtitle_controller.dart';
import 'package:bilimusic/feature/player/logic/lyrics/player_lyric_settings_logic.dart';
import 'package:bilimusic/feature/player/logic/player_controller.dart';
import 'package:bilimusic/feature/player/logic/player_progress_provider.dart';
import 'package:bilimusic/feature/player/logic/display/player_display_metadata.dart';
import 'package:bilimusic/feature/player/logic/utils/player_progress_ui_helpers.dart';
import 'package:bilimusic/feature/player/ui/lyrics/player_lyric_panel.dart';
import 'package:bilimusic/feature/player/ui/lyrics/player_lyric_settings_sheet.dart';
import 'package:bilimusic/feature/player/ui/lyrics/player_subtitle_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hugeicons/hugeicons.dart';

typedef LyricPlaybackButtonBuilder = Widget Function(
  BuildContext context,
  bool isPlaying,
  VoidCallback? onPressed,
  Color activeColor,
);

class PlayerLyricPage extends ConsumerWidget {
  const PlayerLyricPage({
    super.key,
    required this.state,
    required this.item,
    required this.isActive,
    required this.onSeek,
    this.activeColor,
    this.showToolbar = true,
    this.landscape = false,
    this.immersive = false,
    this.onTogglePlayback,
    this.playbackButtonBuilder,
  });

  final PlayerState state;
  final PlayableItem? item;
  final bool isActive;
  final ValueChanged<Duration> onSeek;
  final Color? activeColor;
  final bool showToolbar;
  final bool landscape;
  final bool immersive;
  final VoidCallback? onTogglePlayback;
  final LyricPlaybackButtonBuilder? playbackButtonBuilder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool showTranslation = ref.watch(
      playerLyricSettingsLogicProvider.select(
        (settings) => settings.showTranslation,
      ),
    );
    final PlayerSubtitleState subtitles = ref.watch(
      playerSubtitleControllerProvider,
    );
    final bool usesSubtitles =
        subtitles.stableId == item?.stableId && subtitles.usesSubtitles;
    final Widget content = _PlayerLyricPanelHost(
      baseState: state,
      landscape: landscape,
      immersive: immersive,
      item: item,
      isActive: isActive,
      onSeek: onSeek,
      activeColor: activeColor,
      showTranslation: showTranslation && !usesSubtitles,
    );
    if (item == null || !showToolbar) {
      return content;
    }
    final Widget toolbar = PlayerLyricToolbar(
      item: item!,
      activeColor: activeColor,
      immersive: immersive,
    );
    final color = activeColor ?? Theme.of(context).colorScheme.primary;
    final onPressed = state.hasQueue && !state.isLoading
        ? onTogglePlayback
        : null;
    return Column(
      children: <Widget>[
        Expanded(child: content),
        SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.only(
              top: 12,
              right: immersive ? 0 : 12,
              bottom: 6,
            ),
            child: Row(
              children: [
                Expanded(child: toolbar),
                const SizedBox(width: 8),
                playbackButtonBuilder?.call(
                      context,
                      state.isPlaying,
                      onPressed,
                      color,
                    ) ??
                    LyricPlaybackButton(
                      isPlaying: state.isPlaying,
                      onPressed: onPressed,
                      backgroundColor: color,
                    ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class LyricPlaybackButton extends StatelessWidget {
  const LyricPlaybackButton({
    super.key,
    required this.isPlaying,
    required this.onPressed,
    required this.backgroundColor,
    this.foregroundColor,
  });

  final bool isPlaying;
  final VoidCallback? onPressed;
  final Color backgroundColor;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: isPlaying ? '暂停' : '播放',
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: backgroundColor,
        foregroundColor:
            foregroundColor ??
            (backgroundColor.computeLuminance() > 0.18
                ? Colors.black
                : Colors.white),
        minimumSize: const Size.square(50),
        shape: const CircleBorder(),
      ),
      iconSize: 32,
      icon: Icon(isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded),
    );
  }
}

class PlayerLyricToolbar extends ConsumerWidget {
  const PlayerLyricToolbar({
    super.key,
    required this.item,
    this.activeColor,
    this.carMode = false,
    this.immersive = false,
  });

  final PlayableItem item;
  final Color? activeColor;
  final bool carMode;
  final bool immersive;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool showTranslation = ref.watch(
      playerLyricSettingsLogicProvider.select(
        (settings) => settings.showTranslation,
      ),
    );
    final double horizontalPadding = ref.watch(
      playerLyricSettingsLogicProvider.select(
        (settings) => settings.horizontalPadding,
      ),
    );
    final bool isSpoken = item.isSpoken;
    final MetadataState metadataState = isSpoken
        ? const MetadataState()
        : ref.watch(metadataControllerProvider);
    final PlayerSubtitleState subtitleState = ref.watch(
      playerSubtitleControllerProvider,
    );
    final bool usesSubtitles =
        subtitleState.stableId == item.stableId && subtitleState.usesSubtitles;
    final bool canSelectSubtitles =
        subtitleState.stableId == item.stableId && subtitleState.hasTracks;
    final String translationLyrics =
        resolveDisplayTranslationLyrics(metadataState.metadata)?.trim() ?? '';
    final bool canToggleTranslation =
        !usesSubtitles &&
        metadataState.stableId == item.stableId &&
        translationLyrics.isNotEmpty;

    return _PlayerLyricToolbar(
      carMode: carMode,
      immersive: immersive,
      horizontalPadding: immersive
          ? 0
          : carMode
          ? 17
          : horizontalPadding,
      activeColor: immersive
          ? Colors.white70
          : ColorUtil.getAllShades(
              activeColor ?? Theme.of(context).colorScheme.primary,
            )[600]!,
      onSearch: isSpoken
          ? null
          : () {
              showManualLyricSearchSheet(
                context: context,
                item: item,
                initialKeyword: resolveLyricSearchKeyword(
                  metadataState: metadataState,
                  item: item,
                ),
                onApplied: () => ref
                    .read(playerSubtitleControllerProvider.notifier)
                    .useMeting(),
              );
            },
      onSubtitles: canSelectSubtitles
          ? () => showPlayerSubtitleSheet(context)
          : null,
      onOffset: isSpoken && !usesSubtitles
          ? null
          : () => showLyricOffsetSheet(context),
      onAppearance: () =>
          showPlayerLyricSettings(context, activeColor: activeColor),
      showTranslation: showTranslation,
      toggleTranslation: canToggleTranslation
          ? () async {
              try {
                await ref
                    .read(playerLyricSettingsLogicProvider.notifier)
                    .setShowTranslation(!showTranslation);
              } on Object {
                if (context.mounted) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(const SnackBar(content: Text('译文设置保存失败，请重试')));
                }
              }
            }
          : null,
    );
  }
}

class _PlayerLyricPanelHost extends ConsumerWidget {
  const _PlayerLyricPanelHost({
    required this.baseState,
    required this.landscape,
    required this.immersive,
    required this.item,
    required this.isActive,
    required this.onSeek,
    required this.showTranslation,
    this.activeColor,
  });

  final PlayerState baseState;
  final bool landscape;
  final bool immersive;
  final PlayableItem? item;
  final bool isActive;
  final ValueChanged<Duration> onSeek;
  final bool showTranslation;
  final Color? activeColor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PlayerProgressSnapshot progress = isActive
        ? ref.watch(
            playerControllerProvider.select(
              (state) => (
                position: state.position,
                duration: state.duration,
                isReady: state.isReady,
              ),
            ),
          )
        : resolvePlayerProgressSnapshot(
            ref.watch(playerProgressProvider),
            ref.read(playerControllerProvider),
          );

    return PlayerLyricPanel(
      variant: landscape
          ? PlayerLyricPanelVariant.landscape
          : PlayerLyricPanelVariant.mobile,
      immersive: immersive,
      state: baseState.copyWith(
        position: progress.position,
        duration: progress.duration,
      ),
      item: item,
      isActive: isActive,
      onSeek: onSeek,
      activeColor: activeColor,
      showTranslation: showTranslation,
    );
  }
}

class _PlayerLyricToolbar extends StatelessWidget {
  const _PlayerLyricToolbar({
    required this.immersive,
    required this.activeColor,
    required this.horizontalPadding,
    this.carMode = false,
    this.onOffset,
    this.onAppearance,
    this.onSearch,
    this.toggleTranslation,
    this.onSubtitles,
    required this.showTranslation,
  });

  final Color activeColor;
  final bool immersive;
  final double horizontalPadding;
  final bool carMode;
  final VoidCallback? onSearch;
  final VoidCallback? onOffset;
  final VoidCallback? onAppearance;
  final VoidCallback? toggleTranslation;
  final VoidCallback? onSubtitles;
  final bool showTranslation;

  @override
  Widget build(BuildContext context) {
    final Color iconColor = activeColor;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          horizontalPadding,
          0,
          horizontalPadding,
          immersive ? 0 : 4,
        ),
        child: IconButtonTheme(
          data: IconButtonThemeData(
            style: IconButton.styleFrom(
              alignment: AlignmentDirectional.centerStart,
              padding: EdgeInsets.zero,
              minimumSize: Size.square(carMode ? 56 : kMinInteractiveDimension),
              iconSize: carMode ? 28 : null,
            ),
          ),
          child: SizedBox(
            width: double.infinity,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.start,
                spacing: carMode ? 20 : 5,
                children: <Widget>[
                  if (onSearch != null)
                    IconButton(
                      tooltip: '手动匹配歌词',
                      onPressed: onSearch,
                      color: iconColor,
                      icon: const Icon(Icons.search_rounded),
                    ),
                  if (onOffset != null)
                    IconButton(
                      tooltip: '歌词偏移',
                      onPressed: onOffset,
                      color: iconColor,
                      icon: const Icon(Icons.hourglass_empty_rounded),
                    ),
                  if (toggleTranslation != null)
                    IconButton(
                      tooltip: showTranslation ? '隐藏译文' : '显示译文',
                      onPressed: toggleTranslation,
                      color: iconColor.withValues(
                        alpha: showTranslation ? 1 : 0.45,
                      ),
                      icon: const Icon(BmIcons.translate, size: 30),
                    ),
                  if (onSubtitles != null)
                    IconButton(
                      tooltip: 'AI字幕',
                      onPressed: onSubtitles,
                      color: iconColor,
                      icon: const Icon(Icons.subtitles_outlined),
                    ),
                  if (!carMode)
                    IconButton(
                      tooltip: '歌词外观',
                      onPressed: onAppearance,
                      color: iconColor,
                      icon: HugeIcon(
                        icon: HugeIcons.strokeRoundedPreferenceHorizontal,
                        color: iconColor,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
