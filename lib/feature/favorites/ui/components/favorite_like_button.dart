import 'package:bilimusic/common/components/bar_icon_button.dart';
import 'package:flutter/material.dart';
import 'package:kubai_icons/line.dart';

const Color favoriteLikeColor = Color(0xFFF33939);

class FavoriteLikeIconButton extends StatelessWidget {
  const FavoriteLikeIconButton({
    super.key,
    required this.isLiked,
    required this.onPressed,
    this.isEnabled = true,
    this.iconSize = 28,
    this.foregroundColor,
    this.tooltip = '我喜欢',
  });

  final bool isLiked;
  final VoidCallback? onPressed;
  final bool isEnabled;
  final double iconSize;
  final Color? foregroundColor;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final Color foreground =
        foregroundColor ?? Theme.of(context).colorScheme.onSurface;
    final VoidCallback? effectiveOnPressed = isEnabled ? onPressed : null;
    final Widget button = IconButton(
      onPressed: effectiveOnPressed,
      icon: KubaiLineIcon(
        KubaiLineIcons.heart,
        variant: isLiked ? KubaiLineVariant.fill : KubaiLineVariant.outline,
      ),
      color: isLiked ? favoriteLikeColor : foreground.withValues(alpha: 0.55),
      disabledColor: foreground.withValues(alpha: 0.28),
      iconSize: iconSize,
    );

    if (tooltip == null) {
      return button;
    }
    return Tooltip(message: tooltip!, child: button);
  }
}

class FavoriteLikeBarButton extends StatelessWidget {
  const FavoriteLikeBarButton({
    super.key,
    required this.isLiked,
    required this.onPressed,
    this.tooltip = '我喜欢',
    this.size = 30,
  });

  final double size;
  final bool isLiked;
  final VoidCallback? onPressed;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    return BarIconButton(
      width: size,
      height: size,
      icon: KubaiLineIcon(
        KubaiLineIcons.heart,
        variant: isLiked ? KubaiLineVariant.fill : KubaiLineVariant.outline,
      ),
      tooltip: tooltip,
      isActive: isLiked,
      activeColor: favoriteLikeColor,
      onPressed: onPressed,
    );
  }
}
