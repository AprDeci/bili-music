import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:bilimusic/feature/player/domain/player_display_info.dart';
import 'package:bilimusic/feature/player/domain/player_online_audience.dart';
import 'package:bilimusic/feature/player/domain/player_state.dart';
import 'package:bilimusic/feature/player/logic/player_online_audience_controller.dart';
import 'package:bilimusic/feature/player/ui/components/player_artwork.dart';
import 'package:bilimusic/feature/player/ui/components/player_controls.dart';
import 'package:bilimusic/feature/player/ui/mobile/portrait/player_main_scroll.dart';
import 'package:bilimusic/feature/player/ui/mobile/portrait/player_shared.dart';
import 'package:bilimusic/feature/player/ui/mobile/portrait/player_tool_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ClassicPlayerMainPage extends ConsumerStatefulWidget {
  const ClassicPlayerMainPage({
    super.key,
    required this.state,
    required this.item,
    required this.display,
    required this.commentCount,
    required this.canOpenJumpPanel,
    required this.onPartTap,
    required this.onOpenCollectionSheet,
    required this.isFavorite,
    required this.onFavoriteToggle,
    required this.onToggleSource,
    required this.onSeek,
    required this.onToggleQueueMode,
    required this.onBackward,
    required this.onTogglePlayback,
    required this.onForward,
    required this.onOpenQueue,
    required this.onOpenComments,
  });

  final PlayerState state;
  final PlayableItem? item;
  final PlayerDisplayInfo display;
  final int? commentCount;
  final bool canOpenJumpPanel;
  final VoidCallback? onPartTap;
  final VoidCallback? onOpenCollectionSheet;
  final bool isFavorite;
  final VoidCallback? onFavoriteToggle;
  final VoidCallback onToggleSource;
  final ValueChanged<double> onSeek;
  final VoidCallback onToggleQueueMode;
  final VoidCallback onBackward;
  final VoidCallback onTogglePlayback;
  final VoidCallback onForward;
  final VoidCallback onOpenQueue;
  final VoidCallback? onOpenComments;

  @override
  ConsumerState<ClassicPlayerMainPage> createState() =>
      _ClassicPlayerMainPageState();
}

class _ClassicPlayerMainPageState extends ConsumerState<ClassicPlayerMainPage> {
  @override
  Widget build(BuildContext context) {
    final MediaQueryData mediaQuery = MediaQuery.of(context);
    final Size screenSize = mediaQuery.size;
    final bool isCompact = screenSize.height < 600;
    final double artworkSize = playerArtworkSize(screenSize);
    final AsyncValue<PlayerOnlineAudience?> onlineAudienceAsync = ref.watch(
      playerOnlineAudienceControllerProvider,
    );
    final PlayerOnlineAudience? onlineAudience = switch (onlineAudienceAsync) {
      AsyncData<PlayerOnlineAudience?>(:final value) => value,
      _ => null,
    };
    final String? onlineAudienceLabel = onlineAudience == null
        ? null
        : _buildAudienceLabel(onlineAudience);

    return PlayerMainScroll(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _RepaintSection(
            child: _PlayerHeroAndTitle(
              artworkSize: artworkSize,
              isCompact: isCompact,
              item: widget.item,
              display: widget.display,
              isFavorite: widget.isFavorite,
              onlineAudienceLabel: onlineAudienceLabel,
              onFavoriteToggle: widget.onFavoriteToggle,
              onToggleSource: widget.onToggleSource,
            ),
          ),
          const Spacer(),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              _RepaintSection(
                child: _PlayerStatusAndTools(
                  state: widget.state,
                  item: widget.item,
                  commentCount: widget.commentCount,
                  canOpenJumpPanel: widget.canOpenJumpPanel,
                  onPartTap: widget.onPartTap,
                  onOpenCollectionSheet: widget.onOpenCollectionSheet,
                  onOpenComments: widget.onOpenComments,
                ),
              ),
              SizedBox(height: isCompact ? 6 : 10),
              _RepaintSection(
                child: PlayerProgressHost(
                  state: widget.state,
                  onChanged: widget.onSeek,
                ),
              ),
              SizedBox(height: isCompact ? 6 : 10),
              _RepaintSection(
                child: PlayerTransportControls(
                  state: widget.state,
                  onToggleQueueMode: widget.onToggleQueueMode,
                  onBackward: widget.onBackward,
                  onTogglePlayback: widget.onTogglePlayback,
                  onForward: widget.onForward,
                  onOpenQueue: widget.onOpenQueue,
                ),
              ),
            ],
          ),
          SizedBox(
            height: isCompact || mediaQuery.padding.bottom > 0 ? 40 : 50,
          ),
        ],
      ),
    );
  }
}

