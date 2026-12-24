import 'package:bilimusic/feature/up/ui/up_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('UP tabs only reserve the status bar when reaching the top', (
    tester,
  ) async {
    final scroll = ScrollController();
    final tabs = TabController(length: 2, vsync: tester);
    addTearDown(scroll.dispose);
    addTearDown(tabs.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MediaQuery(
            data: const MediaQueryData(padding: EdgeInsets.only(top: 48)),
            child: NestedScrollView(
              controller: scroll,
              headerSliverBuilder: (context, _) => [
                const SliverToBoxAdapter(child: SizedBox(height: 400)),
                UpPinnedTabs(controller: tabs),
              ],
              body: ListView(children: const [SizedBox(height: 1200)]),
            ),
          ),
        ),
      ),
    );

    double tabTop() => tester.getTopLeft(find.byType(TabBar)).dy;
    expect(tabTop(), 400);
    scroll.jumpTo(300);
    await tester.pumpAndSettle();
    expect(tabTop(), 100);
    scroll.jumpTo(380);
    await tester.pumpAndSettle();
    expect(tabTop(), 48);
    scroll.jumpTo(400);
    await tester.pumpAndSettle();
    expect(tabTop(), 48);
    scroll.jumpTo(0);
    await tester.pumpAndSettle();
    expect(tabTop(), 400);
  });
}
