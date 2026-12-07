import 'dart:async';

import 'package:bilimusic/core/window/desktop_window_state_store.dart';
import 'package:flutter/widgets.dart';
import 'package:window_manager/window_manager.dart';

class DesktopWindowStateController {
  DesktopWindowStateController(this._window, this._store, this._lastState);

  final Window _window;
  final DesktopWindowStateStore _store;
  DesktopWindowState _lastState;
  Timer? _saveTimer;
  ListenerId? _listenerId;

  void attach() {
    _listenerId = _window.addListener(_onWindowEvent);
  }

  void detach() {
    _saveTimer?.cancel();
    final ListenerId? listenerId = _listenerId;
    if (listenerId == null) return;
    _window.removeListener(listenerId);
    _listenerId = null;
  }

  Future<void> saveNow() async {
    _saveTimer?.cancel();
    await _saveNow();
  }

  void _onWindowEvent(WindowEvent event) {
    switch (event) {
      case WindowMovedEvent() || WindowResizedEvent() || WindowRestoredEvent():
        _scheduleSave();
      case WindowMaximizedEvent():
        unawaited(_saveNow());
      default:
        break;
    }
  }

  void _scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 400), () {
      unawaited(_saveNow());
    });
  }

  Future<void> _saveNow() async {
    if (_window.isMinimized) return;

    if (_window.isMaximized) {
      _lastState = DesktopWindowState(
        position: _lastState.position,
        size: _lastState.size,
        isMaximized: true,
      );
    } else {
      final Rect bounds = _window.bounds.toRect();
      _lastState = DesktopWindowState(
        position: bounds.topLeft,
        size: Size(
          bounds.width.clamp(defaultDesktopWindowSize.width, double.infinity),
          bounds.height.clamp(defaultDesktopWindowSize.height, double.infinity),
        ),
        isMaximized: false,
      );
    }
    await _store.write(_lastState);
  }
}
