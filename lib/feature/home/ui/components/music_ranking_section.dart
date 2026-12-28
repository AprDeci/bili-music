import 'dart:math' as math;

import 'package:bilimusic/common/components/bar_icon_button.dart';
import 'package:bilimusic/common/components/cached_image.dart';
import 'package:bilimusic/common/components/group_card.dart';
import 'package:bilimusic/common/components/status_view.dart';
import 'package:bilimusic/core/layout/app_layout.dart';
import 'package:bilimusic/common/util/player_util.dart';
import 'package:bilimusic/feature/home/logic/chart_selection.dart';
import 'package:bilimusic/feature/home/logic/qq_hot_chart.dart';
import 'package:bilimusic/feature/home/ui/components/chart_controls.dart';
import 'package:bilimusic/feature/home/logic/music_ranking_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class MusicRankingSection extends ConsumerWidget {
  const MusicRankingSection({super.key});

  static const int _columnSize = 3;
  static const int _desktopPageColumns = 2;
  static const int _desktopPageSize = _columnSize * _desktopPageColumns;
  static const int _sectionCount = 2;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final source = ref.watch(chartSelectionProvider);
    final ranking = switch (source) {
      ChartSource.qq =>
        ref
            .watch(qqHotChartProvider)
            .whenData(
              (tracks) => [
                for (final track in tracks)
                  (
                    title: track.title,
                    author: track.artist,
                    coverUrl: track.coverUrl,
                    tagText: '',
                    onTap: () => playChartTrack(context, ref, track),
                  ),
              ],
            ),
      ChartSource.bili =>
        ref
            .watch(musicRankingControllerProvider)
            .whenData(
              (items) => [
                for (final (index, item) in items.indexed)
                  (
                    title: item.title,
                    author: item.author,
                    coverUrl: item.coverUrl,
                    tagText: item.tagText,
                    onTap: () => PlayerUtil.playQueueAndOpenPlayer(
                      context,
                      ref,
                      items: items
                          .map((song) => song.toPlayableItem())
                          .toList(growable: false),
                      startIndex: index,
                      sourceLabel: '近期音乐榜',
                    ),
                  ),
              ],
            ),
    };
    void retry() => ref.read(chartSelectionProvider.notifier).refresh();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ChartSelector(),
          const SizedBox(height: 8),
          ranking.when(
            data: (items) => items.isEmpty
                ? StatusView(
                    icon: Icons.leaderboard_outlined,
                    title: '暂无热榜内容',
                    onRetry: retry,
                  )
                : _MusicRankingSplitView(
                    key: ValueKey(source),
                    items: items,
                    onItemTap: (index) => items[index].onTap(),
                  ),
            loading: () => const _MusicRankingLoading(),
            error: (error, stackTrace) => StatusView(
              imageAsset: 'assets/empty/network.webp',
              title: '热榜加载失败',
              onRetry: retry,
            ),
          ),
        ],
      ),
    );
  }
}

typedef _ChartRow = ({
  String title,
  String author,
  String coverUrl,
  String tagText,
  VoidCallback onTap,
});

class _MusicRankingSplitView extends StatelessWidget {
  const _MusicRankingSplitView({
    super.key,
    required this.items,
    required this.onItemTap,
  });

  final List<_ChartRow> items;
  final ValueChanged<int> onItemTap;

  @override
  Widget build(BuildContext context) {
    final List<_RankingSectionData> sections = _splitIntoSections(items);

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        if (AppLayoutScope.of(context) == AppLayout.desktop) {
          return SizedBox(
            height: 202,
            child: _MusicRankingDesktopPager(
              items: items,
              startRank: 1,
              onItemTap: onItemTap,
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: List<Widget>.generate(sections.length, (int index) {
            final _RankingSectionData section = sections[index];

            return Padding(
              padding: EdgeInsets.only(
                bottom: index == sections.length - 1 ? 0 : 18,
              ),
              child: _MusicRankingGroup(
                title: section.title,
                items: section.items,
                onItemTap: (int localIndex) {
                  onItemTap(section.startIndex + localIndex);
                },
              ),
            );
          }),
        );
      },
    );
  }

