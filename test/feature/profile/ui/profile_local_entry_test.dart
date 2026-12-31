import 'package:bilimusic/core/bili/session/bili_session_controller.dart';
import 'package:bilimusic/feature/download/domain/downloaded_track.dart';
import 'package:bilimusic/feature/download/logic/download_controller.dart';
import 'package:bilimusic/feature/up/domain/favorite_up.dart';
import 'package:bilimusic/feature/up/logic/favorite_up_controller.dart';
import 'package:bilimusic/feature/favorites/domain/favorites_state.dart';
import 'package:bilimusic/feature/favorites/logic/favorites_controller.dart';
import 'package:bilimusic/feature/profile/ui/desktop_profile_sidebar.dart';
import 'package:bilimusic/feature/profile/ui/profile_page.dart';
import 'package:bilimusic/feature/recent/domain/recent_playback_entry.dart';
import 'package:bilimusic/feature/recent/logic/recent_playback_controller.dart';
import 'package:bilimusic/router/routers.dart' as app_routes;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:kubai_icons/duotone.dart';

void main() {
  final heart = find.byWidgetPredicate(
    (widget) =>
        widget is KubaiDuotoneIcon && widget.icon == KubaiDuotoneIcons.heart,
  );
  final history = find.byWidgetPredicate(
    (widget) =>
        widget is KubaiDuotoneIcon && widget.icon == KubaiDuotoneIcons.history,
  );
  final musicLibrary = find.byWidgetPredicate(
    (widget) =>
        widget is KubaiDuotoneIcon &&
        widget.icon == KubaiDuotoneIcons.musicLibrary,
  );

  testWidgets(
    '最近播放 is the second shortcut and opens history on narrow screens',
    (tester) async {
      await _pump(tester, desktop: false, width: 320);
      final centers = [
        '收藏',
        '最近播放',
        'UP主',
        '本地',
      ].map((label) => tester.getCenter(find.text(label))).toList();
      for (int i = 1; i < centers.length; i++) {
        expect(centers[i].dy, closeTo(centers.first.dy, 1));
        expect(centers[i].dx - centers[i - 1].dx, closeTo(73, 1));
      }
      expect(tester.getTopLeft(find.text('网络歌单')).dx, 16);
      await tester.tap(find.text('最近播放'));
      await tester.pumpAndSettle();
      expect(find.text('还没有最近播放'), findsOneWidget);
    },
  );

  testWidgets('mobile 本地 quick action opens the downloads page', (
    WidgetTester tester,
  ) async {
    await _pump(tester, desktop: false);
    expect(find.text('本地'), findsOneWidget);
    expect(tester.getSize(musicLibrary), const Size.square(26));
    expect(tester.getSize(history), const Size.square(26));
    expect(tester.getSize(heart), const Size.square(26));
    await tester.tap(find.text('本地'));
    await tester.pumpAndSettle();
    expect(find.text('还没有下载的歌曲'), findsOneWidget);
  });

  testWidgets('mobile 本地 quick action shows the downloaded track count', (
    WidgetTester tester,
  ) async {
    await _pump(tester, desktop: false, downloads: _tracks(2));
    final Finder card = find.ancestor(
      of: find.text('本地'),
      matching: find.byType(Column),
    );
    expect(
      find.descendant(of: card.first, matching: find.text('2')),
      findsOneWidget,
    );
  });

  testWidgets('desktop sidebar 本地 entry opens the downloads page', (
    WidgetTester tester,
  ) async {
    await _pump(tester, desktop: true);
    expect(find.text('本地·0'), findsOneWidget);
    expect(tester.getSize(musicLibrary), const Size.square(22));
    expect(tester.getSize(history), const Size.square(22));
    expect(tester.getSize(heart), const Size.square(22));
    await tester.tap(find.text('本地·0'));
    await tester.pumpAndSettle();
    expect(find.text('还没有下载的歌曲'), findsOneWidget);
  });
}

Future<void> _pump(
  WidgetTester tester, {
  required bool desktop,
  double width = 390,
  List<DownloadedTrack> downloads = const <DownloadedTrack>[],
}) async {
  tester.view.physicalSize = desktop ? const Size(1000, 800) : Size(width, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final GoRouter router = GoRouter(
    initialLocation: '/profile',
    routes: <RouteBase>[
      GoRoute(
        path: '/profile',
        builder: (BuildContext context, GoRouterState state) => desktop
            ? const Scaffold(
                body: Align(
                  alignment: Alignment.centerLeft,
                  child: DesktopProfileSidebar(currentLocation: '/profile'),
                ),
              )
            : const ProfilePage(),
        routes:
            (desktop ? app_routes.desktopTabs : app_routes.mobileTabs)
                    .singleWhere((tab) => tab['path'] == '/profile')['routes']
                as List<RouteBase>,
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        favoritesControllerProvider.overrideWith(_Favorites.new),
        downloadControllerProvider.overrideWith(() => _Downloads(downloads)),
        favoriteUpControllerProvider.overrideWithValue(const <FavoriteUp>[]),
        biliSessionControllerProvider.overrideWithValue(null),
        recentPlaybackControllerProvider.overrideWithValue(
          const <RecentPlaybackEntry>[],
        ),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}

List<DownloadedTrack> _tracks(int count) {
  return List<DownloadedTrack>.generate(
    count,
    (int index) => DownloadedTrack(
      contentId: 'content-$index',
      aid: index,
      bvid: 'BV$index',
      cid: index,
      page: 1,
      title: '歌曲 $index',
      author: '作者',
      coverUrl: '',
      filePath: '/tmp/$index.m4a',
      byteLength: 1024,
      downloadedAtMs: index,
    ),
    growable: false,
  );
}

class _Favorites extends FavoritesController {
  @override
  FavoritesState build() => const FavoritesState();

  @override
  Future<void> refreshRemoteCollections() async {}
}

class _Downloads extends DownloadController {
  _Downloads(this._tracks);

  final List<DownloadedTrack> _tracks;

  @override
  DownloadState build() => DownloadState(tracks: _tracks);
}
