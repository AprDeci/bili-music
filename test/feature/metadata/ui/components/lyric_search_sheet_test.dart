import 'dart:io';

import 'package:bilimusic/common/components/car/car_side_panel.dart';
import 'package:bilimusic/core/layout/app_layout.dart';
import 'package:bilimusic/feature/metadata/data/lyric_title_segmenter.dart';
import 'package:bilimusic/feature/metadata/domain/metadata_state.dart';
import 'package:bilimusic/feature/metadata/logic/metadata_controller.dart';
import 'package:bilimusic/feature/metadata/ui/components/lyric_search_sheet.dart';
import 'package:bilimusic/feature/meting/data/meting_repository.dart';
import 'package:bilimusic/feature/meting/domain/meting_search_item.dart';
import 'package:bilimusic/feature/meting/domain/meting_server.dart';
import 'package:bilimusic/feature/meting/domain/meting_source_preference.dart';
import 'package:bilimusic/feature/meting/logic/meting_source_preference_logic.dart';
import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:bilimusic/feature/player/domain/playback_chapter.dart';
import 'package:bilimusic/feature/player/domain/player_state.dart';
import 'package:bilimusic/feature/player/logic/player_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kubai_icons/line.dart';

import '../../../../support/line_icon_finder.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUpAll(() async {
    messenger.setMockMethodCallHandler(
      pathProvider,
      (_) async => Directory.systemTemp.path,
    );
    expect(await segmentLyricTitles(['周杰伦稻香《Mojito》 Mojito']), [
      '周杰伦',
      '稻香',
      'Mojito',
    ]);
  });

  tearDownAll(() => messenger.setMockMethodCallHandler(pathProvider, null));

  testWidgets('car opens lyric search in a full-height left side panel', (
    tester,
  ) async {
    final controller = await _openSearch(tester, AppLayout.car);

    expect(find.byType(CarSidePanel), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    final panel = tester.getRect(find.byType(CarSidePanel));
    expect(panel.left, closeTo(24, 0.01));
    expect(panel.top, closeTo(24, 0.01));
    expect(panel.bottom, closeTo(776, 0.01));
    expect(panel.center.dx, lessThan(600));
    expect(tester.getSize(find.byType(ListView)).height, greaterThan(420));
    expect(controller.searches, [('测试歌曲', MetingServer.netease)]);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'car keyboard leaves results scrollable and selection applies then closes',
    (tester) async {
      var appliedCount = 0;
      final controller = await _openSearch(
        tester,
        AppLayout.car,
        onApplied: () => appliedCount++,
      );
      final list = find.byType(ListView);
      final initialHeight = tester.getSize(list).height;

      await tester.showKeyboard(find.byType(TextField).first);
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();

      expect(tester.getSize(list).height, closeTo(initialHeight - 280, 0.01));
      expect(tester.getRect(list).bottom, lessThanOrEqualTo(800 - 280));
      expect(tester.takeException(), isNull);

      final scrollable = find.descendant(
        of: list,
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.text('搜索结果 29'),
        200,
        scrollable: scrollable,
      );
      expect(
        tester.state<ScrollableState>(scrollable).position.pixels,
        greaterThan(0),
      );
      await tester.tap(find.text('搜索结果 29'));
      await tester.pumpAndSettle();

      expect(controller.applied?.id, '29');
      expect(appliedCount, 1);
      expect(find.byType(CarSidePanel), findsNothing);
      expect(find.byType(ListView), findsNothing);
      expect(find.text('打开歌词搜索'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('narrow search bar keeps the platform and search button inline', (
    tester,
  ) async {
    final controller = await _openSearch(tester, AppLayout.mobile);
    tester.view.physicalSize = const Size(355, 900);
    await tester.pumpAndSettle();

    final platform = find.byTooltip('选择平台：网易云音乐');
    final keyword = find.byType(TextField);
    expect(
      tester.getRect(platform).right,
      lessThan(tester.getRect(keyword).left),
    );
    final search = find.widgetWithText(TextButton, '搜索');
    expect(
      tester.getRect(keyword).right,
      lessThan(tester.getRect(search).left),
    );
    expect(
      tester.getCenter(search).dy,
      closeTo(tester.getCenter(keyword).dy, 1),
    );
    expect(find.text('搜索结果 (30)'), findsOneWidget);
    expect(
      find.descendant(
        of: platform,
        matching: find.image(const AssetImage('assets/icons/png/netease.png')),
      ),
      findsOneWidget,
    );

    await tester.tap(platform);
    await tester.pumpAndSettle();
    for (final (label, asset) in [
      ('网易云音乐', 'netease'),
      ('酷狗音乐', 'kugou'),
      ('QQ音乐', 'qqmusic'),
    ]) {
      expect(
        find.descendant(
          of: find.widgetWithText(PopupMenuItem<MetingServer>, label),
          matching: find.image(AssetImage('assets/icons/png/$asset.png')),
        ),
        findsOneWidget,
      );
    }
    await tester.tap(find.text('QQ音乐'));
    await tester.pumpAndSettle();
    expect(controller.searches.last, ('测试歌曲', MetingServer.tencent));
    expect(
      find.descendant(
        of: find.byTooltip('选择平台：QQ音乐'),
        matching: find.image(const AssetImage('assets/icons/png/qqmusic.png')),
      ),
      findsOneWidget,
    );

    await tester.enterText(keyword, ' 新关键词 ');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(controller.searches.last, ('新关键词', MetingServer.tencent));

    await tester.enterText(keyword, ' 按钮关键词 ');
    await tester.pump();
    await tester.tap(search);
    await tester.pumpAndSettle();
    expect(controller.searches.last, ('按钮关键词', MetingServer.tencent));

    final int searchCount = controller.searches.length;
    await tester.tap(find.byTooltip('清空关键词'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(keyword).controller?.text, isEmpty);
    expect(find.byTooltip('清空关键词'), findsNothing);
    expect(tester.widget<TextButton>(search).onPressed, isNull);
    expect(controller.searches, hasLength(searchCount));
    expect(tester.takeException(), isNull);
  });

  testWidgets('title chips toggle their own text without searching', (
    tester,
  ) async {
    final controller = await _openSearch(
      tester,
      AppLayout.mobile,
      videoTitle: '周杰伦稻香《Mojito》 Mojito',
    );
    await tester.pump();
    final keyword = find.byType(TextField);
    final chinese = find.widgetWithText(FilterChip, '稻香');
    final english = find.widgetWithText(FilterChip, 'Mojito');
    final input = tester.widget<TextField>(keyword).controller!;
    bool selected(Finder chip) => tester.widget<FilterChip>(chip).selected;
    Future<void> toggle(Finder chip) async {
      await tester.tap(chip);
      await tester.pumpAndSettle();
    }

    expect(chinese, findsOneWidget);
    expect(english, findsOneWidget);
    expect(find.widgetWithText(FilterChip, '《'), findsNothing);
    expect(findLineIcon(KubaiLineIcons.plus), findsNothing);

    await tester.enterText(keyword, '稻香');
    expect(selected(chinese), isFalse);
    await toggle(chinese);
    await toggle(english);
    expect(input.text, '稻香稻香Mojito');
    expect(selected(chinese), isTrue);
    expect(selected(english), isTrue);

    await tester.enterText(keyword, '周杰伦稻香稻香Mojito');
    await toggle(chinese);
    expect(input.text, '周杰伦稻香Mojito');
    expect(selected(chinese), isFalse);
    expect(selected(english), isTrue);
    expect(input.selection, TextSelection.collapsed(offset: input.text.length));

    await tester.enterText(keyword, '周杰伦稻香Mojit');
    await tester.pump();
    expect(selected(english), isFalse);
    await toggle(chinese);
    await toggle(find.byTooltip('清空关键词'));
    expect(input.text, isEmpty);
    expect(selected(chinese), isFalse);
    expect(controller.searches, [('测试歌曲', MetingServer.netease)]);
  });

  testWidgets('segments the current chapter, first part and video in order', (
    tester,
  ) async {
    const item = PlayableItem(
      aid: 1,
      bvid: 'BV1',
      cid: 1,
      page: 1,
      pageTitle: 'Part Shared',
      title: 'Video Shared',
      author: '',
      coverUrl: '',
    );
    final controller = await _openSearch(
      tester,
      AppLayout.mobile,
      playerState: PlayerState(
        currentItem: item,
        availableParts: [item, item.copyWith(cid: 2, page: 2)],
        position: const Duration(seconds: 20),
        chapters: const [
          PlaybackChapter(start: Duration.zero, title: 'Intro'),
          PlaybackChapter(
            start: Duration(seconds: 10),
            title: 'Chapter Shared',
          ),
        ],
      ),
    );

    final labels = tester
        .widgetList<FilterChip>(find.byType(FilterChip))
        .map((chip) => (chip.label as Text).data);
    expect(labels, ['Chapter', 'Shared', 'Part', 'Video']);
    expect(controller.searches, [('测试歌曲', MetingServer.netease)]);
  });

  for (final layout in [AppLayout.mobile, AppLayout.desktop]) {
    testWidgets('${layout.name} keeps lyric search in a bottom sheet', (
      tester,
    ) async {
      await _openSearch(tester, layout);

      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.byType(CarSidePanel), findsNothing);
      final sheet = tester.getRect(find.byType(BottomSheet));
      final screenSize = tester.view.physicalSize;
      expect(sheet.bottom, closeTo(screenSize.height, 0.01));
      expect(sheet.top, greaterThan(0));
      expect(sheet.height, closeTo(452, 0.01));
      expect(find.text('搜索结果 0'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}

Future<_MetadataController> _openSearch(
  WidgetTester tester,
  AppLayout layout, {
  String videoTitle = '周杰伦稻香现场版',
  PlayerState playerState = const PlayerState(),
  VoidCallback? onApplied,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = layout == AppLayout.mobile
      ? const Size(420, 900)
      : const Size(1200, 800);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  final controller = _MetadataController();
  final PlayableItem item =
      playerState.currentItem ??
      PlayableItem(
        aid: 1,
        bvid: 'BV1',
        title: videoTitle,
        author: '',
        coverUrl: '',
      );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        metadataControllerProvider.overrideWith(() => controller),
        playerControllerProvider.overrideWith(() => _Player(playerState)),
        metingSourcePreferenceLogicProvider.overrideWithValue(
          const MetingSourcePreference(),
        ),
        metingRepositoryProvider.overrideWithValue(const _MetingRepository()),
      ],
      child: MaterialApp(
        home: AppLayoutScope(
          layout: layout,
          child: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showManualLyricSearchSheet(
                  context: context,
                  initialKeyword: '测试歌曲',
                  item: item,
                  onApplied: onApplied,
                ),
                child: const Text('打开歌词搜索'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('打开歌词搜索'));
  await tester.pumpAndSettle();
  return controller;
}

class _Player extends PlayerController {
  _Player(this.initialState);

  final PlayerState initialState;

  @override
  PlayerState build() => initialState;
}

class _MetadataController extends MetadataController {
  final searches = <(String, MetingServer?)>[];
  MetingSearchItem? applied;

  @override
  MetadataState build() => const MetadataState();

  @override
  Future<void> searchManual(String keyword, {MetingServer? server}) async {
    searches.add((keyword, server));
    state = state.copyWith(
      searchKeyword: keyword,
      searchResults: List.generate(
        30,
        (index) => MetingSearchItem(
          id: '$index',
          title: '搜索结果 $index',
          author: '歌手 $index',
          server: server ?? MetingServer.netease,
        ),
      ),
    );
  }

  @override
  Future<void> applyManualResult(MetingSearchItem item) async {
    applied = item;
  }
}

class _MetingRepository extends MetingRepository {
  const _MetingRepository();

  @override
  Future<String> fetchPicture(MetingSearchItem item, {int size = 300}) async =>
      '';
}
