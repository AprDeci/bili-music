import 'package:bilimusic/common/components/user_avatar.dart';
import 'package:bilimusic/common/util/format_util.dart';
import 'package:bilimusic/feature/up/domain/favorite_up.dart';
import 'package:bilimusic/feature/up/domain/up_profile.dart';
import 'package:bilimusic/feature/up/logic/favorite_up_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kubai_icons/line.dart';

class DesktopUpProfileHeader extends ConsumerWidget {
  const DesktopUpProfileHeader({
    super.key,
    required this.profile,
    required this.isPreparing,
    required this.onPlayAll,
    this.error,
  });

  final UpProfile? profile;
  final bool isPreparing;
  final VoidCallback? onPlayAll;
  final String? error;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final UpProfile? value = profile;
    final bool isFavorited =
        value != null &&
        ref.watch(
          favoriteUpControllerProvider.select(
            (List<FavoriteUp> ups) => ups.any((up) => up.mid == value.mid),
          ),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      child: Row(
        children: <Widget>[
          if (value == null)
            const CircleAvatar(
              radius: 34,
              child: KubaiLineIcon(KubaiLineIcons.userRound),
            )
          else
            UserAvatar(
              avatarUrl: value.avatarUrl,
              radius: 36,
              tipSize: 16,
              officialType: value.officialType,
              useCache: true,
            ),
          const SizedBox(width: 16),
          Expanded(
            child: value == null
                ? Text(error ?? 'UP信息加载中', style: theme.textTheme.titleMedium)
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        value.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${formatCompactCount(value.followerCount)} 粉丝',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
          ),
          const SizedBox(width: 12),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: theme.colorScheme.primary,
              foregroundColor: theme.colorScheme.onPrimary,
              minimumSize: const Size(64, 40),
              visualDensity: VisualDensity.standard,
            ),
            onPressed: isPreparing ? null : onPlayAll,
            icon: isPreparing
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.play_arrow_rounded, size: 20),
            label: const Text('播放全部'),
          ),
          if (value != null) ...<Widget>[
            const SizedBox(width: 8),
            IconButton.filledTonal(
              tooltip: isFavorited ? '取消收藏' : '收藏UP主',
              icon: KubaiLineIcon(
                KubaiLineIcons.heart,
                variant: isFavorited
                    ? KubaiLineVariant.fill
                    : KubaiLineVariant.outline,
              ),
              onPressed: () =>
                  ref.read(favoriteUpControllerProvider.notifier).toggle(value),
            ),
          ],
        ],
      ),
    );
  }
}
