import 'package:bilimusic/common/components/group_card.dart';
import 'package:bilimusic/core/layout/app_layout.dart';
import 'package:flutter/material.dart';

class RecommendationCard extends StatelessWidget {
  const RecommendationCard({
    super.key,
    required this.car,
    required this.title,
    required this.label,
    required this.artwork,
    required this.tooltip,
    required this.loading,
    required this.onTap,
    required this.onPlay,
    this.playing = false,
  });

  final bool car;
  final String title;
  final String label;
  final Widget Function(double width, double height) artwork;
  final String tooltip;
  final bool loading;
  final bool playing;
  final VoidCallback? onTap;
  final VoidCallback? onPlay;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mobile = !car && AppLayoutScope.of(context) == AppLayout.mobile;
    final labelWeight = mobile ? FontWeight.w400 : FontWeight.w500;
    final titleWeight = mobile ? FontWeight.w600 : FontWeight.w900;
    final ink = theme.brightness == Brightness.light
        ? Colors.black
        : theme.colorScheme.onSurface;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.clamp(0.0, car ? 240.0 : 190.0);
        final scale = width / 290;
        return Align(
          alignment: Alignment.topLeft,
          heightFactor: 1,
          child: SizedBox(
            width: width,
            child: GroupCard(
              radius: 32 * scale,
              child: InkWell(
                onTap: onTap,
                child: Padding(
                  padding: EdgeInsets.all(15 * scale),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(20 * scale),
                        child: SizedBox(
                          width: 260 * scale,
                          height: 242 * scale,
                          child: artwork(260 * scale, 242 * scale),
                        ),
                      ),
                      SizedBox(height: 11 * scale),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 3 * scale),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              height: 29 * scale,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxWidth: 345 * scale,
                                  ),
                                  child: Text(
                                    label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(
                                          fontSize: 23 * scale,
                                          height: 1.25,
                                          fontWeight: labelWeight,
                                          color: ink,
                                        ),
                                  ),
                                ),
                              ),
                            ),
                            Row(
                              children: [
                                Expanded(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      title,
                                      maxLines: 1,
                                      style: theme.textTheme.headlineLarge
                                          ?.copyWith(
                                            fontSize: 34 * scale,
                                            height: 1.15,
                                            fontWeight: titleWeight,
                                            color: ink,
                                          ),
                                    ),
                                  ),
                                ),
                                IconButton.filled(
                                  tooltip: tooltip,
                                  style: IconButton.styleFrom(
                                    minimumSize: Size.zero,
                                    fixedSize:
                                        const Size(48, 34) *
                                        (scale / .65).clamp(1.0, 1.25),
                                    shape: const StadiumBorder(),
                                    backgroundColor: const Color(0xFF00FFC2),
                                    foregroundColor: Colors.black,
                                    padding: EdgeInsets.zero,
                                  ),
                                  onPressed: onPlay,
                                  icon: loading
                                      ? const SizedBox.square(
                                          dimension: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : Icon(
                                          playing
                                              ? Icons.pause_rounded
                                              : Icons.play_arrow_rounded,
                                          size: 22,
                                        ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
