import 'dart:typed_data';

import 'package:bilimusic/feature/player/logic/display/vinyl_color.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Color? sample(int Function(int x, int y) pixel) {
    final bytes = ByteData(32 * 32 * 4);
    for (var i = 0; i < 32 * 32; i++) {
      bytes.setUint32(i * 4, pixel(i % 32, i ~/ 32));
    }
    return sampleVinylColor(bytes, 32, 32);
  }

  test(
    'vinyl favors pale cyan over white lettering and a vivid orange detail',
    () {
      expect(
        sample((x, y) {
          if (y < 7) return 0xffffffff;
          if (x < 12 && y > 23) return 0xff5500ff;
          return 0x94c6caff;
        }),
        const Color(0xff94c6ca),
      );
    },
  );

  test('vinyl ignores corners and neutral artwork', () {
    expect(
      sample((x, y) {
        if (x < 4 && y < 4) return 0xff0000ff;
        return x < 16 ? 0x808080ff : 0xffffffff;
      }),
      isNull,
    );
  });
}
