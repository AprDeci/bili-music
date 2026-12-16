import 'package:bilimusic/feature/metadata/domain/metadata.dart';
import 'package:bilimusic/feature/metadata/domain/metadata_state.dart';
import 'package:bilimusic/feature/metadata/logic/metadata_controller.dart';
import 'package:bilimusic/feature/player/domain/bili_subtitle.dart';
import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:bilimusic/feature/player/domain/player_state.dart';
import 'package:bilimusic/feature/player/domain/player_subtitle_state.dart';
import 'package:bilimusic/feature/player/logic/lyrics/player_subtitle_controller.dart';
import 'package:bilimusic/feature/player/logic/player_controller.dart';
import 'package:bilimusic/feature/player/ui/lyrics/player_lyric_preview.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _item = PlayableItem(
  aid: 1,
  bvid: 'BV1',
  title: 'Song',
  author: 'Artist',
  coverUrl: '',
);

void main() {
  testWidgets('previews active and next lyrics, honoring source and offsets', (
    tester,
  ) async {
    final player = _Player();
    final subtitles = _Subtitles();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          playerControllerProvider.overrideWith(() => player),
          playerSubtitleControllerProvider.overrideWith(() => subtitles),
          metadataControllerProvider.overrideWithValue(
            MetadataState(
              stableId: _item.stableId,
              metadata: Metadata(
                stableId: _item.stableId,
                lyrics:
                    '[offset:100]\n[00:01.00]First\n[00:01.50]\n'
                    '[00:02.00]Second\n[00:03.00]Third',
                lyricOffsetMs: 150,
              ),
            ),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: PlayerLyricPreview(item: _item)),
        ),
      ),
    );
    expect(find.text('First'), findsOneWidget);
    expect(find.text('Second'), findsOneWidget);
    expect(find.text('Third'), findsNothing);

    player.setPosition(1750);
    await tester.pump();
    expect(find.text('First'), findsNothing);
    expect(find.text('Second'), findsOneWidget);
    expect(find.text('Third'), findsOneWidget);

    subtitles.select('zh', offsetMs: 250);
    await tester.pump();
    expect(find.text('Second'), findsNothing);
    expect(find.text('Opening'), findsNothing);
    expect(find.text('Closing'), findsOneWidget);

    subtitles.useMeting();
    player.setPosition(0);
    await tester.pump();
    expect(find.text('Opening'), findsNothing);
    expect(find.text('Closing'), findsNothing);
    expect(find.text('First'), findsOneWidget);

    player.changeItem(_item.copyWith(bvid: 'BV2'));
    await tester.pump();
    expect(find.text('First'), findsNothing);
    expect(tester.getSize(find.byType(PlayerLyricPreview)), Size.zero);
  });

  testWidgets('takes no space without an item or lyrics', (tester) async {
    for (final item in [null, _item]) {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            playerControllerProvider.overrideWith(_Player.new),
            playerSubtitleControllerProvider.overrideWith(_Subtitles.new),
            metadataControllerProvider.overrideWithValue(const MetadataState()),
          ],
          child: MaterialApp(
            home: Scaffold(body: PlayerLyricPreview(item: item)),
          ),
        ),
      );
      expect(tester.getSize(find.byType(PlayerLyricPreview)), Size.zero);
    }
  });
}

class _Player extends PlayerController {
  @override
  PlayerState build() => const PlayerState(currentItem: _item);

  void setPosition(int milliseconds) {
    state = state.copyWith(position: Duration(milliseconds: milliseconds));
  }

  void changeItem(PlayableItem item) =>
      state = state.copyWith(currentItem: item);
}

class _Subtitles extends PlayerSubtitleController {
  @override
  PlayerSubtitleState build() => PlayerSubtitleState(stableId: _item.stableId);

  void select(String id, {required int offsetMs}) {
    state = state.copyWith(
      selectedTrackId: id,
      offsetMs: offsetMs,
      lines: const [
        BiliSubtitleLine(startMs: 1000, endMs: 1500, text: 'Opening'),
        BiliSubtitleLine(startMs: 2000, endMs: 3000, text: 'Closing'),
      ],
    );
  }
}
