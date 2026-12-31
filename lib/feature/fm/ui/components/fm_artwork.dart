import 'package:flutter/material.dart';
import 'package:kubai_icons/line.dart';

class FmArtwork extends StatelessWidget {
  const FmArtwork({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[colors.primaryContainer, colors.secondaryContainer],
        ),
      ),
      child: SizedBox.square(
        dimension: size,
        child: Center(
          child: KubaiLineIcon(
            KubaiLineIcons.radio,
            size: size * .42,
            color: colors.primary.withValues(alpha: 0.55),
          ),
        ),
      ),
    );
  }
}