  List<_RankingSectionData> _splitIntoSections(List<_ChartRow> items) {
    final List<_RankingSectionData> sections = <_RankingSectionData>[];
    final int baseSize = items.length ~/ MusicRankingSection._sectionCount;
    final int remainder = items.length % MusicRankingSection._sectionCount;

    int start = 0;
    for (int index = 0; index < MusicRankingSection._sectionCount; index++) {
      final int extra = index < remainder ? 1 : 0;
      final int end = start + baseSize + extra;

      if (start >= items.length) {
        break;
      }

      sections.add(
        _RankingSectionData(
          title: index == 0 ? '热榜上半区' : '热榜下半区',
          items: items.sublist(start, end),
          startIndex: start,
        ),
      );

      start = end;
    }

    return sections;
  }
}

class _RankingSectionData {
  const _RankingSectionData({
    required this.title,
    required this.items,
    required this.startIndex,
  });

  final String title;
  final List<_ChartRow> items;
  final int startIndex;
}

class _MusicRankingGroup extends StatelessWidget {
  const _MusicRankingGroup({
    required this.title,
    required this.items,
    required this.onItemTap,
  });

  final String title;
  final List<_ChartRow> items;
  final ValueChanged<int> onItemTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: _MusicRankingPager.height(context),
          child: _MusicRankingPager(items: items, onItemTap: onItemTap),
        ),
      ],
    );
  }
}

class _MusicRankingPager extends StatefulWidget {
  const _MusicRankingPager({required this.items, required this.onItemTap});
  const _MusicRankingPager.loading() : items = const [], onItemTap = null;

  static double height(BuildContext context) {
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final double textHeight = (scaler.scale(15) + scaler.scale(12)) * 1.2 + 10;
    return 4 +
        MusicRankingSection._columnSize *
            (math.max(_RankingCardRow.coverSize, textHeight) +
                2 * _RankingCardRow.verticalPadding);
  }

  final List<_ChartRow> items;
  final ValueChanged<int>? onItemTap;

  @override
  State<_MusicRankingPager> createState() => _MusicRankingPagerState();
}

