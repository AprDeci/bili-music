import 'package:flutter/material.dart';

class GroupCard extends StatelessWidget {
  const GroupCard({super.key, required this.child});

  final Widget child;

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
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(18)),
      ),
      child: child,
    );
  }
}
