import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:bilimusic/feature/metadata/logic/metadata_controller.dart';
import 'package:bilimusic/feature/player/domain/player_display_info.dart';
import 'package:bilimusic/feature/player/domain/player_state.dart';
import 'package:bilimusic/feature/player/logic/display/player_display_metadata.dart';
import 'package:bilimusic/feature/player/logic/lyrics/lyric_timeline.dart';
import 'package:bilimusic/feature/player/logic/media_session/app_audio_handler.dart';
import 'package:bilimusic/feature/player/logic/player_controller.dart';
import 'package:bilimusic/feature/player/logic/display/player_display_provider.dart';
import 'package:bilimusic/feature/player/logic/media_session/player_media_item_mapper.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'player_media_session_sync.g.dart';

@riverpod
void playerMediaSessionSync(Ref ref) {
  final AppAudioHandler handler = ref.watch(appAudioHandlerProvider);
  MediaItem? original;
  String? lyricsId;
  LyricTimeline? timeline;
  int offsetMs = 0;
  String? lastLine;

  void publishCurrent({bool refresh = false}) {
    final PlayerState state = ref.read(playerControllerProvider);
    final MediaItem? base = original;
    if (base?.id != state.currentItem?.stableId) return;
    final String? line =
        base != null &&
            base.id == lyricsId &&
            state.currentItem?.isSpoken == false &&
            state.isReady &&
            !state.isLoading
        ? timeline?.frameAt(state.position, adjustmentMs: offsetMs)?.line
        : null;
    if (!refresh && line == lastLine) return;
    lastLine = line;
    MediaItem? current = base;
    if (base != null && line != null) {
      final String subtitle = [
        base.title,
        base.artist?.trim() ?? '',
      ].where((part) => part.isNotEmpty).join(' - ');
      current = base.copyWith(
        title: line,
        displayTitle: line,
        artist: subtitle,
        displaySubtitle: subtitle,
      );
    }
    if (_mediaContent(handler.mediaItem.value) != _mediaContent(current)) {
      handler.updateCurrentMediaItem(current);
    }
  }

  void publish() {
    final PlayerState state = ref.read(playerControllerProvider);
    final PlayerDisplayInfo display = ref.read(playerDisplayProvider);
    final List<MediaItem> queue = state.queue
        .map(
          (item) => buildPlayerQueueMediaItem(
            item,
            queueSourceLabel: state.queueSourceLabel,
            duration: item.stableId == state.currentItem?.stableId
                ? state.duration ?? state.audioStream?.duration
                : null,
            display: display,
          ),
        )
        .toList(growable: false);
    final item = state.currentItem;
    final stream = state.audioStream;
    original = item == null
        ? null
        : stream == null
        ? buildPlayerQueueMediaItem(
            item,
            queueSourceLabel: state.queueSourceLabel,
            duration: state.duration,
            display: display,
          )
        : buildPlayerMediaItem(
            item,
            audioStream: stream,
            queueSourceLabel: state.queueSourceLabel,
            duration: state.duration,
            display: display,
          );
    if (!listEquals(
      handler.queue.value.map(_mediaContent).toList(growable: false),
      queue.map(_mediaContent).toList(growable: false),
    )) {
      unawaited(handler.updateQueue(queue));
    }
    publishCurrent(refresh: true);
  }

  if (!kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS)) {
    ref.listen(
      metadataControllerProvider.select(
        (state) => (state.stableId, state.metadata, state.isLoading),
      ),
      (_, data) {
        final (id, metadata, loading) = data;
        lyricsId = loading || metadata?.stableId != id ? null : id;
        timeline = lyricsId == null
            ? null
            : LyricTimeline.parse(resolveDisplayLyrics(metadata));
        offsetMs = resolveDisplayLyricOffsetMs(metadata);
        publishCurrent();
      },
      fireImmediately: true,
    );
    ref.listen(
      playerControllerProvider.select(
        (state) => (state.position, state.isReady, state.isLoading),
      ),
      (_, _) => publishCurrent(),
    );
  }

  ref.listen(
    playerControllerProvider.select(
      (state) => (
        state.queue,
        state.currentItem,
        state.queueSourceLabel,
        state.duration,
        state.audioStream,
      ),
    ),
    (_, _) => publish(),
  );
  ref.listen(
    playerDisplayProvider.select(
      (display) =>
          (display.stableId, display.title, display.artist, display.coverUrl),
    ),
    (_, _) => publish(),
    fireImmediately: true,
  );
}

Record? _mediaContent(MediaItem? item) => item == null
    ? null
    : (
        item.id,
        item.album,
        item.title,
        item.artist,
        item.artUri,
        item.duration,
        item.displayTitle,
        item.displaySubtitle,
        item.displayDescription,
      );
