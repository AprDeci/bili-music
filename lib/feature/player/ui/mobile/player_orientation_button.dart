import 'dart:async';

import 'package:bilimusic/common/icons/bm_icon.dart';
import 'package:flutter/material.dart';

class PlayerOrientationButton extends StatefulWidget {
  const PlayerOrientationButton({
    super.key,
    required this.orientation,
    required this.onPressed,
    required this.size,
    this.color,
    this.style,
  });

  final Orientation orientation;
  final VoidCallback onPressed;
  final double size;
  final Color? color;
  final ButtonStyle? style;

  @override
  State<PlayerOrientationButton> createState() =>
      _PlayerOrientationButtonState();
}

class _PlayerOrientationButtonState extends State<PlayerOrientationButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _turn = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 200),
  );
  Timer? _fallback;

  @override
  void dispose() {
    _fallback?.cancel();
    _turn.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (!_turn.isDismissed) return;
    if (!MediaQuery.disableAnimationsOf(context)) {
      try {
        await _turn.forward().orCancel;
      } on TickerCanceled {
        return;
      }
    }
    if (!mounted) return;
    if (ModalRoute.of(context)?.isCurrent == false) {
      _turn.reset();
      return;
    }
    if (_turn.isCompleted) {
      _fallback = Timer(const Duration(milliseconds: 500), _turn.reverse);
    }
    widget.onPressed();
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: widget.orientation == Orientation.landscape ? '切换到竖屏' : '切换到横屏',
      onPressed: _toggle,
      color: widget.color,
      style: widget.style,
      icon: BmIcon.orientation(
        orientation: widget.orientation,
        size: widget.size,
        turn: _turn,
      ),
    );
  }
}
