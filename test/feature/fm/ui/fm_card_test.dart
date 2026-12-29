import 'package:bilimusic/common/components/group_card.dart';
import 'package:bilimusic/feature/favorites/logic/favorite_entry_metadata.dart';
import 'package:bilimusic/feature/fm/logic/fm_controller.dart';
import 'package:bilimusic/feature/fm/ui/components/fm_artwork.dart';
import 'package:bilimusic/feature/fm/ui/fm_card.dart';
import 'package:bilimusic/feature/metadata/domain/metadata.dart';
import 'package:bilimusic/feature/metadata/domain/metadata_state.dart';
import 'package:bilimusic/feature/metadata/logic/metadata_controller.dart';
import 'package:bilimusic/feature/metadata/logic/metadata_lookup_service.dart';
import 'package:bilimusic/feature/meting/data/meting_repository.dart';
import 'package:bilimusic/feature/meting/domain/meting_search_item.dart';
import 'package:bilimusic/feature/meting/domain/meting_server.dart';
import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:bilimusic/feature/player/ui/components/player_playback_waveform.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Fm extends FmController {
  _Fm({this.preview});
  final PlayableItem? preview;
  bool? refreshRequested;
  int checks = 0;

  @override
  void checkSession() => checks++;

  @override
  FmState build() => (
    track: preview,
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

class _Pictures extends MetingRepository {
  int searches = 0;
  bool fail = false;

  @override
  Future<List<MetingSearchItem>> search({
    required String keyword,
    MetingServer server = MetingServer.netease,
  }) async {
    searches++;
    return [
      MetingSearchItem(id: '1', title: keyword, author: '歌手', server: server),
    ];
  }

  @override
  Future<String> fetchPicture(MetingSearchItem item, {int size = 300}) async {
    if (fail) throw StateError('offline');
    return 'https://example.invalid/album';
  }
}

void main() {
  testWidgets('checks expiry on home re-entry and foreground without playing', (
    tester,
  ) async {
    final fm = _Fm();
    final visible = ValueNotifier(true);
    addTearDown(visible.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [fmControllerProvider.overrideWith(() => fm)],
        child: MaterialApp(
          home: Scaffold(
            body: ValueListenableBuilder<bool>(
              valueListenable: visible,
              builder: (_, enabled, child) =>
                  TickerMode(enabled: enabled, child: child!),
              child: const FmCard(),
            ),
          ),
        ),
      ),
    );
    expect(fm.checks, 1);
    visible.value = false;
    await tester.pump();
    visible.value = true;
    await tester.pump();
    expect(fm.checks, 2);
    final observer =
        tester.state(find.byType(FmCard)) as WidgetsBindingObserver;
    observer.didChangeAppLifecycleState(AppLifecycleState.resumed);
    expect(fm.checks, 3);
    expect(fm.refreshRequested, isNull);
  });

  for (final source in ['album', 'cached', 'video']) {
    testWidgets('idle FM card displays $source artwork without playing', (
      tester,
    ) async {
      const track = PlayableItem(
        aid: 1,
        bvid: 'BV1',
        title: '歌手 - 歌名',
        author: 'UP',
        coverUrl: 'https://example.invalid/video',
      );
      final fm = _Fm(preview: track);
      final pictures = _Pictures()..fail = source == 'video';
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            fmControllerProvider.overrideWith(() => fm),
            favoriteEntryMetadataProvider(track.contentId).overrideWith(
              (ref) async => source == 'cached'
                  ? Metadata(
                      stableId: track.stableId,
                      albumArtUrl: 'https://example.invalid/cached',
                    )
                  : null,
            ),
            metadataLookupServiceProvider.overrideWithValue(
              MetadataLookupService(
                metingRepository: pictures,
                resolveServer: (_) => MetingServer.netease,
              ),
            ),
          ],
          child: const MaterialApp(home: Scaffold(body: FmCard())),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(ValueKey('https://example.invalid/$source')),
        findsOneWidget,
      );
      expect(pictures.searches, source == 'cached' ? 0 : 1);
      expect(fm.refreshRequested, isNull);
    });
  }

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
