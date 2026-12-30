import 'package:bilimusic/common/icons/track_metadata_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('standalone icon inherits the theme and starts fully drawn', (
    tester,
  ) async {
    await tester.pumpWidget(
      const Center(
        child: IconTheme(
          data: IconThemeData(size: 28, color: Colors.blue),
          child: TrackMetadataIcon(),
        ),
      ),
    );
    final icon = find.byType(TrackMetadataIcon);
    expect(tester.getSize(icon), const Size.square(28));
    expect(
      icon,
      paints
        ..line(p2: const Offset(16, 7), color: Colors.blue)
        ..line(p2: const Offset(10, 12), color: Colors.blue),
    );
    expect(tester.hasRunningAnimations, isFalse);
  });
}
