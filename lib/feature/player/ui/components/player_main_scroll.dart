import 'package:bilimusic/router/util/player_page_route.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

class PlayerMainScroll extends StatefulWidget {
  const PlayerMainScroll({super.key, required this.child});

  final Widget child;

  @override
  State<PlayerMainScroll> createState() => _PlayerMainScrollState();
}

class _PlayerMainScrollState extends State<PlayerMainScroll> {
  final ScrollController _scrollController = ScrollController();
  int? _pointer;
  Offset? _dragStart;
  VelocityTracker? _velocityTracker;
  PlayerPageRoute? _dragRoute;

  @override
  void dispose() {
    _resetDrag();
    _scrollController.dispose();
    super.dispose();
  }

  void _resetDrag() {
    _dragRoute?.endDrag();
    _dragRoute = null;
    _pointer = null;
    _dragStart = null;
    _velocityTracker = null;
  }

  void _onPointerDown(PointerDownEvent event) {
    if (_pointer != null) {
      _resetDrag();
      return;
    }
    final ModalRoute<Object?>? route = ModalRoute.of(context);
    if (route is! PlayerPageRoute ||
        !route.canStartDrag ||
        (_scrollController.hasClients &&
            _scrollController.offset >
                _scrollController.position.minScrollExtent + 1)) {
      return;
    }
    _pointer = event.pointer;
    _dragStart = event.position;
    _velocityTracker = VelocityTracker.withKind(event.kind)
      ..addPosition(event.timeStamp, event.position);
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (event.pointer != _pointer || _dragStart == null) {
      return;
    }
    final Offset delta = event.position - _dragStart!;
    if (_dragRoute == null &&
        (delta.dy < -18 || delta.dx.abs() > 18 && delta.dx.abs() > delta.dy)) {
      _resetDrag();
      return;
    }
    _velocityTracker?.addPosition(event.timeStamp, event.position);
    if (_dragRoute == null && delta.dy > 18 && delta.dy > delta.dx.abs()) {
      final ModalRoute<Object?>? route = ModalRoute.of(context);
      if (route is! PlayerPageRoute || !route.startDrag()) {
        _resetDrag();
        return;
      }
      _dragRoute = route;
    }
    _dragRoute?.updateDrag(delta.dy / MediaQuery.sizeOf(context).height);
  }

  void _onPointerUp(PointerUpEvent event) {
    if (event.pointer != _pointer) {
      return;
    }
    final Offset delta = event.position - (_dragStart ?? event.position);
    _velocityTracker?.addPosition(event.timeStamp, event.position);
    final double velocity =
        _velocityTracker?.getVelocity().pixelsPerSecond.dy ?? 0;
    final bool shouldClose =
        _dragStart != null &&
        delta.dy > delta.dx.abs() &&
        velocity >= 0 &&
        (delta.dy >= 80 || (delta.dy >= 24 && velocity >= 700));
    _dragRoute?.endDrag(dismiss: shouldClose);
    _dragRoute = null;
    _resetDrag();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        return Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: _onPointerDown,
          onPointerMove: _onPointerMove,
          onPointerUp: _onPointerUp,
          onPointerCancel: (_) => _resetDrag(),
          child: SingleChildScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(
              parent: ClampingScrollPhysics(),
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(child: widget.child),
            ),
          ),
        );
      },
    );
  }
}
