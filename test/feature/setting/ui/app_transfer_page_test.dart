import 'dart:convert';
import 'dart:typed_data';

import 'package:bilimusic/core/theme/app_theme.dart';
import 'package:bilimusic/core/theme/theme_catalog.dart';
import 'package:bilimusic/feature/setting/domain/webdav_config.dart';
import 'package:bilimusic/feature/setting/logic/app_transfer_controller.dart';
import 'package:bilimusic/feature/setting/logic/webdav_logic.dart';
import 'package:bilimusic/feature/setting/ui/app_transfer_page.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:flutter_test/flutter_test.dart';

const _json = '{"name":"收藏"}';

void main() {
  testWidgets('Frost Tea White settings have gray cards on a white page', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [webDavLogicProvider.overrideWithValue(_WebDav())],
        child: MaterialApp(
          theme: AppTheme.lightTheme(defaultThemeVariantId),
          home: const AppTransferPage(),
        ),
      ),
    );

    final Finder scaffold = find.byType(Scaffold);
    final ThemeData theme = Theme.of(tester.element(scaffold));
    final Scaffold page = tester.widget(scaffold);
    final Card card = tester.widget(find.byType(Card).first);
    final Color background =
        page.backgroundColor ?? theme.scaffoldBackgroundColor;
    final Color cardColor = card.color ?? theme.cardTheme.color!;

    expect(background, Colors.white);
    expect(cardColor, const Color(0xFFF6F6F6));
  });

  testWidgets('WebDAV chevron rotates when configuration expands', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [webDavLogicProvider.overrideWithValue(_WebDav())],
        child: const MaterialApp(home: AppTransferPage()),
      ),
    );

    final Finder header = find.text('WebDAV 配置');
    final Finder arrow = find.descendant(
      of: find.byType(ExpansionTile),
      matching: find.byType(AnimatedRotation),
    );
    await tester.ensureVisible(header);
    expect(tester.widget<AnimatedRotation>(arrow).turns, 0);
    expect(find.text('测试连接'), findsNothing);

    await tester.tap(header);
    await tester.pumpAndSettle();
    expect(tester.widget<AnimatedRotation>(arrow).turns, 0.5);
    expect(find.text('测试连接'), findsOneWidget);

    await tester.tap(header);
    await tester.pumpAndSettle();
    expect(tester.widget<AnimatedRotation>(arrow).turns, 0);
    expect(find.text('测试连接'), findsNothing);
  });

  testWidgets('local export sends backup bytes and handles picker outcomes', (
    tester,
  ) async {
    final originalPicker = FilePickerPlatform.instance;
    final picker = _SavePicker();
    FilePickerPlatform.instance = picker;
    addTearDown(() => FilePickerPlatform.instance = originalPicker);
    await tester.binding.setSurfaceSize(const Size(800, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appTransferControllerProvider.overrideWithValue(
            _TransferController(),
          ),
          webDavLogicProvider.overrideWithValue(_WebDav()),
        ],
        child: MaterialApp(
          builder: FlutterSmartDialog.init(),
          home: const AppTransferPage(),
        ),
      ),
    );

    final export = find.text('导出为 JSON');
    await tester.tap(export);
    await tester.pumpAndSettle();
    expect(picker.fileName, matches(r'^bilimusic-backup-\d{8}-\d{6}\.json$'));
    expect(picker.bytes, utf8.encode(_json));
    expect(picker.mimeType, 'application/json');
    expect(export, findsOneWidget);
    expect(find.textContaining('已导出到'), findsNothing);
    expect(find.textContaining('导出失败'), findsNothing);

    picker.destination = Uri.parse('content://backup/selected.json');
    await tester.tap(export);
    await tester.pumpAndSettle();
    expect(find.text('已导出到 content://backup/selected.json'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    picker.error = StateError('write failed');
    await tester.tap(export);
    await tester.pumpAndSettle();
    expect(find.textContaining('导出失败：'), findsOneWidget);
    expect(export, findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });
}

class _SavePicker extends FilePickerPlatform {
  Uri? destination;
  StateError? error;
  String? fileName;
  Uint8List? bytes;
  String? mimeType;

  @override
  Future<Uri?> saveFile({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    String? dialogTitle,
    String? initialDirectory,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileSaving,
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    this.fileName = fileName;
    this.bytes = bytes;
    this.mimeType = mimeType;
    if (error case final failure?) throw failure;
    return destination;
  }
}

class _TransferController implements AppTransferController {
  @override
  Future<String> buildExportJson() async => _json;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _WebDav implements WebDavLogic {
  @override
  WebDavConfig loadConfig() =>
      const WebDavConfig(baseUrl: '', username: '', password: '');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
