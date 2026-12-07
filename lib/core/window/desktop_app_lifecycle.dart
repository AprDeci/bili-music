import 'dart:async';
import 'dart:ffi' show Pointer, Void;

import 'package:bilimusic/common/util/platform_util.dart';
import 'package:bilimusic/core/hive/hive_keys.dart';
import 'package:bilimusic/core/window/desktop_hotkey_controller.dart';
import 'package:bilimusic/core/window/desktop_tray_controller.dart';
import 'package:bilimusic/core/window/desktop_window_state_controller.dart';
import 'package:bilimusic/core/window/desktop_window_state_store.dart';
import 'package:bilimusic/feature/player/logic/player_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce/hive.dart';
import 'package:nativeapi/nativeapi.dart'
    show Application, Display, DisplayManager;
import 'package:window_manager/window_manager.dart';

class DesktopAppLifecycle {
  DesktopAppLifecycle._(this._container, this.window);

  static DesktopAppLifecycle? _current;

  /// 当前桌面生命周期实例；应用内更新等场景需要借它做真正的退出。
  static DesktopAppLifecycle? get current => _current;

  final ProviderContainer _container;
  final Window window;
  late final DesktopTrayController _trayController;
  DesktopWindowStateController? _windowStateController;
  DesktopHotkeyController? _hotkeyController;
  Future<void>? _shutdown;

  static Future<DesktopAppLifecycle> initialize(
    ProviderContainer container,
  ) async {
    final Window window = await _resolveWindow();
    final DesktopAppLifecycle lifecycle = DesktopAppLifecycle._(
      container,
      window,
    );
    lifecycle._attachTray();
    lifecycle._attachWindowState();
    _current = lifecycle;
    return lifecycle;
  }

  static Future<Window> _resolveWindow() async {
    final Window? window;
    if (PlatformUtil.isWindows) {
      const MethodChannel channel = MethodChannel('bilimusic/desktop_window');
      final int? handle = await channel.invokeMethod<int>('getHandle');
      window = handle == null || handle == 0
          ? null
          : Window.createWithNativeWindow(Pointer<Void>.fromAddress(handle));
      Application.instance.setPrimaryWindow(window);
    } else {
      window = WindowManager.instance.getCurrent();
    }
    return window ??
        (throw StateError('Unable to resolve the main desktop window'));
  }

  /// 走托盘那条完整的退出路径（关播放器、存窗口状态、销毁托盘与窗口）。
  Future<void> requestExit() => _trayController.requestExit();

  Future<void> hideWindow() async {
    final Future<void>? saved = _windowStateController?.saveNow();
    window.hide();
    await saved;
  }

  void attachHotkeyController(DesktopHotkeyController controller) {
    _hotkeyController = controller;
  }

  Future<void> detachHotkeyController(
    DesktopHotkeyController controller,
  ) async {
    if (!identical(_hotkeyController, controller)) {
      return;
    }
    _hotkeyController = null;
    await controller.detach();
  }

  Future<void> shutdown() => _shutdown ??= _shutdownApp();

  Future<void> _shutdownApp() async {
    await _tryShutdownPlayer();
    await _tryDetachHotkeys();
    await _trySaveAndDetachWindowState();
    _tryDisposeProviders();
    await _tryCloseHive();
  }

  void _attachTray() {
    _trayController = DesktopTrayController(
      window,
      onCloseRequested: hideWindow,
      onExitRequested: shutdown,
    );
    _trayController.attach();
  }

  void _attachWindowState() {
    final DesktopWindowStateStore store = DesktopWindowStateStore(
      Hive.box<String>(HiveBoxNames.prefs),
    );
    final DesktopWindowState? savedState = store.read();
    final Size size = savedState?.size ?? defaultDesktopWindowSize;
    final Offset position = savedState?.position ?? _centeredPosition(size);

    window
      ..titleBarStyle = TitleBarStyle.hidden
      ..isWindowControlButtonsVisible = true;
    if (window.isFullScreen) window.isFullScreen = false;
    if (window.isMaximized) window.unmaximize();
    if (window.isMinimized) window.restore();
    window
      ..setSize(size.toNative(), false)
      ..minimumSize = defaultDesktopWindowSize.toNative()
      ..position = position.toNative()
      ..backgroundColor = Colors.transparent.toNative()
      ..isVisibleInTaskbar = true;

    if (!PlatformUtil.isMacOS && savedState?.isMaximized == true) {
      window.maximize();
    }
    _windowStateController = DesktopWindowStateController(
      window,
      store,
      savedState ??
          DesktopWindowState(
            position: position,
            size: size,
            isMaximized: false,
          ),
    )..attach();
    unawaited(
      WidgetsBinding.instance.waitUntilFirstFrameRasterized.then((_) {
        if (_shutdown != null) return;
        if (PlatformUtil.isMacOS || !window.isVisible) window.show();
        if (savedState?.isMaximized == true && !window.isMaximized) {
          window.maximize();
        }
        window.focus();
      }),
    );
  }

  Offset _centeredPosition(Size size) {
    final DisplayManager manager = DisplayManager.instance;
    final Offset cursor = manager.getCursorPosition().toOffset();
    final Display? display =
        manager.getAll().where((Display display) {
          return (display.position.toOffset() & display.size.toSize()).contains(
            cursor,
          );
        }).firstOrNull ??
        manager.getPrimary();
    final Rect? workArea = display?.workArea.toRect();
    return workArea == null
        ? Offset.zero
        : workArea.center - Offset(size.width / 2, size.height / 2);
  }

  Future<void> _tryShutdownPlayer() async {
    try {
      await _container.read(playerControllerProvider.notifier).shutdown();
    } on Object {
      // Continue shutting down even if the player fails to release cleanly.
    }
  }

  Future<void> _tryDetachHotkeys() async {
    try {
      await _hotkeyController?.detach();
    } on Object {
      // Ignore hotkey cleanup failures.
    }
    _hotkeyController = null;
  }

  Future<void> _trySaveAndDetachWindowState() async {
    final DesktopWindowStateController? controller = _windowStateController;
    _windowStateController = null;
    try {
      controller?.detach();
      await controller?.saveNow();
    } on Object {
      // Ignore window-state cleanup failures.
    }
  }

  void _tryDisposeProviders() {
    try {
      _container.dispose();
    } on Object {
      // Ignore provider disposal failures.
    }
  }

  Future<void> _tryCloseHive() async {
    try {
      await Hive.close();
    } on Object {
      // Ignore Hive cleanup failures during process shutdown.
    }
  }
}
