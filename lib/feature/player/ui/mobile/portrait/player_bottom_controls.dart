import 'package:bilimusic/feature/player/ui/components/player_controls.dart';
import 'package:bilimusic/feature/player/ui/mobile/portrait/player_portrait_layout.dart';
import 'package:bilimusic/feature/player/ui/mobile/portrait/player_tool_bar.dart';
import 'package:flutter/material.dart';

class PlayerBottomControls extends StatelessWidget {
  const PlayerBottomControls({
    super.key,
    required this.data,
    required this.compact,
    required this.margin,
    this.showLoadingStatus = true,
    this.playColor,
    this.onPreview,
  });

  final PlayerPortraitData data;
  final bool compact;
  final double margin;
  final bool showLoadingStatus;
  final Color? playColor;
  final ValueChanged<double?>? onPreview;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showLoadingStatus || data.state.hasError)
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
            onPreview: onPreview,
          ),
        ),
        SizedBox(height: compact ? 2 : 6),
        SizedBox(
          height: 66,
          child: PlayerTransportControls(
            state: data.state,
            playColor: playColor,
            onToggleQueueMode: data.onToggleQueueMode,
            onBackward: data.onBackward,
            onTogglePlayback: data.onTogglePlayback,
            onForward: data.onForward,
            onOpenQueue: data.onOpenQueue,
          ),
        ),
        SizedBox(height: compact ? 8 : 14),
      ],
    );
  }
}
