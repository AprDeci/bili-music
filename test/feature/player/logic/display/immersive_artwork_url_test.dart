import 'package:bilimusic/feature/player/logic/display/immersive_artwork_url.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'requests a 1200 pixel NetEase cover without changing other options',
    () {
      const String original =
          'https://p3.music.126.net/id/123.jpg?param=300y300&other=1&other=2';
      final Uri upgraded = Uri.parse(resolveImmersiveArtworkUrl(original));

      expect(upgraded.host, 'p3.music.126.net');
      expect(upgraded.path, '/id/123.jpg');
      expect(upgraded.queryParametersAll, <String, List<String>>{
        'param': ['1200y1200'],
        'other': ['1', '2'],
      });
    },
  );

  test('requests an 800 pixel QQ Music cover without changing its ID', () {
    const String original =
        'https://y.gtimg.cn/music/photo_new/T002R300x300M000002Gbc9W0oOAS3.jpg?max_age=2592000';

    expect(
      resolveImmersiveArtworkUrl(original),
      'https://y.gtimg.cn/music/photo_new/T002R800x800M000002Gbc9W0oOAS3.jpg?max_age=2592000',
    );
  });

  test('leaves unknown URLs, originals and larger images untouched', () {
    for (final String url in <String>[
      '',
      'https://i0.hdslb.com/bfs/archive/cover.jpg',
      'https://example.com/cover.jpg?param=300y300',
      'https://p3.music.126.net/id/123.jpg',
      'https://p3.music.126.net/id/123.jpg?param=1500y1500',
      'https://y.gtimg.cn/music/photo_new/T002R1000x1000M000002Gbc9W0oOAS3.jpg',
    ]) {
      expect(resolveImmersiveArtworkUrl(url), url);
    }
  });
}
