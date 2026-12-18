import 'package:bilimusic/core/theme/theme_colors.dart';
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

class PlayerTopBar extends StatelessWidget {
  const PlayerTopBar({
    super.key,
    required this.currentPage,
    required this.onBack,
    required this.onToggleOrientation,
    required this.onOpenMenu,
    this.foregroundColor,
    this.padding = EdgeInsets.zero,
    this.menuIcon = const HugeIcon(
      icon: HugeIcons.strokeRoundedMenu01,
      size: 20,
    ),
  });

  static const double height = 48;

  final EdgeInsetsGeometry padding;
  final Widget menuIcon;
  final Color? foregroundColor;
  final int currentPage;
  final VoidCallback onBack;
  final VoidCallback onToggleOrientation;
  final VoidCallback? onOpenMenu;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Padding(
        padding: padding,
        child: Stack(
          alignment: Alignment.center,
          children: <Widget>[
            PlayerPageIndicator(
              currentPage: currentPage,
              foregroundColor: foregroundColor,
            ),
            Row(
              children: [
                IconButton(
                  onPressed: onBack,
                  color: foregroundColor,
                  tooltip: '收起播放页',
                  icon: const Icon(Icons.keyboard_arrow_down_rounded),
                ),
                const Spacer(),
                IconButton(
                  onPressed: onToggleOrientation,
                  color: foregroundColor,
                  tooltip: '切换到横屏',
                  icon: const HugeIcon(
                    icon: HugeIcons.strokeRoundedOrientationPotraitToLandscape,
                    size: 22,
                  ),
                ),
                IconButton(
                  key: const Key('playerMenuButton'),
                  onPressed: onOpenMenu,
                  color: foregroundColor,
                  tooltip: '更多播放选项',
                  icon: menuIcon,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class PlayerPageIndicator extends StatelessWidget {
  const PlayerPageIndicator({
    super.key,
    required this.currentPage,
    this.pageCount = 3,
    this.foregroundColor,
  });

  final int currentPage;
  final int pageCount;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    final neutralColor = foregroundColor ?? neutralColorOf(context);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List<Widget>.generate(pageCount, (int index) {
        final bool isActive = index == currentPage;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          width: isActive ? 12 : 3,
          height: 3,
          margin: EdgeInsets.only(right: index < pageCount - 1 ? 8 : 0),
          decoration: BoxDecoration(
            color: isActive
                ? neutralColor
                : neutralColor.withValues(alpha: 0.28),
            borderRadius: BorderRadius.circular(999),
          ),
        );
      }),
    );
  }
}
