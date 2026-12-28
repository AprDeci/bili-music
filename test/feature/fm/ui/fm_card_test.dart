import 'package:bilimusic/common/components/group_card.dart';
import 'package:bilimusic/feature/fm/logic/fm_controller.dart';
import 'package:bilimusic/feature/fm/ui/components/fm_artwork.dart';
import 'package:bilimusic/feature/fm/ui/fm_card.dart';
import 'package:bilimusic/feature/metadata/domain/metadata.dart';
import 'package:bilimusic/feature/metadata/domain/metadata_state.dart';
import 'package:bilimusic/feature/metadata/logic/metadata_controller.dart';
import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:bilimusic/feature/player/ui/components/player_playback_waveform.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Fm extends FmController {
  bool? refreshRequested;

  @override
  FmState build() => (
    track: null,
    playing: false,
    busy: false,
    active: false,
    hasSession: false,
    boosted: false,
    diagnostics: '',
  );

  @override
  Future<void> start({bool refresh = false}) async {
    refreshRequested = refresh;
    state = (
      track: const PlayableItem(
        aid: 1,
        bvid: 'BV1',
        title: '测试一首特别长的歌曲名称以确保窄屏正常显示',
        author: 'UP',
        coverUrl: '',
      ),
      playing: true,
      busy: false,
      active: true,
      hasSession: true,
      boosted: false,
      diagnostics: '',
    );
  }
}

void main() {
  for (final width in [280.0, 360.0, 520.0, 760.0]) {
    testWidgets('FM card uses ranking card and starts playback at $width', (
      tester,
    ) async {
      final fm = _Fm();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            fmControllerProvider.overrideWith(() => fm),
            metadataControllerProvider.overrideWithValue(
              MetadataState(
                stableId: width == 360 ? 'bvid:BV1' : 'bvid:BV2',
                metadata: const Metadata(
                  stableId: 'bvid:BV1',
                  title: ' 刮削歌名 ',
                  artist: ' 歌手名 ',
                ),
              ),
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: width,
                child: FmCard(car: width == 760),
              ),
            ),
          ),
        ),
      );
      expect(find.text('私人 FM'), findsOneWidget);
      expect(find.text('Personal FM'), findsNothing);
      expect(find.byType(FmArtwork), findsOneWidget);
      expect(find.byTooltip('换一批'), findsNothing);
      expect(find.byType(PlayerPlaybackWaveform), findsNothing);

      await tester.tap(find.byTooltip('开始播放'));
      await tester.pumpAndSettle();
      expect(fm.refreshRequested, isFalse);
      expect(find.byTooltip('暂停'), findsOneWidget);
      final song = width == 360
          ? find.text('刮削歌名 - 歌手名')
          : find.textContaining('测试一首');
      expect(song, findsOneWidget);
      final artwork = tester.getRect(find.byType(FmArtwork));
      final label = tester.getRect(song);
      final title = tester.getRect(find.text('私人 FM'));
      final button = tester.getRect(find.byType(IconButton));
      expect(artwork.bottom, lessThan(label.top));
      expect(label.bottom, lessThan(title.top));
      expect(title.left, closeTo(label.left, 1));
      expect(button.center.dy, closeTo(title.center.dy, 1));
      final card = tester.getRect(find.byType(GroupCard));
      expect(card.left, tester.getTopLeft(find.byType(FmCard)).dx);
      expect(card.width, lessThanOrEqualTo(width == 760 ? 240 : 190));
      expect(card.height, lessThan(width == 760 ? 330 : 270));
      expect(find.byType(GroupCard), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
