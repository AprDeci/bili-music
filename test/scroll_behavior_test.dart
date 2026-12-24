import 'package:bilimusic/myApp.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('trackpad gestures scroll lists on macOS', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.macOS),
        scrollBehavior: MyBehavior(),
        home: ListView.builder(
          controller: controller,
          itemCount: 100,
          itemBuilder: (_, _) => const SizedBox(height: 50),
        ),
      ),
    );

    await tester.trackpadFling(
      find.byType(ListView),
      const Offset(0, -200),
      800,
    );
    await tester.pumpAndSettle();

    expect(controller.offset, greaterThan(0));
  });
}
