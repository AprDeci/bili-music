import 'package:bilimusic/core/theme/app_theme.dart';
import 'package:bilimusic/feature/home/domain/music_ranking_item.dart';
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
  int? selected;
  @override
  PlayerState build() => const PlayerState();
  @override
  Future<void> setQueue(
    List<PlayableItem> items, {
    int startIndex = 0,
    String? sourceLabel,
    bool autoplay = true,
  }) async {
    expect(items.length, 10);
    selected = startIndex;
  }
}

void main() {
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
    },
    variant: const TargetPlatformVariant(<TargetPlatform>{
      TargetPlatform.macOS,
    }),
  );
}
