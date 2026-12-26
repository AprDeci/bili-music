import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:bilimusic/feature/player/domain/player_display_info.dart';
import 'package:bilimusic/feature/player/domain/player_share.dart';
import 'package:bilimusic/feature/player/ui/components/player_share_poster.dart';
import 'package:bilimusic/feature/player/ui/components/player_share_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';

void main() {
  const PlayableItem item = PlayableItem(
    aid: 17,
    bvid: 'BV123',
    title: '音乐合集',
    author: '作者',
    coverUrl: '',
    page: 3,
  );
  const Duration position = Duration(milliseconds: 206900);
  const PlayerDisplayInfo display = PlayerDisplayInfo(title: '第三首');
  test('分享保留分 P 和整秒，缺少 BV 时回退到 AV', () {
    expect(
      const PlayerShare(item, position, display).link.toString(),
      'https://www.bilibili.com/video/BV123?p=3&t=206',
    );
    expect(
      PlayerShare(
        item.copyWith(bvid: '', page: null),
        const Duration(seconds: -1),
        display,
      ).link.toString(),
      'https://www.bilibili.com/video/av17?p=1&t=0',
    );
  });

  test('系统分享在视频链接后附上标语和项目署名', () {
    expect(
      const PlayerShare(item, position, display).systemText,
      '第三首\nhttps://www.bilibili.com/video/BV123?p=3&t=206\n\n'
      '来自 BiliMusic · 把 B 站听成歌单\nGitHub: AprDeci/bili-music',
    );
  });

  for (final TargetPlatform platform in [
    TargetPlatform.android,
    TargetPlatform.windows,
  ]) {
    testWidgets('$platform 分享菜单隐藏进度，海报保留进度', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = platform == TargetPlatform.android
          ? const Size(320, 568)
          : const Size(960, 680);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () =>
                    showPlayerShareSheet(context, item, position, display),
                child: const Text('打开'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('打开'));
      await tester.pumpAndSettle();
      for (final String label in ['复制链接', '图片分享', '系统分享', '外部应用打开']) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.textContaining('03:26'), findsNothing);
      expect(find.byTooltip('关闭'), findsNothing);
      await tester.tap(find.text('图片分享'));
      await tester.pumpAndSettle();
      expect(find.text('第三首'), findsOneWidget);
      expect(find.text('把 B 站听成歌单'), findsOneWidget);
      expect(find.text('GitHub: AprDeci/bili-music'), findsOneWidget);
      expect(find.text('保存图片'), findsOneWidget);
      expect(
        tester
            .widget<PlayerSharePoster>(find.byType(PlayerSharePoster))
            .share
            .link
            .toString(),
        'https://www.bilibili.com/video/BV123?p=3&t=206',
      );
      expect(find.byType(QrImageView), findsOneWidget);
      await tester.tap(find.byTooltip('返回'));
      await tester.pumpAndSettle();
      expect(find.text('复制链接'), findsOneWidget);
    }, variant: TargetPlatformVariant.only(platform));
  }
}
