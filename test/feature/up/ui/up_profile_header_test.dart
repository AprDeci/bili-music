import 'package:bilimusic/common/components/cached_image.dart';
import 'package:bilimusic/common/components/user_avatar.dart';
import 'package:bilimusic/feature/up/domain/favorite_up.dart';
import 'package:bilimusic/feature/up/domain/up_profile.dart';
import 'package:bilimusic/feature/up/logic/favorite_up_controller.dart';
import 'package:bilimusic/feature/up/ui/components/desktop_up_profile_header.dart';
import 'package:bilimusic/feature/up/ui/components/up_profile_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kubai_icons/line.dart';

import '../../../support/line_icon_finder.dart';

void main() {
  const profile = UpProfile(
    mid: 42,
    name: '测试 UP 主',
    avatarUrl: '',
    followerCount: 123,
  );

  for (final bool desktop in <bool>[false, true]) {
    testWidgets('shows ${desktop ? 'labeled' : 'icon-only'} play action', (
      tester,
    ) async {
      int playCount = 0;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            favoriteUpControllerProvider.overrideWith(_FavoriteUps.new),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: desktop ? 800 : 320,
                  child: desktop
                      ? DesktopUpProfileHeader(
                          profile: profile,
                          isPreparing: false,
                          onPlayAll: () => playCount++,
                        )
                      : UpProfileHeader(
                          profile: profile,
                          isPreparing: false,
                          onPlayAll: () => playCount++,
                        ),
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('测试 UP 主'), findsOneWidget);
      expect(find.text('播放全部'), desktop ? findsOneWidget : findsNothing);
      expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
      expect(find.text('收藏UP主'), findsNothing);
      if (desktop) {
        final Rect avatar = tester.getRect(find.byType(UserAvatar));
        expect(
          avatar.right,
          lessThan(tester.getRect(find.text(profile.name)).left),
        );
        expect(
          tester.getSize(find.byType(DesktopUpProfileHeader)).height,
          lessThanOrEqualTo(110),
        );
      } else {
        expect(find.byType(CommonCachedImage), findsOneWidget);
      }
      await tester.tap(desktop ? find.text('播放全部') : find.byTooltip('播放全部'));
      expect(playCount, 1);

      await tester.tap(find.byTooltip('收藏UP主'));
      await tester.pump();
      expect(find.byTooltip('取消收藏'), findsOneWidget);
      expect(
        findLineIcon(KubaiLineIcons.heart, variant: KubaiLineVariant.fill),
        findsOneWidget,
      );
    });
  }

  testWidgets('disables playback while preparing the queue', (tester) async {
    int playCount = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: UpProfileHeader(
            profile: null,
            isPreparing: true,
            onPlayAll: () => playCount++,
          ),
        ),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.byTooltip('播放全部'));
    expect(playCount, 0);
  });
}

class _FavoriteUps extends FavoriteUpController {
  @override
  List<FavoriteUp> build() => <FavoriteUp>[];

  @override
  Future<bool> toggle(UpProfile profile) async {
    state = <FavoriteUp>[FavoriteUp.fromProfile(profile)];
    return true;
  }
}
