import 'package:bilimusic/feature/favorites/domain/favorite_collection.dart';
import 'package:bilimusic/router/routers.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kubai_icons/line.dart';

class FavoriteDuplicatesButton extends StatelessWidget {
  const FavoriteDuplicatesButton({
    super.key,
    required this.collection,
    this.iconSize = 22,
  });

  final FavoriteCollection collection;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: '查找重复歌曲',
      icon: const KubaiLineIcon(KubaiLineIcons.copy),
      iconSize: iconSize,
      onPressed: () => context.pushNamed<void>(
        favoriteDuplicatesRouteName,
        pathParameters: {'collectionId': collection.id},
      ),
    );
  }
}