class _RepaintSection extends StatelessWidget {
  const _RepaintSection({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(child: child);
  }
}

class _PlayerHeroAndTitle extends StatelessWidget {
  const _PlayerHeroAndTitle({
    required this.artworkSize,
    required this.isCompact,
    required this.item,
    required this.display,
    required this.isFavorite,
    required this.onlineAudienceLabel,
    required this.onFavoriteToggle,
    required this.onToggleSource,
  });

  final double artworkSize;
  final bool isCompact;
  final PlayableItem? item;
  final PlayerDisplayInfo display;
  final bool isFavorite;
  final String? onlineAudienceLabel;
  final VoidCallback? onFavoriteToggle;
  final VoidCallback onToggleSource;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SizedBox(height: isCompact ? 8 : 12),
        Center(
          child: SizedBox(
            width: artworkSize,
            height: artworkSize,
            child: Stack(
              children: <Widget>[
                GestureDetector(
                  onDoubleTap: display.canToggleSource ? onToggleSource : null,
                  child: Hero(
                    tag: 'artwork',
                    child: PlayerArtworkFrame(coverUrl: display.coverUrl ?? ''),
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: isCompact ? 16 : 28),
        PlayerTrackHeader(
          title: display.title ?? '还没有选择播放内容',
          subtitle: display.stableId == null
              ? '从搜索页选一条视频或音频后，这里会显示当前播放信息。'
              : display.artist ?? '',
          isFavoriteEnabled: item != null,
          isFavorite: isFavorite,
          onFavoriteToggle: onFavoriteToggle,
          onSubtitleTap: playerArtistTap(context, display.artistUpMid),
        ),
        if (onlineAudienceLabel != null) ...<Widget>[
          const SizedBox(height: 12),
          Row(children: <Widget>[PlayerBadge(label: onlineAudienceLabel!)]),
        ],
      ],
    );
  }
}

class _PlayerStatusAndTools extends StatelessWidget {
  const _PlayerStatusAndTools({
    required this.state,
    required this.item,
    required this.commentCount,
    required this.canOpenJumpPanel,
    required this.onPartTap,
    required this.onOpenCollectionSheet,
    required this.onOpenComments,
  });

  final PlayerState state;
  final PlayableItem? item;
  final int? commentCount;
  final bool canOpenJumpPanel;
  final VoidCallback? onPartTap;
  final VoidCallback? onOpenCollectionSheet;
  final VoidCallback? onOpenComments;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        PlayerPlaybackStatusChip(state: state),
        if (state.statusHint != null) const SizedBox(height: 12),
        PlayerToolBar(
          state: state,
          item: item,
          commentCount: commentCount,
          canOpenJumpPanel: canOpenJumpPanel,
          onPartTap: onPartTap,
          onOpenCollectionSheet: onOpenCollectionSheet,
          onOpenComments: onOpenComments,
        ),
      ],
    );
  }
}

String? _buildAudienceLabel(PlayerOnlineAudience audience) {
  final String? preferredText = switch ((
    audience.showTotal,
    audience.showCount,
  )) {
    (true, _) when audience.totalText?.isNotEmpty ?? false =>
      audience.totalText,
    (_, true) when audience.countText?.isNotEmpty ?? false =>
      audience.countText,
    _ when audience.totalText?.isNotEmpty ?? false => audience.totalText,
    _ when audience.countText?.isNotEmpty ?? false => audience.countText,
    _ => null,
  };

  if (preferredText == null) {
    return null;
  }
  if (preferredText.contains('人')) {
    return preferredText;
  }
  return '$preferredText人在听';
}
