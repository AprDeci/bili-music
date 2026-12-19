import 'dart:io';

import 'package:bilimusic/core/theme/app_theme.dart';
import 'package:bilimusic/core/theme/desktop_chinese_font.dart';
import 'package:bilimusic/core/theme/theme_catalog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Windows light and dark themes prefer bundled MiSans', () {
    for (final theme in [
      AppTheme.lightTheme(defaultThemeVariantId),
      AppTheme.darkTheme(defaultThemeVariantId),
    ]) {
      final body = theme.textTheme.bodyMedium!;
      expect(body.fontFamily, DesktopChineseFont.fontFamily);
      expect(body.fontFamilyFallback, [
        'Segoe UI Variable',
        'Segoe UI',
        'Microsoft YaHei UI',
        'Microsoft YaHei',
        'Segoe UI Emoji',
      ]);
    }
  }, skip: !Platform.isWindows);
}
