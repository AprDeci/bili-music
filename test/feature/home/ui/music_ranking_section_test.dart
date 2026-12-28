import 'dart:async';

import 'package:bilimusic/core/theme/app_theme.dart';
import 'package:bilimusic/feature/home/domain/music_ranking_item.dart';
import 'package:bilimusic/feature/home/domain/chart_track.dart';
import 'package:bilimusic/feature/home/logic/netease_hot_chart.dart';
import 'package:bilimusic/feature/home/logic/chart_selection.dart';
import 'package:bilimusic/feature/home/logic/qq_hot_chart.dart';
import 'package:bilimusic/feature/home/logic/music_ranking_controller.dart';
import 'package:bilimusic/feature/home/ui/components/music_ranking_section.dart';
import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:bilimusic/feature/player/domain/player_state.dart';
import 'package:bilimusic/feature/player/logic/player_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Ranking extends MusicRankingController {
  @override
  List<MusicRankingItem> build() => List.generate(
    10,
    (i) => MusicRankingItem(
      aid: i + 1,
      bvid: 'BV$i',
      title: '歌曲$i',
      author: '作者$i',
      coverUrl: '',
      tagText: '标签',
      playCountText: '',
      durationText: '',
    ),
  );
}

class _Player extends PlayerController {
  String? label;
  int? selected;
  List<PlayableItem> queue = [];
  @override
  PlayerState build() => const PlayerState();
  @override
  Future<void> setQueue(
    List<PlayableItem> items, {
    int startIndex = 0,
    String? sourceLabel,
    bool autoplay = true,
  }) async {
    queue = items;
    label = sourceLabel;
    selected = startIndex;
  }
}

const _track = ChartTrack(
  id: 'qq1',
  title: '测试热歌',
  artist: '歌手',
  coverUrl: '',
  durationMs: 180000,
);

class _Matches extends ChartMatches {
  int requests = 0;
  Completer<void>? gate;
  @override
  Future<PlayableItem?> resolve(ChartTrack track) async {
    requests++;
    if (gate == null && requests == 1) return null;
    if (track.id == _track.id) await gate?.future;
    final item = PlayableItem(
      aid: 42,
      bvid: 'BV42',
      title: track.title,
      author: track.artist,
      coverUrl: '',
    );
    return item;
  }
}

