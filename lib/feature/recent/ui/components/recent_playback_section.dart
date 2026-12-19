import 'package:bilimusic/common/components/cached_image.dart';
import 'package:bilimusic/common/util/player_util.dart';
import 'package:bilimusic/core/layout/app_layout.dart';
import 'package:bilimusic/feature/recent/domain/recent_playback_entry.dart';
import 'package:bilimusic/feature/recent/logic/recent_playback_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class RecentPlaybackSection extends ConsumerWidget {
  const RecentPlaybackSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final bool desktop = AppLayoutScope.of(context) == AppLayout.desktop;
    final ColorScheme colorScheme = theme.colorScheme;
    final List<RecentPlaybackEntry> items = ref
        .watch(recentPlaybackControllerProvider)
        .take(10)
        .toList(growable: false);

    if (items.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => context.push('/profile/recent'),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        '最近播放',
                        style: theme.textTheme.displaySmall?.copyWith(
                          fontWeight: desktop
                              ? FontWeight.w500
                              : FontWeight.w900,
                          color: colorScheme.onSurface,
                          fontSize: 18,
                          letterSpacing: desktop ? 0 : -1.3,
                          height: 1,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 156,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: items.length,
              physics: const BouncingScrollPhysics(),
              separatorBuilder: (BuildContext context, int index) {
                return const SizedBox(width: 12);
              },
              itemBuilder: (BuildContext context, int index) {
                final RecentPlaybackEntry item = items[index];

                return _RecentPlaybackTile(
                  item: item,
                  onTap: () async {
                    await PlayerUtil.playItemAndOpenPlayer(
                      context,
                      ref,
                      item: item.toPlayableItem(),
                      sourceLabel: '最近播放',
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentPlaybackTile extends StatelessWidget {
  const _RecentPlaybackTile({required this.item, required this.onTap});

  final RecentPlaybackEntry item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;

    return SizedBox(
      width: 108,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox.square(
                  dimension: 108,
                  child: CommonCachedImage(
                    imageUrl: item.coverUrl,
                    thumbnailHeight: 108,
                    fit: BoxFit.cover,
                    fallbackIcon: Icons.music_note_rounded,
                    backgroundColor: colorScheme.surfaceContainerHighest,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                item.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w400,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
