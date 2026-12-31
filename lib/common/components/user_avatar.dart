import 'package:bilimusic/common/components/cached_avatar.dart';
import 'package:flutter/material.dart';
import 'package:kubai_icons/line.dart';

enum BadgeType { person, institution }

class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    required this.avatarUrl,
    this.officialType,
    this.useCache = false,
    this.radius = 26,
    this.tipSize = 16,
  });

  final String avatarUrl;
  final int? officialType;
  final bool useCache;
  final double radius;
  final double tipSize;

  BadgeType? get _badgeType {
    return switch (officialType) {
      0 => BadgeType.person,
      1 => BadgeType.institution,
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final double avatarSize = radius * 2;
    final BadgeType? badgeType = _badgeType;

    return Stack(
      children: <Widget>[
        ClipOval(
          child: SizedBox(
            width: avatarSize,
            height: avatarSize,
            child: _buildAvatarImage(colorScheme, avatarSize),
          ),
        ),
        if (badgeType != null)
          Positioned(
            bottom: 0,
            right: 0,
            child: _BuildBadge(type: badgeType, size: tipSize),
          ),
      ],
    );
  }

  Widget _buildAvatarImage(ColorScheme colorScheme, double avatarSize) {
    final Widget fallback = ColoredBox(
      color: colorScheme.surfaceContainerHighest,
      child: Center(
        child: KubaiLineIcon(
          KubaiLineIcons.userRound,
          interactive: false,
          color: colorScheme.onSurfaceVariant,
        ),
      ),
    );

    if (useCache) {
      return CommonCachedAvatar(
        imageUrl: avatarUrl,
        size: avatarSize,
        fallbackIcon: KubaiLineIcons.userRound,
        backgroundColor: colorScheme.surfaceContainerHighest,
        iconColor: colorScheme.onSurfaceVariant,
      );
    }

    if (avatarUrl.isEmpty) {
      return fallback;
    }

    return Image.network(
      avatarUrl,
      width: avatarSize,
      height: avatarSize,
      fit: BoxFit.cover,
      errorBuilder:
          (BuildContext context, Object error, StackTrace? stackTrace) {
            return fallback;
          },
    );
  }
}

class _BuildBadge extends StatelessWidget {
  const _BuildBadge({required this.type, required this.size});

  final BadgeType type;
  final double size;

  @override
  Widget build(BuildContext context) {
    final Color color = switch (type) {
      BadgeType.person => const Color(0xFFFFCC00),
      BadgeType.institution => Colors.lightBlueAccent,
    };

    return KubaiLineIcon(
      KubaiLineIcons.zap,
      variant: KubaiLineVariant.fill,
      size: size,
      color: color,
    );
  }
}
