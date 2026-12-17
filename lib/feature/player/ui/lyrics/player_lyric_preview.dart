import 'package:bilimusic/feature/metadata/domain/metadata.dart';
import 'package:bilimusic/feature/metadata/logic/metadata_controller.dart';
import 'package:bilimusic/feature/player/domain/bili_subtitle.dart';
import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:bilimusic/feature/player/domain/player_subtitle_state.dart';
import 'package:bilimusic/feature/player/logic/display/player_display_metadata.dart';
import 'package:bilimusic/feature/player/logic/lyrics/player_subtitle_controller.dart';
import 'package:bilimusic/feature/player/logic/player_controller.dart';
import 'package:bilimusic/feature/player/ui/lyrics/player_subtitle_document.dart';
import 'package:flutter/material.dart';
import 'package:flutter_lyric/flutter_lyric.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class PlayerLyricPreview extends ConsumerStatefulWidget {
  const PlayerLyricPreview({
    super.key,
    required this.item,
    this.singleLine = false,
  });

  final PlayableItem? item;
  final bool singleLine;

  @override
  ConsumerState<PlayerLyricPreview> createState() => _PlayerLyricPreviewState();
}

class _PlayerLyricPreviewState extends ConsumerState<PlayerLyricPreview> {
  final LyricController _controller = LyricController();
  (String?, List<BiliSubtitleLine>?)? _loadedLyrics;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final PlayableItem? item = widget.item;
    if (item == null) return const SizedBox.shrink();

    final String stableId = item.stableId;
    final PlayerSubtitleState subtitles = ref.watch(
      playerSubtitleControllerProvider,
    );
    final bool useSubtitles =
        subtitles.stableId == stableId && subtitles.usesSubtitles;
    final Metadata? metadata = useSubtitles || item.isSpoken
        ? null
        : ref.watch(
            metadataControllerProvider.select(
              (state) => state.stableId == stableId ? state.metadata : null,
            ),
          );
    final String? lyrics = resolveDisplayLyrics(metadata);
    final List<BiliSubtitleLine>? subtitleLines = useSubtitles
        ? subtitles.lines
        : null;
    final input = (lyrics, subtitleLines);
    if (_loadedLyrics != input) {
      _loadedLyrics = input;
      final LyricDocument? document = subtitleLines != null
          ? buildSubtitleDocument(subtitleLines)
          : lyrics != null
          ? LyricDocument.parse(lyrics)
          : null;
      if (document == null) {
        _controller.clear();
      } else {
        _controller.loadDocument(
          document.copyWith(
            lines: document.lines
                .where((line) => line.text.trim().isNotEmpty)
                .toList(),
          ),
        );
      }
    }

    final List<LyricLine>? lines = _controller.document?.lines;
    if (lines == null || lines.isEmpty) return const SizedBox.shrink();

    final Duration? position = ref.watch(
      playerControllerProvider.select(
        (state) =>
            state.currentItem?.stableId == stableId ? state.position : null,
      ),
    );
    if (position == null) return const SizedBox.shrink();

    _controller
      ..timeOffset = Duration(
        milliseconds: useSubtitles
            ? subtitles.offsetMs
            : resolveDisplayLyricOffsetMs(metadata),
      )
      ..setPosition(position);
    final int index = _controller.activeLineIndex ?? 0;
    final TextStyle? style = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(fontSize: 16, height: 1.8);

    Widget line(int index, Color color) => Text(
      lines[index].text.trim().replaceAll('\n', ' '),
      style: style?.copyWith(color: color),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          line(
            index,
            widget.singleLine
                ? Theme.of(context).colorScheme.onSurface.withValues(alpha: .64)
                : Colors.white,
          ),
          if (!widget.singleLine && index + 1 < lines.length)
            line(index + 1, Colors.white38),
        ],
      ),
    );
  }
}
