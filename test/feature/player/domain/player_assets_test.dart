import 'package:bilimusic/feature/player/domain/player_assets.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final asset in PlayerAssets.values) {
    test('本地资源包可读取 ${asset.path}', () async {
      final data = await rootBundle.load(asset.path);
      expect(data.lengthInBytes, greaterThan(0));
    });
  }
}
