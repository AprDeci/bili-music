import 'dart:async';

import 'package:bilimusic/common/util/platform_util.dart';
import 'package:bilimusic/core/hive/hive_keys.dart';
import 'package:bilimusic/core/settings/app_settings_store.dart';
import 'package:bilimusic/feature/metadata/domain/metadata_state.dart';
import 'package:bilimusic/feature/metadata/logic/metadata_controller.dart';
import 'package:bilimusic/feature/player/domain/player_state.dart';
import 'package:bilimusic/feature/player/domain/bili_subtitle.dart';
import 'package:bilimusic/feature/player/domain/player_subtitle_state.dart';
import 'package:bilimusic/feature/player/logic/lyrics/lyric_timeline.dart';
import 'package:bilimusic/feature/player/logic/lyrics/player_subtitle_controller.dart';
import 'package:bilimusic/feature/player/logic/player_controller.dart';
import 'package:bilimusic/feature/player/logic/display/player_display_metadata.dart';
import 'package:desktop_lyrics/desktop_lyrics.dart';
import 'package:flutter/material.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'desktop_lyrics_controller.g.dart';

@Riverpod(keepAlive: true)
class DesktopLyricsController extends _$DesktopLyricsController {
  DesktopLyrics? _lyrics;
  Future<void> _syncQueue = Future<void>.value();
  bool _pluginEnabled = false;
  String? _renderedStableId;
  String? _renderedLine;
  double? _renderedProgress;

  @override
  bool build() {
    final bool enabled = ref
        .read(appSettingsStoreProvider)
        .readBool(HiveKeys.desktopLyricsEnabled, defaultValue: false);
    if (!PlatformUtil.isDesktopLyricsSupported) {
      return enabled;
    }

    _lyrics = DesktopLyrics();
    ref.listen<PlayerState>(
      playerControllerProvider,
      (_, _) => _scheduleSync(),
      fireImmediately: true,
    );
    ref.listen<MetadataState>(
      metadataControllerProvider,
      (_, _) => _scheduleSync(),
      fireImmediately: true,
    );
    ref.listen<PlayerSubtitleState>(
      playerSubtitleControllerProvider,
      (_, _) => _scheduleSync(),
      fireImmediately: true,
    );
    return enabled;
  }

  Future<void> setEnabled(bool value) async {
    state = value;
    await ref
        .read(appSettingsStoreProvider)
        .writeBool(HiveKeys.desktopLyricsEnabled, value);
    _scheduleSync();
  }

  Future<void> toggle() => setEnabled(!state);

  void _scheduleSync() {
    if (!PlatformUtil.isDesktopLyricsSupported) {
      return;
    }
    _syncQueue = _syncQueue.then((_) => _sync());
  }

  Future<void> _sync() async {
    final DesktopLyrics? lyrics = _lyrics;
    if (lyrics == null) {
      return;
    }
    if (!state) {
      await _clearAndDisable(lyrics);
      return;
    }

    final PlayerState playerState = ref.read(playerControllerProvider);
    final MetadataState metadataState = ref.read(metadataControllerProvider);
    final String? stableId = playerState.currentItem?.stableId;
    if (_renderedStableId != null && _renderedStableId != stableId) {
      await _clearAndDisable(lyrics);
    }
    final String? rawLyrics =
        playerState.currentItem?.isSpoken == false &&
            metadataState.stableId == stableId
        ? resolveDisplayLyrics(metadataState.metadata)
        : null;
    final PlayerSubtitleState subtitles = ref.read(
      playerSubtitleControllerProvider,
    );
    final bool useSubtitles =
        subtitles.stableId == stableId && subtitles.usesSubtitles;
    final DesktopLyricFrame? frame = useSubtitles
        ? resolveDesktopSubtitleFrame(
            subtitles.lines,
            position: playerState.position,
            offsetMs: subtitles.offsetMs,
          )
        : resolveDesktopLyricFrame(
            rawLyrics,
            position: playerState.position,
            offsetMs: resolveDisplayLyricOffsetMs(metadataState.metadata),
          );
    if (frame == null) {
      await _clearAndDisable(lyrics);
      return;
    }

    await _setPluginEnabled(lyrics, true);
    if (!ref.mounted) {
      return;
    }
    final currentItem = ref.read(playerControllerProvider).currentItem;
    if (currentItem?.stableId != playerState.currentItem?.stableId ||
        currentItem?.kind != playerState.currentItem?.kind ||
        currentItem?.collectionId != playerState.currentItem?.collectionId) {
      await _clearAndDisable(lyrics);
      return;
    }
    if (_renderedLine == frame.line && _renderedProgress == frame.progress) {
      return;
    }
    await lyrics.render(
      DesktopLyricsFrame.line(
        currentLine: frame.line,
        lineProgress: frame.progress,
      ),
    );
    _renderedLine = frame.line;
    _renderedProgress = frame.progress;
    _renderedStableId = stableId;
  }

  Future<void> _clearAndDisable(DesktopLyrics lyrics) async {
    if (_pluginEnabled && _renderedLine != '') {
      await lyrics.render(const DesktopLyricsFrame.line(currentLine: ''));
      _renderedLine = '';
      _renderedProgress = 1;
    }
    _renderedStableId = null;
    await _setPluginEnabled(lyrics, false);
  }

  Future<void> _setPluginEnabled(DesktopLyrics lyrics, bool enabled) async {
    if (_pluginEnabled == enabled) {
      return;
    }
    await lyrics.apply(
      lyrics.state.copyWith(
        interaction: lyrics.state.interaction.copyWith(enabled: enabled),
        background: lyrics.state.background.copyWith(
          opacity: 0.3,
          backgroundColor: Colors.black,
        ),
        text: lyrics.state.text.copyWith(
          fontSize: 24,
          textColor: Colors.green[100],
        ),
        gradient: lyrics.state.gradient.copyWith(textGradientEnabled: false),
      ),
    );
    _pluginEnabled = enabled;
  }
}

typedef DesktopLyricFrame = LyricFrame;

DesktopLyricFrame? resolveDesktopSubtitleFrame(
  List<BiliSubtitleLine> lines, {
  required Duration position,
  required int offsetMs,
}) {
  final int time = position.inMilliseconds + offsetMs;
  BiliSubtitleLine? current;
  for (final BiliSubtitleLine line in lines) {
    if (line.startMs > time) break;
    current = line;
  }
  return current != null && time < current.endMs
      ? DesktopLyricFrame(line: current.text, progress: 1)
      : null;
}

DesktopLyricFrame? resolveDesktopLyricFrame(
  String? rawLyrics, {
  required Duration position,
  required int offsetMs,
}) {
  return LyricTimeline.parse(rawLyrics)
      .frameAt(position, adjustmentMs: offsetMs, holdLastLine: true);
}
