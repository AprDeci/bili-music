import 'package:bilimusic/feature/fm/logic/fm_controller.dart';
import 'package:bilimusic/feature/player/ui/mobile/portrait/player_shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kubai_icons/line.dart';

import '../../../support/line_icon_finder.dart';

class _Fm extends FmController {
  int dislikes = 0;

  @override
  FmState build() => (
    track: null,
    active: false,
    playing: false,
    busy: false,
    hasSession: false,
    boosted: false,
    diagnostics: '',
  );

  void activate({bool busy = false}) {
    state = (
      track: null,
      active: true,
      playing: true,
      busy: busy,
      hasSession: true,
      boosted: false,
      diagnostics: '',
    );
  }

  @override
  Future<void> dislike() async {
    dislikes++;
  }
}

void main() {
  testWidgets('FM dislike sits beside like and never toggles favorites', (
    tester,
  ) async {
    final fm = _Fm();
    int likes = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [fmControllerProvider.overrideWith(() => fm)],
        child: MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 280,
              child: PlayerTrackHeader(
                title: '一首很长很长的歌名',
                subtitle: '歌手',
                isFavoriteEnabled: true,
                isFavorite: false,
                onFavoriteToggle: () => likes++,
              ),
            ),
          ),
        ),
      ),
    );
    final dislike = findLineIcon(KubaiLineIcons.thumbsDown);
    final like = find.byTooltip('我喜欢');
    expect(dislike, findsNothing);
    fm.activate();
    await tester.pumpAndSettle();
    expect(find.byTooltip('不喜欢'), findsOneWidget);
    expect(tester.getCenter(dislike).dy, tester.getCenter(like).dy);
    await tester.tap(dislike);
    expect(fm.dislikes, 1);
    expect(likes, 0);
    fm.activate(busy: true);
    await tester.pumpAndSettle();
    await tester.tap(dislike);
    expect(fm.dislikes, 1);
    await tester.tap(like);
    expect(likes, 1);
  });
}
