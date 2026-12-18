import 'package:bilimusic/feature/updater/ui/debug_update_preview.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('测试更新使用真实弹窗，点稍后可以重复预览', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (BuildContext context) => Column(
                children: [
                  for (final fail in [false, true])
                    TextButton(
                      onPressed: () =>
                          showDebugUpdatePreview(context, failDownload: fail),
                      child: Text(fail ? '失败预览' : '预览'),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    for (final fail in [false, true]) {
      await tester.tap(find.text(fail ? '失败预览' : '预览'));
      await tester.pumpAndSettle();
      expect(find.text('测试：发现新版本'), findsOneWidget);
      expect(find.text('播放体验', findRichText: true), findsWidgets);
      expect(find.textContaining('## 播放体验', findRichText: true), findsNothing);
      expect(
        find.textContaining(fail ? '模拟下载失败' : '下载本地测试文件', findRichText: true),
        findsWidgets,
      );
      expect(find.text('下载更新'), findsOneWidget);
      await tester.tap(find.text('稍后'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
    }
  });
}
