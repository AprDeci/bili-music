import 'package:bilimusic/feature/daily/ui/daily_card.dart';
import 'package:bilimusic/feature/fm/ui/fm_card.dart';
import 'package:flutter/material.dart';

class RecommendationRow extends StatelessWidget {
  const RecommendationRow({super.key, this.car = false});

  final bool car;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: car ? 492 : 392),
        child: Row(
          children: [
            Expanded(child: FmCard(car: car)),
            const SizedBox(width: 12),
            Expanded(child: DailyCard(car: car)),
          ],
        ),
      ),
    );
  }
}
