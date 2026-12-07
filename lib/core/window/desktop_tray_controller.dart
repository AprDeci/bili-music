import 'dart:async';
import 'dart:ui' show AppExitType;

import 'package:bilimusic/common/util/platform_util.dart';
import 'package:flutter/services.dart';
import 'package:tray_manager/legacy.dart';
import 'package:window_manager/legacy.dart';

class DesktopTrayController with TrayListener, WindowListener {
  DesktopTrayController({required this.onExitRequested});

  final Future<void> Function() onExitRequested;

  bool _isExitRequested = false;

  Future<void> attach() async {
    await windowManager.setPreventClose(true);
    windowManager.addListener(this);
    trayManager.addListener(this);

    await trayManager.setIcon(
      PlatformUtil.isWindows
          ? 'assets/icons/tray_icon.ico'
          : PlatformUtil.isMacOS
          ? 'assets/icons/tray_icon_macos.png'
          : 'assets/icons/tray_icon.png',
      isTemplate: PlatformUtil.isMacOS,
    );
    if (!PlatformUtil.isLinux) {
      await trayManager.setToolTip('BiliMusic');
    }
    await trayManager.setContextMenu(
      Menu(
        items: <MenuItem>[
          MenuItem(key: 'show_window', label: '显示窗口'),
          MenuItem.separator(),
          MenuItem(key: 'exit_app', label: '退出'),
        ],
      ),
    );
  }

  void detach() {
    windowManager.removeListener(this);
    trayManager.removeListener(this);
  }

  Future<void> requestExit() => _exitApp();

  @override
  void onWindowClose() {
    if (_isExitRequested) {
      return;
    }

    unawaited(windowManager.hide());
  }

  @override
  void onTrayIconMouseDown() {
    unawaited(_showWindow());
  }

  @override
  void onTrayIconRightMouseDown() {
    unawaited(trayManager.popUpContextMenu(bringAppToFront: true));
  }

  @override
  void onTrayMenuItemClick(MenuItem menuItem) {
    switch (menuItem.key) {
      case 'show_window':
        unawaited(_showWindow());
      case 'exit_app':
        unawaited(_exitApp());
    }
  }

  Future<void> _showWindow() async {
    await windowManager.show();
    if (await windowManager.isMinimized()) {
      await windowManager.restore();
    }
    await windowManager.focus();
  }

  Future<void> _exitApp() async {
    if (_isExitRequested) {
      return;
    }
    _isExitRequested = true;
    await windowManager.hide();
    await onExitRequested();
    detach();
    await trayManager.destroy();
    await windowManager.setPreventClose(false);
    if (PlatformUtil.isMacOS) {
      await ServicesBinding.instance.exitApplication(AppExitType.required);
    } else {
      await windowManager.destroy();
    }
  }
}
