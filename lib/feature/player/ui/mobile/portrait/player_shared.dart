import 'package:bilimusic/feature/favorites/ui/components/favorite_like_button.dart';
import 'package:bilimusic/feature/fm/ui/fm_controls.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kubai_icons/line.dart';

class PlayerTrackHeader extends StatelessWidget {
  const PlayerTrackHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.isFavoriteEnabled,
    required this.isFavorite,
    required this.onFavoriteToggle,
    this.onSubtitleTap,
    this.titleSize = 22,
    this.titleWidget,
    this.fullWidthSubtitle = false,
    this.subtitleSize = 14,
    this.subtitleOpacity = 0.62,
    this.titleGap = 8,
    this.favoriteIconSize = 28,
    this.foregroundColor,
  });

  final String title;
  final String subtitle;
  final bool isFavoriteEnabled;
  final bool isFavorite;
  final VoidCallback? onFavoriteToggle;
  final VoidCallback? onSubtitleTap;
  final double titleSize;
  final Widget? titleWidget;
  final bool fullWidthSubtitle;
  final double subtitleSize;
  final double subtitleOpacity;
  final double titleGap;
  final double favoriteIconSize;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color foreground = foregroundColor ?? theme.colorScheme.onSurface;

    final Widget artist = InkWell(
      onTap: onSubtitleTap,
      borderRadius: BorderRadius.circular(8),
      child: Text(
        subtitle,
        maxLines: fullWidthSubtitle ? 1 : 2,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodyLarge?.copyWith(
          color: foreground.withValues(alpha: subtitleOpacity),
          fontWeight: FontWeight.w500,
          fontSize: subtitleSize,
          height: 1.35,
        ),
      ),
    );
    final Widget row = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              titleWidget ??
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: foreground,
                      fontSize: titleSize,
                      fontWeight: FontWeight.w600,
                      height: 1.15,
                    ),
                  ),
              if (!fullWidthSubtitle) ...[SizedBox(height: titleGap), artist],
            ],
          ),
        ),
        const SizedBox(width: 16),
        FmDislikeButton(
          iconSize: favoriteIconSize,
          color: foreground.withValues(alpha: 0.55),
        ),
        FavoriteLikeIconButton(
          foregroundColor: foreground,
          isLiked: isFavorite,
          iconSize: favoriteIconSize,
          isEnabled: isFavoriteEnabled,
          onPressed: onFavoriteToggle,
        ),
      ],
    );
    if (!fullWidthSubtitle) return row;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        row,
        SizedBox(height: titleGap),
        artist,
      ],
    );
  }
}

class SwipeHint extends StatelessWidget {
  const SwipeHint({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;

    return Row(
      children: <Widget>[
        KubaiLineIcon(
          KubaiLineIcons.arrowLeft,
          size: 18,
          color: colorScheme.primary.withValues(alpha: 0.72),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurface.withValues(alpha: 0.55),
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class PlayerBackdropOrb extends StatelessWidget {
  const PlayerBackdropOrb({super.key, this.size = 260, this.opacity = 0.45});

  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final Color primary = Theme.of(context).colorScheme.primary;

    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: <Color>[
              primary.withValues(alpha: opacity * 0.45),
              primary.withValues(alpha: 0),
            ],
          ),
        ),
      ),
    );
  }
}

class PlayerBadge extends StatelessWidget {
  const PlayerBadge({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.32),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey),
      ),
    );
  }
}

VoidCallback? playerArtistTap(BuildContext context, int? ownerMid) {
  if (ownerMid == null || ownerMid <= 0) return null;
  return () {
    final GoRouter router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.push('/up/$ownerMid');
  };
}
