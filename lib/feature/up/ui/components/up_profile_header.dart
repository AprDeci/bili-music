import 'package:bilimusic/common/components/cached_image.dart';
import 'package:bilimusic/common/util/format_util.dart';
import 'package:bilimusic/feature/up/domain/favorite_up.dart';
import 'package:bilimusic/feature/up/domain/up_profile.dart';
import 'package:bilimusic/feature/up/logic/favorite_up_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kubai_icons/line.dart';

class UpProfileHeader extends ConsumerWidget {
  const UpProfileHeader({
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
    final ColorScheme colors = theme.colorScheme;
    final UpProfile? value = profile;
    final bool isFavorited =
        value != null &&
        ref.watch(
          favoriteUpControllerProvider.select(
            (List<FavoriteUp> ups) => ups.any((up) => up.mid == value.mid),
          ),
        );

    final Widget details = Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          value?.name ?? error ?? 'UP信息加载中',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style:
              (value == null
                      ? theme.textTheme.titleMedium
                      : theme.textTheme.headlineLarge)
                  ?.copyWith(
                    color: value == null ? colors.onSurface : colors.primary,
                    fontWeight: FontWeight.w700,
                  ),
        ),
        if (value != null) ...<Widget>[
          const SizedBox(height: 8),
          Text(
            '${formatCompactCount(value.followerCount)} 粉丝',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
        const SizedBox(height: 20),
        Wrap(
          spacing: 12,
          children: <Widget>[
            IconButton.filled(
              tooltip: '播放全部',
              style: _actionStyle,
              onPressed: isPreparing ? null : onPlayAll,
              icon: isPreparing
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.play_arrow_rounded, size: 32),
            ),
            IconButton.filledTonal(
              tooltip: isFavorited ? '取消收藏' : '收藏UP主',
              style: _actionStyle,
              isSelected: isFavorited,
              icon: const KubaiLineIcon(KubaiLineIcons.heart),
              selectedIcon: const KubaiLineIcon(
                KubaiLineIcons.heart,
                variant: KubaiLineVariant.fill,
              ),
              onPressed: value == null
                  ? null
                  : () => ref
                        .read(favoriteUpControllerProvider.notifier)
                        .toggle(value),
            ),
          ],
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final double width = constraints.maxWidth;
        final double portraitHeight = (width * .72)
            .clamp(152.0, 310.0)
            .toDouble();
        return Stack(
          alignment: Alignment.topCenter,
          children: <Widget>[
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: portraitHeight + 80,
              child: _ProfileBackdrop(
                avatarUrl: value?.avatarUrl,
                photoWidth: width,
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(20, portraitHeight, 20, 4),
              child: details,
            ),
            PositionedDirectional(
              start: 8,
              top: 0,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: BackButton(
                    color: Colors.white,
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  static final ButtonStyle _actionStyle = IconButton.styleFrom(
    minimumSize: const Size(88, 48),
    shape: const StadiumBorder(),
  );
}

class _ProfileBackdrop extends StatelessWidget {
  const _ProfileBackdrop({required this.avatarUrl, required this.photoWidth});

  final String? avatarUrl;
  final double photoWidth;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final Color surface = colors.surface;
    final Color bridge = colors.surfaceContainerHigh;
    final Widget photo = CommonCachedImage(
      imageUrl: avatarUrl,
      width: photoWidth,
      height: double.infinity,
      fallbackIcon: KubaiLineIcons.userRound,
      iconSize: 88,
      iconColor: colors.onSurfaceVariant.withValues(alpha: .3),
      backgroundColor: colors.surfaceContainerHigh,
    );

    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Center(child: photo),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[
                  Colors.black54,
                  bridge.withValues(alpha: 0),
                  bridge.withValues(alpha: .52),
                  Color.lerp(bridge, surface, .65)!.withValues(alpha: .94),
                  surface,
                ],
                stops: const <double>[0, .32, .57, .74, 1],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