class _MusicRankingPagerState extends State<_MusicRankingPager> {
  final PageController _controller = PageController(viewportFraction: .89);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const int rows = MusicRankingSection._columnSize;
    final bool loading = widget.items.isEmpty;
    return PageView.builder(
      controller: _controller,
      padEnds: false,
      physics: loading ? const NeverScrollableScrollPhysics() : null,
      itemCount: loading ? 2 : (widget.items.length + rows - 1) ~/ rows,
      itemBuilder: (context, page) {
        final int start = page * rows;
        final int count = loading
            ? rows
            : math.min(rows, widget.items.length - start);
        return Padding(
          padding: const EdgeInsets.only(right: 12),
          child: Align(
            alignment: Alignment.topLeft,
            child: GroupCard(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (int i = start; i < start + count; i++)
                      _RankingCardRow(
                        item: loading ? null : widget.items[i],
                        onTap: loading ? null : () => widget.onItemTap!(i),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RankingCardRow extends StatelessWidget {
  const _RankingCardRow({required this.item, required this.onTap});

  static const double coverSize = 52;
  static const double verticalPadding = 6;

  final _ChartRow? item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final _ChartRow? song = item;
    Widget placeholder(double width, double height) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
      ),
    );
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          10,
          verticalPadding,
          14,
          verticalPadding,
        ),
        child: Row(
          children: [
            if (song == null)
              placeholder(coverSize, coverSize)
            else
              _RankingCover(item: song, size: coverSize),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (song == null)
                    placeholder(160, 14)
                  else
                    Text(
                      song.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 15,
                        height: 1.2,
                        fontWeight: FontWeight.w500,
                        color: colors.onSurface,
                      ),
                    ),
                  const SizedBox(height: 8),
                  if (song == null)
                    placeholder(86, 11)
                  else
                    Text(
                      song.author,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 12,
                        height: 1.2,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MusicRankingDesktopPager extends StatefulWidget {
  const _MusicRankingDesktopPager({
    required this.items,
    required this.startRank,
    required this.onItemTap,
  });

  final List<_ChartRow> items;
  final int startRank;
  final ValueChanged<int> onItemTap;

  @override
  State<_MusicRankingDesktopPager> createState() =>
      _MusicRankingDesktopPagerState();
}

class _MusicRankingDesktopPagerState extends State<_MusicRankingDesktopPager> {
  late final PageController _pageController;
  bool _isHovering = false;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final List<List<List<_ChartRow>>> pages = _buildPages(widget.items);
    if (pages.isEmpty) {
      return const SizedBox.shrink();
    }

    final bool canPage = pages.length > 1;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovering = true),
      onExit: (_) => setState(() => _isHovering = false),
      child: Stack(
        children: <Widget>[
          PageView.builder(
            controller: _pageController,
            itemCount: pages.length,
            onPageChanged: (int page) {
              setState(() => _currentPage = page);
            },
            itemBuilder: (BuildContext context, int pageIndex) {
              return _MusicRankingPageGrid(
                columns: pages[pageIndex],
                pageStartIndex:
                    pageIndex * MusicRankingSection._desktopPageSize,
                startRank: widget.startRank,
                onItemTap: widget.onItemTap,
              );
            },
          ),
          if (canPage) ...<Widget>[
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              child: Center(
                child: IgnorePointer(
                  ignoring: !_isHovering,
                  child: AnimatedOpacity(
                    opacity: _isHovering ? 1 : 0,
                    duration: const Duration(milliseconds: 150),
                    child: BarIconButton(
                      icon: Icons.chevron_left_rounded,
                      width: 34,
                      height: 72,
                      iconSize: 34,
                      onPressed: () => _goPrevious(pages.length),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              right: 0,
              top: 0,
              bottom: 0,
              child: Center(
                child: IgnorePointer(
                  ignoring: !_isHovering,
                  child: AnimatedOpacity(
                    opacity: _isHovering ? 1 : 0,
                    duration: const Duration(milliseconds: 150),
                    child: BarIconButton(
                      icon: Icons.chevron_right_rounded,
                      width: 34,
                      height: 72,
                      iconSize: 34,
                      onPressed: () => _goNext(pages.length),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  List<List<List<_ChartRow>>> _buildPages(List<_ChartRow> items) {
    final List<List<List<_ChartRow>>> pages = <List<List<_ChartRow>>>[];

    for (
      int pageStart = 0;
      pageStart < items.length;
      pageStart += MusicRankingSection._desktopPageSize
    ) {
      final int pageEnd = math.min(
        pageStart + MusicRankingSection._desktopPageSize,
        items.length,
      );
      final List<List<_ChartRow>> columns = <List<_ChartRow>>[];

      for (
        int columnStart = pageStart;
        columnStart < pageEnd;
        columnStart += MusicRankingSection._columnSize
      ) {
        final int columnEnd = math.min(
          columnStart + MusicRankingSection._columnSize,
          pageEnd,
        );
        columns.add(items.sublist(columnStart, columnEnd));
      }

      pages.add(columns);
    }

    return pages;
  }

  void _goPrevious(int pageCount) {
    final int targetPage = _currentPage == 0 ? pageCount - 1 : _currentPage - 1;
    _animateToPage(targetPage);
  }

  void _goNext(int pageCount) {
    final int targetPage = _currentPage == pageCount - 1 ? 0 : _currentPage + 1;
    _animateToPage(targetPage);
  }

  void _animateToPage(int page) {
    _pageController.animateToPage(
      page,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }
}

class _MusicRankingPageGrid extends StatelessWidget {
  const _MusicRankingPageGrid({
    required this.columns,
    required this.pageStartIndex,
    required this.startRank,
    required this.onItemTap,
  });

  final List<List<_ChartRow>> columns;
  final int pageStartIndex;
  final int startRank;
  final ValueChanged<int> onItemTap;

  @override
  Widget build(BuildContext context) {
    final List<Widget> children = <Widget>[];

    for (
      int index = 0;
      index < MusicRankingSection._desktopPageColumns;
      index++
    ) {
      if (index > 0) {
        children.add(const SizedBox(width: 30));
      }

      if (index >= columns.length) {
        children.add(const Expanded(child: SizedBox.shrink()));
        continue;
      }

      children.add(
        Expanded(
          child: _MusicRankingColumn(
            items: columns[index],
            startRank:
                startRank +
                pageStartIndex +
                index * MusicRankingSection._columnSize,
            onItemTap: (int localIndex) {
              onItemTap(
                pageStartIndex +
                    index * MusicRankingSection._columnSize +
                    localIndex,
              );
            },
          ),
        ),
      );
    }

    return Row(children: children);
  }
}

class _MusicRankingLoading extends StatelessWidget {
  const _MusicRankingLoading();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        if (AppLayoutScope.of(context) == AppLayout.desktop) {
          return const SizedBox(
            height: 202,
            child: Row(
              children: <Widget>[
                Expanded(child: _MusicRankingLoadingColumn()),
                SizedBox(width: 30),
                Expanded(child: _MusicRankingLoadingColumn()),
                SizedBox(width: 30),
                Expanded(child: _MusicRankingLoadingColumn()),
              ],
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: List<Widget>.generate(2, (int index) {
            return Padding(
              padding: EdgeInsets.only(bottom: index == 1 ? 0 : 18),
              child: const _MusicRankingLoadingGroup(),
            );
          }),
        );
      },
    );
  }
}

class _MusicRankingLoadingGroup extends StatelessWidget {
  const _MusicRankingLoadingGroup();

  static const Color _placeholderColor = Color(0xFFDDE6F2);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: 92,
          height: 16,
          decoration: BoxDecoration(
            color: _placeholderColor,
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: _MusicRankingPager.height(context),
          child: const _MusicRankingPager.loading(),
        ),
      ],
    );
  }
}

class _MusicRankingLoadingColumn extends StatelessWidget {
  const _MusicRankingLoadingColumn();

  static const int itemCount = MusicRankingSection._columnSize;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List<Widget>.generate(itemCount, (int index) {
        return Padding(
          padding: EdgeInsets.only(bottom: index == itemCount - 1 ? 0 : 14),
          child: const _MusicRankingLoadingTile(),
        );
      }),
    );
  }
}

class _MusicRankingLoadingTile extends StatelessWidget {
  const _MusicRankingLoadingTile();

  static const Color _placeholderColor = Color(0xFFDDE6F2);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      child: Row(
        children: <Widget>[
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: _placeholderColor,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  height: 14,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: _placeholderColor,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    Container(
                      width: 52,
                      height: 18,
                      decoration: BoxDecoration(
                        color: _placeholderColor,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Container(
                        height: 10,
                        decoration: BoxDecoration(
                          color: _placeholderColor,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: _placeholderColor,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        ],
      ),
    );
  }
}

class _MusicRankingColumn extends StatelessWidget {
  const _MusicRankingColumn({
    required this.items,
    required this.startRank,
    required this.onItemTap,
  });

  final List<_ChartRow> items;
  final int startRank;
  final ValueChanged<int> onItemTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List<Widget>.generate(items.length, (int index) {
        return Padding(
          padding: EdgeInsets.only(bottom: index == items.length - 1 ? 0 : 14),
          child: _MusicRankingTile(
            item: items[index],
            rank: startRank + index,
            onTap: () => onItemTap(index),
          ),
        );
      }),
    );
  }
}

class _MusicRankingTile extends StatelessWidget {
  const _MusicRankingTile({
    required this.item,
    required this.rank,
    required this.onTap,
  });

  final _ChartRow item;
  final int rank;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;

    return SizedBox(
      height: 54,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Row(
            children: <Widget>[
              _RankingCover(item: item, size: 50),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w400,
                        fontSize: 14,
                        height: 1,
                        letterSpacing: -1.4,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: <Widget>[
                        if (item.tagText.isNotEmpty) ...[
                          _TagBadge(label: item.tagText),
                          const SizedBox(width: 8),
                        ],
                        Expanded(
                          child: Text(
                            item.author,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w500,
                              fontSize: 10,
                              letterSpacing: -0.8,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
            ],
          ),
        ),
      ),
    );
  }
}

class _RankingCover extends StatelessWidget {
  const _RankingCover({required this.item, required this.size});

  final _ChartRow item;
  final double size;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: CommonCachedImage(
        imageUrl: item.coverUrl,
        width: size,
        height: size,
        thumbnailHeight: size,
        fit: BoxFit.cover,
        fallbackIcon: Icons.music_note_rounded,
        iconColor: colorScheme.onSurfaceVariant,
        backgroundColor: colorScheme.surfaceContainerHighest,
      ),
    );
  }
}

class _TagBadge extends StatelessWidget {
  const _TagBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final Color primary = Theme.of(context).colorScheme.primary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        border: Border.all(color: primary.withValues(alpha: 0.35)),
        color: primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: primary,
          fontSize: 10,
          fontWeight: AppLayoutScope.of(context) == AppLayout.desktop
              ? FontWeight.w400
              : FontWeight.w800,
          height: 1,
        ),
      ),
    );
  }
}
