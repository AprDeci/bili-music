import 'package:bilimusic/common/util/toast_util.dart';
import 'package:bilimusic/feature/favorites/domain/favorite_collection.dart';
import 'package:bilimusic/feature/favorites/logic/favorite_collection_entries.dart';
import 'package:bilimusic/feature/favorites/logic/favorite_sort.dart';
import 'package:bilimusic/feature/favorites/logic/favorites_view_mode_logic.dart';
import 'package:bilimusic/feature/favorites/ui/favorite_duplicates_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class FavoriteSortButton extends ConsumerWidget {
  const FavoriteSortButton({
    super.key,
    required this.collection,
    this.car = false,
  });

  final FavoriteCollection collection;
  final bool car;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = collectionSortProvider(collection.id);
    final choice = ref.watch(provider);
    final music =
        ref.watch(effectiveFavoritesViewModeProvider(collection.id)) ==
        FavoriteListViewMode.metadata;
    final labels = [
      '默认顺序',
      music ? '歌曲名称' : '视频标题',
      music ? '歌手名称' : 'UP 主',
      '收藏时间',
      '时长',
    ];
    return PopupMenuButton<Object>(
      tooltip: '排序方式',
      position: PopupMenuPosition.under,
      icon: Icon(
        Icons.sort_rounded,
        size: car ? 32 : 22,
        color: choice.sort != FavoriteSort.original || choice.descending
            ? Theme.of(context).colorScheme.primary
            : null,
      ),
      onSelected: (value) async {
        if (value is! SortChoice) {
          await showDialog<void>(
            context: context,
            barrierDismissible: false,
            builder: (_) => FavoriteDuplicatesPage(collection: collection),
          );
          return;
        }
        try {
          await ref.read(provider.notifier).choose(value);
        } on Object {
          ToastUtil.show('保存排序方式失败');
        }
      },
      itemBuilder: (_) => [
        for (final sort in FavoriteSort.values)
          CheckedPopupMenuItem(
            value: (
              sort: sort,
              descending: sort != FavoriteSort.original && choice.descending,
            ),
            checked: choice.sort == sort,
            child: Text(labels[sort.index]),
          ),
        const PopupMenuDivider(),
        for (final descending in [false, true])
          CheckedPopupMenuItem(
            value: (sort: choice.sort, descending: descending),
            checked: choice.descending == descending,
            child: Text(descending ? '降序' : '升序'),
          ),
        if (!collection.isSpoken) ...[
          const PopupMenuDivider(),
          const PopupMenuItem(
            value: 'duplicates',
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.copy_all_rounded, size: 20),
                SizedBox(width: 12),
                Text('查找重复歌曲'),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
