import 'package:bilimusic/common/components/cached_image.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final (platform, ratio, expectedHeight) in [
    (TargetPlatform.macOS, 1.0, 48),
    (TargetPlatform.macOS, 2.0, 88),
    (TargetPlatform.android, 1.0, 96),
  ]) {
    testWidgets('sizes small thumbnails at ${ratio}x', (tester) async {
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(devicePixelRatio: ratio),
          child: const Directionality(
            textDirection: TextDirection.ltr,
            child: CommonCachedImage(
              imageUrl: 'https://example.invalid/cover.jpg',
              width: 44,
              height: 44,
              thumbnailHeight: 44,
            ),
          ),
        ),
      );

      final image = tester.widget<CachedNetworkImage>(
        find.byType(CachedNetworkImage),
      );
      expect(image.memCacheHeight, expectedHeight);
      expect(image.memCacheWidth, isNull);
      expect(image.maxHeightDiskCache, 240);
      expect(image.maxWidthDiskCache, 240);
    }, variant: TargetPlatformVariant.only(platform));
  }

  testWidgets(
    'sizes thumbnail decoding without stretching or resizing disk cache',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(devicePixelRatio: 2),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: SizedBox.square(
                dimension: 108,
                child: CommonCachedImage(
                  imageUrl: 'https://example.invalid/cover.jpg',
                  thumbnailHeight: 108,
                ),
              ),
            ),
          ),
        ),
      );

      final CachedNetworkImage image = tester.widget<CachedNetworkImage>(
        find.byType(CachedNetworkImage),
      );
      expect(image.memCacheHeight, 216);
      expect(image.memCacheWidth, isNull);
      expect(image.maxHeightDiskCache, isNull);
      expect(image.maxWidthDiskCache, isNull);
      expect(
        tester.getSize(find.byType(CachedNetworkImage)),
        const Size.square(108),
      );
    },
  );
}
