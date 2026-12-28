import 'package:bilimusic/feature/player/domain/bili_subtitle.dart';
import 'package:bilimusic/feature/player/logic/lyrics/lyric_calibration.dart';
import 'package:flutter_test/flutter_test.dart';

BiliSubtitleLine _line(int start, String text) =>
    BiliSubtitleLine(startMs: start, endMs: start + 1000, text: text);

void main() {
  const chorus = '''
[00:10.00]蓝色纸船
[00:13.00]沿着河岸
[00:16.00]穿过小桥
[00:40.00]蓝色纸船
[00:43.00]沿着河岸
[00:46.00]穿过小桥
''';
  final first = [
    _line(12000, '蓝色，纸船'),
    _line(15100, '沿着河岸'),
    _line(17900, '穿过小桥'),
  ];

  test('repeated choruses reinforce the same offset', () {
    expect(
      calibratedLyricOffsetMs(chorus, [
        ...first,
        _line(42000, '蓝色纸船'),
        _line(45000, '沿着河岸'),
        _line(48000, '穿过小桥'),
      ]),
      -2000,
    );
  });

  test('one chorus with two equally likely placements is ambiguous', () {
    expect(calibratedLyricOffsetMs(chorus, first), isNull);
  });

  test(
    'matches shared starts across splits, merges and recognition errors',
    () {
      const lyrics = '''
[00:10.00]蓝色纸船驶向远方
[00:15.00]沿着河岸
[00:17.00]慢慢前行
[00:20.00]穿过小桥看见灯塔
''';
      expect(
        calibratedLyricOffsetMs(lyrics, [
          _line(9000, '蓝色'),
          _line(10200, '纸船驶向远方'),
          _line(14100, '沿着河岸慢慢前行'),
          _line(18900, '穿过小桥看见登塔'),
        ]),
        1000,
      );
    },
  );

  test('one repeated phrase alone cannot establish alignment', () {
    expect(
      calibratedLyricOffsetMs(
        '''
[00:10.00]蓝色纸船
[00:13.00]蓝色纸船
[00:16.00]蓝色纸船
''',
        [
          for (final ms in [9000, 12000, 15000]) _line(ms, '蓝色纸船'),
        ],
      ),
      isNull,
    );
  });

  test('an outlier cannot disambiguate a repeated phrase', () {
    expect(
      calibratedLyricOffsetMs(
        '''
[00:10.00]蓝色纸船
[00:13.00]蓝色纸船
[00:16.00]蓝色纸船
[00:20.00]沿着河岸
''',
        [
          for (final ms in [9000, 12000, 15000]) _line(ms, '蓝色纸船'),
          _line(17700, '沿着河岸'),
        ],
      ),
      isNull,
    );
  });
}
