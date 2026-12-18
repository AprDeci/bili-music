import 'package:flutter/material.dart';

class PlayerStyleCheck extends StatelessWidget {
  const PlayerStyleCheck({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Positioned(
      top: 7,
      right: 7,
      child: CircleAvatar(
        radius: 10,
        backgroundColor: colors.primary,
        child: Icon(Icons.check_rounded, color: colors.onPrimary, size: 16),
      ),
    );
  }
}
