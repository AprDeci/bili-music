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
              builder: (BuildContext context) => TextButton(
                onPressed: () =>
                    showDebugUpdatePreview(context, failDownload: false),
                child: const Text('预览'),
              ),
            ),
          ),
        ),
      ),
    );

    for (int i = 0; i < 2; i++) {
      await tester.tap(find.text('预览'));
      await tester.pumpAndSettle();
      expect(find.text('测试：发现新版本'), findsOneWidget);
      expect(find.text('下载更新'), findsOneWidget);
      await tester.tap(find.text('稍后'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
    }
  });
}
