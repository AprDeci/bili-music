import 'package:bilimusic/common/components/cached_image.dart';
import 'package:bilimusic/common/util/format_util.dart';
import 'package:bilimusic/feature/up/domain/favorite_up.dart';
import 'package:bilimusic/feature/up/domain/up_profile.dart';
import 'package:bilimusic/feature/up/logic/favorite_up_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class UpProfileHeader extends ConsumerWidget {
  const UpProfileHeader({
    super.key,
    required this.profile,
    required this.isPreparing,
    required this.onPlayAll,
    this.error,
    this.desktop = false,
  });

  final UpProfile? profile;
  final bool isPreparing;
  final VoidCallback? onPlayAll;
  final String? error;
  final bool desktop;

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

    return LayoutBuilder(
      builder: (context, constraints) {
        final double photoWidth = desktop
            ? constraints.maxWidth.clamp(0.0, 640.0).toDouble()
            : constraints.maxWidth;
        final double portraitHeight = desktop
            ? 216
            : (photoWidth * .72).clamp(152.0, 310.0).toDouble();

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
                photoWidth: photoWidth,
                desktop: desktop,
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                portraitHeight,
                20,
                desktop ? 20 : 4,
              ),
              child: Column(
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
                              color: value == null
                                  ? colors.onSurface
                                  : colors.primary,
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      IconButton.filled(
                        tooltip: '播放全部',
                        style: _actionStyle,
                        onPressed: isPreparing ? null : onPlayAll,
                        icon: isPreparing
                            ? const SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.play_arrow_rounded, size: 32),
                      ),
                      const SizedBox(width: 12),
                      IconButton.filledTonal(
                        tooltip: isFavorited ? '取消收藏' : '收藏UP主',
                        style: _actionStyle,
                        isSelected: isFavorited,
                        icon: const Icon(Icons.favorite_border_rounded),
                        selectedIcon: const Icon(Icons.favorite_rounded),
                        onPressed: value == null
                            ? null
                            : () => ref
                                  .read(favoriteUpControllerProvider.notifier)
                                  .toggle(value),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            PositionedDirectional(
              start: 8,
              top: 0,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: BackButton(
                    color: desktop ? colors.onSurface : Colors.white,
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
  const _ProfileBackdrop({
    required this.avatarUrl,
    required this.photoWidth,
    required this.desktop,
  });

  final String? avatarUrl;
  final double photoWidth;
  final bool desktop;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final Color surface = colors.surface;
    final Color bridge = colors.surfaceContainerHigh;
    final Widget photo = CommonCachedImage(
      imageUrl: avatarUrl,
      width: photoWidth,
      height: double.infinity,
      fallbackIcon: Icons.person_rounded,
      iconSize: 88,
      iconColor: colors.onSurfaceVariant.withValues(alpha: .3),
      backgroundColor: colors.surfaceContainerHigh,
    );

    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Center(
            child: desktop
                ? ShaderMask(
                    blendMode: BlendMode.dstIn,
                    shaderCallback: (bounds) => const LinearGradient(
                      colors: <Color>[
                        Colors.transparent,
                        Colors.white,
                        Colors.white,
                        Colors.transparent,
                      ],
                      stops: <double>[0, .25, .75, 1],
                    ).createShader(bounds),
                    child: photo,
                  )
                : photo,
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[
                  desktop ? Colors.transparent : Colors.black54,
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
