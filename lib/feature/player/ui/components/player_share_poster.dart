import 'package:bilimusic/feature/player/domain/player_share.dart';
import 'package:bilimusic/feature/player/logic/utils/player_ui_helpers.dart';
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:qr_flutter/qr_flutter.dart';

class PlayerSharePoster extends StatelessWidget {
  const PlayerSharePoster({super.key, required this.share, this.cover});

  final PlayerShare share;
  final ImageProvider? cover;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final Color accent = Theme.of(context).colorScheme.primaryContainer;
    final Color ink = Theme.of(context).colorScheme.onPrimaryContainer;
    return MediaQuery.withNoTextScaling(
      child: Container(
        width: 360,
        padding: const EdgeInsets.all(20),
        color: accent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 320,
                height: 218,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ColoredBox(
                      color: ink,
                      child: HugeIcon(
                        icon: HugeIcons.strokeRoundedCd,
                        size: 108,
                        color: accent,
                      ),
                    ),
                    if (cover != null)
                      Image(
                        image: cover!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                    Positioned(
                      left: 12,
                      bottom: 12,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: .68),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(8, 5, 12, 5),
                          child: Row(
                            children: [
                              const HugeIcon(
                                icon: HugeIcons.strokeRoundedPlay,
                                size: 18,
                                color: Colors.white,
                              ),
                              Text(
                                ' ${formatPlayerDuration(share.position)}',
                                style: text.labelLarge?.copyWith(
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              share.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: text.titleLarge?.copyWith(
                color: ink,
                fontWeight: FontWeight.bold,
                height: 1.25,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              share.artist,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.bodyMedium?.copyWith(
                color: ink.withValues(alpha: .75),
              ),
            ),
            const SizedBox(height: 18),
            Divider(height: 1, color: ink.withValues(alpha: .18)),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Row(
                      //   children: [
                      //     HugeIcon(
                      //       icon: HugeIcons.strokeRoundedMusicNote01,
                      //       color: ink,
                      //     ),
                      //     const SizedBox(width: 4),
                      //     Text(
                      //       'BiliMusic',
                      //       style: text.titleMedium?.copyWith(
                      //         fontWeight: FontWeight.w800,
                      //         color: ink,
                      //       ),
                      //     ),
                      //   ],
                      // ),
                      const SizedBox(height: 5),
                      Text(
                        PlayerShare.slogan,
                        style: text.bodySmall?.copyWith(color: ink),
                      ),
                                            const SizedBox(height: 5),
                      Text(
                        'GitHub: ${PlayerShare.project}',
                        style: text.bodySmall?.copyWith(
                          color: ink.withValues(alpha: .75),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '扫码在哔哩哔哩打开  ·  P${share.page}',
                        style: text.bodySmall?.copyWith(color: ink),
                      ),
                    ],
                  ),
                ),
                QrImageView(
                  data: share.link.toString(),
                  size: 84,
                  backgroundColor: Colors.white,
                  padding: const EdgeInsets.all(9),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
