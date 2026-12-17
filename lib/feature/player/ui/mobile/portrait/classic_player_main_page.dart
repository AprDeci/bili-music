import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:bilimusic/feature/player/domain/player_display_info.dart';
import 'package:bilimusic/feature/player/domain/player_online_audience.dart';
import 'package:bilimusic/feature/player/logic/player_online_audience_controller.dart';
import 'package:bilimusic/feature/player/ui/components/player_artwork.dart';
import 'package:bilimusic/feature/player/ui/mobile/portrait/player_bottom_controls.dart';
import 'package:bilimusic/feature/player/ui/mobile/portrait/player_main_scroll.dart';
import 'package:bilimusic/feature/player/ui/mobile/portrait/player_portrait_layout.dart';
import 'package:bilimusic/feature/player/ui/mobile/portrait/player_shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ClassicPlayerMainPage extends ConsumerWidget {
  const ClassicPlayerMainPage({super.key, required this.data});

  final PlayerPortraitData data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final artworkSize = playerArtworkSize(MediaQuery.sizeOf(context));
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

    return LayoutBuilder(
      builder: (context, box) {
        final compact = box.maxHeight < 600;
        return PlayerMainScroll(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
                child: RepaintBoundary(
                  child: _PlayerHeroAndTitle(
                    artworkSize: artworkSize,
                    isCompact: compact,
                    item: data.item,
                    display: data.display,
                    isFavorite: data.isFavorite,
                    onlineAudienceLabel: onlineAudienceLabel,
                    onFavoriteToggle: data.onFavoriteToggle,
                    onToggleSource: data.onToggleSource,
                  ),
                ),
              ),
              const Spacer(),
              PlayerBottomControls(
                data: data,
                compact: compact,
                margin: compact ? 16 : box.maxWidth * .075,
              ),
            ],
          ),
        );
      },
    );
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
