import 'dart:async';
import 'dart:ui' show AppExitType, Size;

import 'package:bilimusic/common/util/platform_util.dart';
import 'package:flutter/services.dart';
import 'package:nativeapi/nativeapi.dart' show Application;
import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';

class DesktopTrayController {
  DesktopTrayController(
    this._window, {
    required this.onCloseRequested,
    required this.onExitRequested,
  });

  final Window _window;
  final Future<void> Function() onCloseRequested;
  final Future<void> Function() onExitRequested;

  late final TrayIcon _trayIcon;
  late final ListenerId _windowListener;
  Future<void>? _exit;

  void attach() {
    final String iconPath = PlatformUtil.isWindows
        ? 'assets/icons/tray_icon.ico'
        : PlatformUtil.isMacOS
        ? 'assets/icons/tray_icon_macos.png'
        : 'assets/icons/tray_icon.png';
    final Image icon =
        ImageAsset.fromAsset(iconPath) ??
        (throw StateError('Unable to load tray icon: $iconPath'));
    _trayIcon = TrayIcon.create()!;
    _trayIcon
      ..isIconTemplate = PlatformUtil.isMacOS
      ..iconSize = const Size.square(18).toNative()
      ..iconPosition = TrayIconPosition.left
      ..icon = icon;
    if (!PlatformUtil.isLinux) {
      _trayIcon.setTooltip('BiliMusic');
    }

    final Menu menu = Menu.create()!;
    _addMenuItem(menu, '显示窗口', _showWindow);
    menu.addSeparator();
    _addMenuItem(menu, '退出', () => unawaited(requestExit()));
    _trayIcon
      ..setContextMenu(menu)
      ..setContextMenuTrigger(ContextMenuTrigger.rightClicked)
      ..addListener((TrayIconEvent event) {
        if (event is TrayIconClickedEvent) _showWindow();
      })
      ..setVisible(true);

    _windowListener = _window.addListener((WindowEvent event) {
      if (event is WindowCloseRequestedEvent && event.request.cancel()) {
        if (_exit == null) unawaited(onCloseRequested());
      }
    });
  }

  void _addMenuItem(Menu menu, String label, void Function() onClick) {
    final MenuItem item = MenuItem.createWithLabelAndType(
      label,
      MenuItemType.normal,
    )!;
    item.addListener((MenuEvent event) {
      if (event is MenuItemClickedEvent) onClick();
    });
    menu.addItem(item);
  }

  void _showWindow() {
    if (_exit != null) return;
    if (_window.isMinimized) _window.restore();
    _window.show();
    _window.focus();
  }

  Future<void> requestExit() => _exit ??= _exitApp();

  Future<void> _exitApp() async {
    _window.hide();
    await onExitRequested();
    _window.removeListener(_windowListener);
    _trayIcon.dispose();
    if (PlatformUtil.isMacOS) {
      await ServicesBinding.instance.exitApplication(AppExitType.required);
    } else if (!Window.isCloseSupported() || !_window.close()) {
      Application.instance.quit(0);
    }
  }
}
