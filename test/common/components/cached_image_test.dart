import 'package:bilimusic/common/components/cached_image.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
