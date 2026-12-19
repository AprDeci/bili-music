import 'dart:async';
import 'dart:ui' show AppExitResponse;

import 'package:bilimusic/common/util/platform_util.dart';
import 'package:bilimusic/core/bili/session/bili_session_controller.dart';
import 'package:bilimusic/core/hive/hive.dart';
import 'package:bilimusic/core/theme/desktop_chinese_font.dart';
import 'package:bilimusic/core/window/desktop_app_lifecycle.dart';
import 'package:bilimusic/core/window/desktop_hotkey_controller.dart';
import 'package:bilimusic/feature/download/logic/download_controller.dart';
import 'package:bilimusic/feature/favorites/logic/favorites_controller.dart';
import 'package:bilimusic/feature/player/logic/media_session/app_audio_handler.dart';
import 'package:bilimusic/feature/player/logic/lyrics/desktop_lyrics_controller.dart';
import 'package:bilimusic/feature/player/logic/player_controller.dart';
import 'package:bilimusic/feature/player/logic/playback/audio_cache_provider.dart';
import 'package:bilimusic/feature/player/logic/media_session/player_media_session_sync.dart';
import 'package:bilimusic/feature/player/logic/sleep_timer_controller.dart';
import 'package:bilimusic/feature/statistics/logic/statistics_tracker.dart';
import 'package:bilimusic/feature/up/logic/favorite_up_controller.dart';
import 'package:bilimusic/feature/updater/data/linux_update_service.dart';
import 'package:bilimusic/feature/favorites/logic/favorited_season_controller.dart';
import 'package:bilimusic/myApp.dart';
import 'package:device_preview/device_preview.dart';
import 'package:device_preview/presets.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:media_kit/media_kit.dart';

Future<DesktopAppLifecycle?> bootstrap(ProviderContainer container) async {
  MediaKit.ensureInitialized();
  await PlayerAudioService.initialize();
  if (PlatformUtil.isMobile) {
    await LiquidGlassWidgets.initialize();
  }
  await initHive();
  SmartDialog.config.attach = SmartConfigAttach(
    useAnimation: false,
    usePenetrate: false,
  );

  if (PlatformUtil.isDesktop) {
    return DesktopAppLifecycle.initialize(container);
  }
  return null;
}

void main() async {
  if (kDebugMode && const bool.fromEnvironment('DEVICE_PREVIEW')) {
    DevicePreview.enable();
    await DevicePreview.controller.applyPreset(DevicePresets.iPhone16);
  } else {
    WidgetsFlutterBinding.ensureInitialized();
  }
  await DesktopChineseFont.load();
  final ProviderContainer container = ProviderContainer();
  final DesktopAppLifecycle? desktopLifecycle = await bootstrap(container);
  // 如果桌面端 不用LiquidGlassWidgets.wrap
  if (PlatformUtil.isDesktop) {
    runApp(
      UncontrolledProviderScope(
        container: container,
        child: _AppBootstrap(
          desktopLifecycle: desktopLifecycle,
          child: const MyApp(),
        ),
      ),
    );
    return;
  }
  runApp(
    LiquidGlassWidgets.wrap(
      brightnessResolver: Theme.maybeBrightnessOf,
      theme: GlassThemeData.simple(quality: GlassQuality.premium),
      child: UncontrolledProviderScope(
        container: container,
        child: _AppBootstrap(
          desktopLifecycle: desktopLifecycle,
          child: const MyApp(),
        ),
      ),
    ),
  );
}

class _AppBootstrap extends ConsumerStatefulWidget {
  const _AppBootstrap({required this.child, this.desktopLifecycle});

  final Widget child;
  final DesktopAppLifecycle? desktopLifecycle;

  @override
  ConsumerState<_AppBootstrap> createState() => _AppBootstrapState();
}

class _AppBootstrapState extends ConsumerState<_AppBootstrap>
    with WidgetsBindingObserver {
  bool _didBootstrap = false;
  DesktopHotkeyController? _desktopHotkeyController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future<void>.microtask(() async {
      if (!mounted || _didBootstrap) {
        return;
      }
      _didBootstrap = true;
      unawaited(
        ref.read(playerAudioCacheRepositoryProvider).trim().catchError((
          Object error,
          StackTrace stackTrace,
        ) {
          FlutterError.reportError(
            FlutterErrorDetails(
              exception: error,
              stack: stackTrace,
              context: ErrorDescription('清理音频缓存'),
            ),
          );
        }),
      );
      await ref.read(favoritesControllerProvider.notifier).initialize();
      await ref.read(favoriteUpControllerProvider.notifier).initialize();
      await ref.read(favoritedSeasonControllerProvider.notifier).initialize();
      await ref.read(biliSessionControllerProvider.notifier).bootstrap();
      await ref.read(downloadControllerProvider.notifier).initialize();
      await ref
          .read(playerControllerProvider.notifier)
          .restoreFromPersistence();
      ref.read(statisticsTrackerProvider);
      final DesktopAppLifecycle? desktopLifecycle = widget.desktopLifecycle;
      if (desktopLifecycle != null) {
        final controller = DesktopHotkeyController(desktopLifecycle.window);
        _desktopHotkeyController = controller;
        await controller.attach(ref);
        desktopLifecycle.attachHotkeyController(controller);
      }
      if (PlatformUtil.isDesktopLyricsSupported) {
        ref.read(desktopLyricsControllerProvider);
      }
      if (PlatformUtil.isLinux) {
        await WidgetsBinding.instance.waitUntilFirstFrameRasterized;
        await confirmLinuxUpdate();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    final DesktopHotkeyController? desktopHotkeyController =
        _desktopHotkeyController;
    if (desktopHotkeyController != null) {
      unawaited(
        widget.desktopLifecycle?.detachHotkeyController(
              desktopHotkeyController,
            ) ??
            desktopHotkeyController.detach(),
      );
    }
    super.dispose();
  }

  // macos dock退出回调
  @override
  Future<AppExitResponse> didRequestAppExit() async {
    final DesktopAppLifecycle? lifecycle = widget.desktopLifecycle;
    if (lifecycle != null) {
      await lifecycle.shutdown().timeout(
        const Duration(seconds: 5),
        onTimeout: () {},
      );
    }
    return AppExitResponse.exit;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(ref.read(sleepTimerControllerProvider.notifier).expireIfDue());
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(playerMediaSessionSyncProvider);
    return widget.child;
  }
}