void main() {
  testWidgets('switching charts reuses all lists until explicit refresh', (
    tester,
  ) async {
    int qq = 0, bili = 0, netease = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          qqHotChartProvider.overrideWith((ref) async {
            qq++;
            return [_track];
          }),
          neteaseHotChartProvider.overrideWith((ref) async {
            netease++;
            return [_track];
          }),
          musicRankingControllerProvider.overrideWith(() {
            bili++;
            return _Ranking();
          }),
        ],
        child: const MaterialApp(home: Scaffold(body: MusicRankingSection())),
      ),
    );
    await tester.pumpAndSettle();
    for (final source in [
      ChartSource.netease,
      ChartSource.bili,
      ChartSource.qq,
      ChartSource.bili,
      ChartSource.netease,
    ]) {
      await tester.tap(find.text(source.label));
      await tester.pumpAndSettle();
    }
    expect((qq, bili, netease), (1, 1, 1));
    final scope = ProviderScope.containerOf(
      tester.element(find.byType(MusicRankingSection)),
      listen: false,
    );
    await scope.read(chartSelectionProvider.notifier).refresh();
    await tester.pumpAndSettle();
    expect((qq, bili, netease), (1, 1, 2));
  });
  testWidgets('NetEase plays directly with its own source and match cache', (
    tester,
  ) async {
    final matches = _Matches()..gate = (Completer<void>()..complete());
    final player = _Player();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          qqHotChartProvider.overrideWith((ref) async => [_track]),
          neteaseHotChartProvider.overrideWith((ref) async => [_track]),
          chartMatchesProvider.overrideWith(() => matches),
          playerControllerProvider.overrideWith(() => player),
        ],
        child: const MaterialApp(home: Scaffold(body: MusicRankingSection())),
      ),
    );
    await tester.pumpAndSettle();
    for (final source in [
      ChartSource.qq,
      ChartSource.netease,
      ChartSource.qq,
    ]) {
      await tester.tap(find.text(source.label));
      await tester.pumpAndSettle();
      await tester.tap(find.text(_track.title));
      await tester.pumpAndSettle();
      expect(player.label, source.label);
    }
    expect(matches.requests, 2);
  }, variant: const TargetPlatformVariant({TargetPlatform.macOS}));
  testWidgets('repeated taps share a match and only the last song plays', (
    tester,
  ) async {
    final matches = _Matches()..gate = Completer<void>();
    const second = ChartTrack(
      id: 'qq2',
      title: '第二首',
      artist: '歌手',
      coverUrl: '',
      durationMs: 180000,
    );
    final player = _Player();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          qqHotChartProvider.overrideWith((ref) async => [_track, second]),
          chartMatchesProvider.overrideWith(() => matches),
          playerControllerProvider.overrideWith(() => player),
        ],
        child: const MaterialApp(home: Scaffold(body: MusicRankingSection())),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(_track.title));
    await tester.pump();
    await tester.tap(find.text(_track.title));
    expect(matches.requests, 1);
    expect(find.byType(AlertDialog), findsNothing);
    await tester.tap(find.text(second.title));
    await tester.pumpAndSettle();
    expect(player.queue.single.title, second.title);
    matches.gate!.complete();
    await tester.pumpAndSettle();
    expect(player.queue.single.title, second.title);
  }, variant: const TargetPlatformVariant({TargetPlatform.macOS}));
  testWidgets(
    'QQ chart matches directly, retries on tap and reuses a successful match',
    (tester) async {
      final matches = _Matches();
      final player = _Player();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            qqHotChartProvider.overrideWith((ref) async => [_track]),
            chartMatchesProvider.overrideWith(() => matches),
            playerControllerProvider.overrideWith(() => player),
          ],
          child: const MaterialApp(home: Scaffold(body: MusicRankingSection())),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> tap(String label) async {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }

      expect(matches.requests, 0);
      await tap(_track.title);
      expect(matches.requests, 1);
      expect(player.selected, isNull);
      expect(find.textContaining('未找到'), findsOneWidget);
      await tap(_track.title);
      expect(player.queue.single.bvid, 'BV42');
      await tap(_track.title);
      expect(matches.requests, 2);
      expect(find.text('使用匹配'), findsNothing);
    },
    variant: const TargetPlatformVariant({TargetPlatform.macOS}),
  );
  testWidgets(
    'narrow home pages three songs independently and plays the correct lower group item',
    (tester) async {
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final player = _Player();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            musicRankingControllerProvider.overrideWith(_Ranking.new),
            qqHotChartProvider.overrideWith((ref) async => [_track]),
            playerControllerProvider.overrideWith(() => player),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme('frostTeaWhite'),
            home: const Scaffold(
              body: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: MusicRankingSection(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(ChartSource.bili.label));
      await tester.pumpAndSettle();
      final firstCard = find.ancestor(
        of: find.text('歌曲0'),
        matching: find.byType(Card),
      );
      expect(tester.widget<Card>(firstCard).color, const Color(0xFFFAFAFA));
      expect(find.byType(PageView), findsNWidgets(2));
      expect(find.text('标签'), findsNothing);
      expect(find.text('作者2').hitTestable(), findsOneWidget);
      expect(find.text('歌曲3').hitTestable(), findsNothing);
      final lower = find.byType(PageView).last;
      final nextCard = find.ancestor(
        of: find.text('歌曲8'),
        matching: find.byType(InkWell),
      );
      expect(
        tester.getTopLeft(nextCard).dx,
        lessThan(tester.getTopRight(lower).dx),
      );
      await tester.drag(lower, const Offset(-215, 0));
      await tester.pumpAndSettle();
      expect(find.text('歌曲0').hitTestable(), findsOneWidget);
      await tester.tap(find.text('歌曲9'));
      await tester.pumpAndSettle();
      expect(player.selected, 9);
      expect(player.queue, hasLength(10));
    },
    variant: const TargetPlatformVariant(<TargetPlatform>{
      TargetPlatform.macOS,
    }),
  );
}
