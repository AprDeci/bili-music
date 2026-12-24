import 'package:bilimusic/common/util/toast_util.dart';
import 'package:bilimusic/feature/favorites/domain/favorite_collection.dart';
import 'package:bilimusic/feature/favorites/logic/favorite_collection_entries.dart';
import 'package:bilimusic/feature/favorites/logic/favorite_sort.dart';
import 'package:bilimusic/feature/favorites/logic/favorites_view_mode_logic.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hugeicons/hugeicons.dart';

class FavoriteSortButton extends ConsumerWidget {
  const FavoriteSortButton({
    super.key,
    required this.collection,
    this.iconSize = 22,
  });

  final FavoriteCollection collection;
  final double iconSize;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = collectionSortProvider(collection.id);
    final selectedSort = ref.watch(provider);
    final music =
        ref.watch(effectiveFavoritesViewModeProvider(collection.id)) ==
        FavoriteListViewMode.metadata;
    return PopupMenuButton<FavoriteSort>(
      tooltip: '排序方式',
      position: PopupMenuPosition.under,
      icon: HugeIcon(
        icon: HugeIcons.strokeRoundedSorting04,
        size: iconSize,
        strokeWidth: 1.8,
        color: selectedSort != FavoriteSort.original
            ? Theme.of(context).colorScheme.primary
            : null,
      ),
      onSelected: (value) async {
        try {
          await ref.read(provider.notifier).choose(value);
        } on Object {
          ToastUtil.show('保存排序方式失败');
        }
      },
      itemBuilder: (_) => [
        for (final sort in FavoriteSort.values)
          CheckedPopupMenuItem(
            value: sort,
            checked: selectedSort == sort,
            child: Text(switch (sort) {
              FavoriteSort.original => '默认顺序',
              FavoriteSort.title => music ? '歌曲名称' : '视频标题',
              FavoriteSort.artist => music ? '歌手名称' : 'UP 主',
            }),
          ),
      ],
    );
  }
}
