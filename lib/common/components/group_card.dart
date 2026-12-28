import 'package:flutter/material.dart';

class GroupCard extends StatelessWidget {
  const GroupCard({super.key, required this.child, this.radius = 18});

  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool needsContrast =
        theme.brightness == Brightness.light &&
        CardTheme.of(context).color == theme.scaffoldBackgroundColor;

    return Card(
      color: needsContrast ? const Color(0xFFFAFAFA) : null,
      margin: EdgeInsets.zero,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
      ),
      child: child,
    );
  }
}
