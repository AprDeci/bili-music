import 'package:bilimusic/feature/metadata/domain/metadata_state.dart';
import 'package:bilimusic/feature/metadata/logic/metadata_controller.dart';
import 'package:bilimusic/feature/player/domain/player_subtitle_state.dart';
import 'package:bilimusic/feature/player/logic/display/player_display_metadata.dart';
import 'package:bilimusic/feature/player/logic/lyrics/player_subtitle_controller.dart';
import 'package:bilimusic/feature/player/logic/player_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kubai_icons/line.dart';

Future<void> showLyricOffsetSheet(BuildContext context) async {
  await showModalBottomSheet<void>(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
    ),
    builder: (BuildContext context) {
      return const _LyricOffsetSheet();
    },
  );
}

class _LyricOffsetSheet extends ConsumerStatefulWidget {
  const _LyricOffsetSheet();

  @override
  ConsumerState<_LyricOffsetSheet> createState() => _LyricOffsetSheetState();
}

class _LyricOffsetSheetState extends ConsumerState<_LyricOffsetSheet> {
  static const int _stepMs = 500;
  bool _busy = false;
  String? _message;

  Future<void> _calibrate() async {
    setState(() {
      _busy = true;
      _message = null;
    });
    String message;
    try {
      final applied = await ref
          .read(metadataControllerProvider.notifier)
          .calibrateOffset();
      message = applied ? '已校准' : '匹配不足，已保留原偏移';
    } on Object {
      message = '校准失败，请重试';
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _message = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final item = ref.watch(
      playerControllerProvider.select((value) => value.currentItem),
    );
    final bool isSpoken = item?.isSpoken ?? false;
    final PlayerSubtitleState subtitleState = ref.watch(
      playerSubtitleControllerProvider,
    );
    final bool usesSubtitles =
        subtitleState.stableId == item?.stableId && subtitleState.usesSubtitles;
    if (isSpoken && !usesSubtitles) {
      return const SizedBox.shrink();
    }
    final MetadataState metadataState = isSpoken
        ? const MetadataState()
        : ref.watch(metadataControllerProvider);
    final int offsetMs = usesSubtitles
        ? subtitleState.offsetMs
        : resolveDisplayLyricOffsetMs(metadataState.metadata);
    void adjustOffset(int deltaMs) {
      setState(() => _message = null);
      if (usesSubtitles) {
        ref
            .read(playerSubtitleControllerProvider.notifier)
            .adjustOffset(deltaMs);
      } else {
        ref.read(metadataControllerProvider.notifier).adjustOffset(deltaMs);
      }
    }

    final ThemeData theme = Theme.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              IconButton(
                tooltip: '歌词延后 0.5 秒',
                onPressed: _busy ? null : () => adjustOffset(-_stepMs),
                icon: const KubaiLineIcon(KubaiLineIcons.minus),
              ),
              SizedBox(
                width: 96,
                child: Center(
                  child: Text(
                    _formatOffset(offsetMs),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.onSurface,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: '歌词提前 0.5 秒',
                onPressed: _busy ? null : () => adjustOffset(_stepMs),
                icon: const KubaiLineIcon(KubaiLineIcons.plus),
              ),
            ],
          ),
        ),
        if (!usesSubtitles &&
            item != null &&
            subtitleState.stableId == item.stableId &&
            metadataState.metadata?.stableId == item.stableId &&
            resolveDisplayLyrics(metadataState.metadata) != null &&
            subtitleState.tracks.any((track) => !track.isTranslated))
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton.icon(
                    onPressed: _busy ? null : _calibrate,
                    icon: const KubaiLineIcon(KubaiLineIcons.wandSparkles),
                    label: Text(_busy ? '校准中…' : '自动校准'),
                  ),
                  if (_message != null)
                    Text(_message!, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

String _formatOffset(int offsetMs) {
  final double seconds = offsetMs / Duration.millisecondsPerSecond;
  if (offsetMs > 0) {
    return '+${seconds.toStringAsFixed(1)}s';
  }
  return '${seconds.toStringAsFixed(1)}s';
}
