import 'package:bilimusic/common/components/cached_image.dart';
import 'package:bilimusic/common/components/car/car_side_panel.dart';
import 'package:bilimusic/common/components/status_view.dart';
import 'package:bilimusic/core/layout/app_layout.dart';
import 'package:bilimusic/feature/metadata/data/lyric_title_segmenter.dart';
import 'package:bilimusic/feature/metadata/domain/metadata_state.dart';
import 'package:bilimusic/feature/metadata/logic/metadata_controller.dart';
import 'package:bilimusic/feature/meting/data/meting_repository.dart';
import 'package:bilimusic/feature/meting/domain/meting_search_item.dart';
import 'package:bilimusic/feature/meting/domain/meting_server.dart';
import 'package:bilimusic/feature/meting/domain/meting_source_rule.dart';
import 'package:bilimusic/feature/meting/logic/meting_source_preference_logic.dart';
import 'package:bilimusic/feature/meting/ui/meting_source_rule_dialog.dart';
import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:bilimusic/feature/player/domain/player_state.dart';
import 'package:bilimusic/feature/player/logic/player_controller.dart';
import 'package:bilimusic/feature/player/logic/utils/player_ui_helpers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// 优先元数据信息-提取信息-原标题
String resolveLyricSearchKeyword({
  required MetadataState metadataState,
  required PlayableItem? item,
}) {
  if (item?.isSpoken ?? false) {
    return '';
  }
  final String metadataKeyword = _metadataSearchKeyword(metadataState, item);
  if (metadataKeyword.isNotEmpty) {
    return metadataKeyword;
  }

  return metadataState.searchKeyword?.trim() ?? item?.title.trim() ?? '';
}

String _metadataSearchKeyword(MetadataState metadataState, PlayableItem? item) {
  final metadata = metadataState.metadata;
  if (metadata == null || metadata.stableId != item?.stableId) {
    return '';
  }

  final String title = metadata.title?.trim() ?? '';
  final String artist = metadata.artist?.trim() ?? '';
  if (title.isNotEmpty && artist.isNotEmpty) {
    return '$title-$artist';
  }
  if (title.isNotEmpty) {
    return title;
  }
  return artist;
}

Future<void> showManualLyricSearchSheet({
  required BuildContext context,
  required String initialKeyword,
  required PlayableItem item,
  VoidCallback? onApplied,
}) async {
  if (AppLayoutScope.of(context) == AppLayout.car) {
    await showCarSidePanel<void>(
      context: context,
      builder: (_) => _LyricSearchSheet(
        initialKeyword: initialKeyword,
        item: item,
        onApplied: onApplied,
        carStyle: true,
      ),
    );
    return;
  }
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
    ),
    builder: (BuildContext context) {
      return _LyricSearchSheet(
        initialKeyword: initialKeyword,
        item: item,
        onApplied: onApplied,
      );
    },
  );
}

class _LyricSearchSheet extends ConsumerStatefulWidget {
  const _LyricSearchSheet({
    required this.initialKeyword,
    required this.item,
    this.onApplied,
    this.carStyle = false,
  });

  final String initialKeyword;
  final PlayableItem item;
  final VoidCallback? onApplied;
  final bool carStyle;

  @override
  ConsumerState<_LyricSearchSheet> createState() => _LyricSearchSheetState();
}

class _LyricSearchSheetState extends ConsumerState<_LyricSearchSheet> {
  late final TextEditingController _controller;
  late final Future<List<String>> _titleWords;
  late String _keywordText = widget.initialKeyword;
  final Map<String, int> _selectedTitleWords = <String, int>{};
  final Map<String, Future<String?>> _pictureFutureCache =
      <String, Future<String?>>{};
  late MetingServer _selectedServer;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialKeyword);
    final PlayerState playerState = ref.read(playerControllerProvider);
    final PlayableItem item = widget.item;
    final bool isCurrentItem =
        playerState.currentItem?.stableId == item.stableId;
    final bool hasMultipleParts =
        (isCurrentItem && playerState.availableParts.length > 1) ||
        (item.page ?? 1) > 1;
    _titleWords = segmentLyricTitles([
      if (isCurrentItem)
        ?resolveCurrentChapter(
          playerState.chapters,
          playerState.position,
        )?.title,
      if (hasMultipleParts) ?item.pageTitle,
      item.title,
    ]);
    _selectedServer = ref
        .read(metingSourcePreferenceLogicProvider)
        .resolve(widget.initialKeyword);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _submitSearch();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isSpoken = ref.watch(
      playerControllerProvider.select(
        (value) => value.currentItem?.isSpoken ?? false,
      ),
    );
    if (isSpoken) {
      return const SizedBox.shrink();
    }
    final MetadataState metadataState = ref.watch(metadataControllerProvider);
    final ThemeData theme = Theme.of(context);
    final EdgeInsets insets = MediaQuery.viewInsetsOf(context);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, insets.bottom + 16),
        child: SizedBox(
          height: widget.carStyle ? null : 420,
          child: Column(
            children: <Widget>[
              _buildSearchBar(theme, isSearching: metadataState.isSearching),
              _buildTitleWords(theme),
              const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      '搜索结果 (${metadataState.searchResults.length})',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _rememberCurrentSource,
                    icon: const Icon(
                      Icons.add_circle_outline_rounded,
                      size: 18,
                    ),
                    label: const Text('添加规则'),
                  ),
                ],
              ),
              Expanded(child: _buildResultList(context, theme, metadataState)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar(ThemeData theme, {required bool isSearching}) {
    final ColorScheme colors = theme.colorScheme;
    final BorderRadius radius = BorderRadius.circular(12);

    return Material(
      color: colors.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Row(
        children: <Widget>[
          PopupMenuButton<MetingServer>(
            initialValue: _selectedServer,
            enabled: !isSearching,
            tooltip: '选择平台：${_selectedServer.label}',
            position: PopupMenuPosition.under,
            borderRadius: radius,
            itemBuilder: (context) => [
              for (final server in MetingServer.values)
                PopupMenuItem(
                  value: server,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      _buildPlatformIcon(server),
                      const SizedBox(width: 8),
                      Text(server.label),
                    ],
                  ),
                ),
            ],
            onSelected: (server) {
              if (server == _selectedServer) {
                return;
              }
              setState(() => _selectedServer = server);
              _submitSearch();
            },
            child: SizedBox(
              width: 56,
              height: 48,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  _buildPlatformIcon(_selectedServer),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 16,
                    color: colors.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
          Container(width: 1, height: 20, color: colors.outlineVariant),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _controller,
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                hintText: '搜索歌词',
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 12),
              ),
              onChanged: _syncTitleWords,
              onSubmitted: (_) => _submitSearch(),
            ),
          ),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _controller,
            builder: (context, value, _) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (value.text.isNotEmpty)
                  IconButton(
                    tooltip: '清空关键词',
                    onPressed: () {
                      _syncTitleWords('');
                      _controller.clear();
                    },
                    icon: const Icon(Icons.close_rounded, size: 18),
                  ),
                Container(width: 1, height: 20, color: colors.outlineVariant),
                TextButton(
                  onPressed: isSearching || value.text.trim().isEmpty
                      ? null
                      : _submitSearch,
                  child: const Text('搜索'),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
    );
  }

  Widget _buildTitleWords(ThemeData theme) {
    final ColorScheme colors = theme.colorScheme;
    return FutureBuilder<List<String>>(
      future: _titleWords,
      builder: (context, snapshot) {
        final List<String> words = snapshot.data ?? const [];
        if (words.isEmpty) {
          return const SizedBox.shrink();
        }
        return Align(
          alignment: AlignmentDirectional.centerStart,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              spacing: 4,
              children: [
                for (final word in words)
                  FilterChip(
                    label: Text(word),
                    labelStyle: theme.textTheme.labelSmall?.copyWith(
                      color: _selectedTitleWords.containsKey(word)
                          ? colors.onSecondaryContainer
                          : colors.onSurfaceVariant,
                    ),
                    selected: _selectedTitleWords.containsKey(word),
                    showCheckmark: false,
                    selectedColor: colors.secondaryContainer,
                    backgroundColor: colors.surfaceContainerLow,
                    side: BorderSide(color: colors.outlineVariant),
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                    visualDensity: widget.carStyle
                        ? VisualDensity.standard
                        : const VisualDensity(vertical: -2),
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    onSelected: (_) => _toggleTitleWord(word),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _toggleTitleWord(String word) {
    final int? start = _selectedTitleWords.remove(word);
    final String text;
    if (start == null) {
      _selectedTitleWords[word] = _keywordText.length;
      text = '$_keywordText$word';
    } else {
      text = _keywordText.replaceRange(start, start + word.length, '');
      _selectedTitleWords.updateAll(
        (_, offset) => offset > start ? offset - word.length : offset,
      );
    }
    setState(() => _keywordText = text);
    _controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  void _syncTitleWords(String text) {
    final String previous = _keywordText;
    _keywordText = text;
    if (_selectedTitleWords.isEmpty || previous == text) {
      return;
    }

    int start = 0;
    while (start < previous.length &&
        start < text.length &&
        previous.codeUnitAt(start) == text.codeUnitAt(start)) {
      start++;
    }
    int oldEnd = previous.length;
    int newEnd = text.length;
    while (oldEnd > start &&
        newEnd > start &&
        previous.codeUnitAt(oldEnd - 1) == text.codeUnitAt(newEnd - 1)) {
      oldEnd--;
      newEnd--;
    }

    setState(() {
      _selectedTitleWords.removeWhere(
        (word, offset) => offset < oldEnd && offset + word.length > start,
      );
      _selectedTitleWords.updateAll(
        (_, offset) => offset >= oldEnd ? offset + newEnd - oldEnd : offset,
      );
    });
  }

  Widget _buildPlatformIcon(MetingServer server) {
    final String filename = switch (server) {
      MetingServer.netease => 'netease.png',
      MetingServer.kugou => 'kugou.png',
      MetingServer.tencent => 'qqmusic.png',
    };
    return Image.asset(
      'assets/icons/png/$filename',
      width: 20,
      height: 20,
      excludeFromSemantics: true,
    );
  }

  Widget _buildResultList(
    BuildContext context,
    ThemeData theme,
    MetadataState metadataState,
  ) {
    if (metadataState.isSearching && metadataState.searchResults.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (metadataState.manualSearchError != null &&
        metadataState.manualSearchError!.isNotEmpty) {
      return StatusView(
        icon: Icons.error_outline_rounded,
        iconColor: theme.colorScheme.error,
        title: '歌词搜索失败',
        description: metadataState.manualSearchError!,
      );
    }

    if (metadataState.searchResults.isEmpty) {
      return const StatusView(icon: Icons.search_off_rounded, title: '没有搜索到结果');
    }

    return ListView.separated(
      itemCount: metadataState.searchResults.length,
      separatorBuilder: (_, _) => const Divider(height: 0),
      itemBuilder: (BuildContext context, int index) {
        final MetingSearchItem item = metadataState.searchResults[index];
        final String title = item.title.trim().isEmpty
            ? '未知歌曲'
            : item.title.trim();
        final String author = item.author.trim().isEmpty
            ? '未知歌手'
            : item.author.trim();
        return _LyricSearchResultTile(
          title: title,
          author: author,
          pictureUrlFuture: _pictureFutureFor(item),
          enabled: !metadataState.isSearching,
          onTap: () => _applyResult(context, item),
        );
      },
    );
  }

  Future<void> _applyResult(BuildContext context, MetingSearchItem item) async {
    final NavigatorState navigator = Navigator.of(context);
    await ref.read(metadataControllerProvider.notifier).applyManualResult(item);
    if (!mounted) {
      return;
    }
    final MetadataState nextState = ref.read(metadataControllerProvider);
    if (nextState.manualSearchError == null ||
        nextState.manualSearchError!.isEmpty) {
      widget.onApplied?.call();
      navigator.pop();
    }
  }

  Future<String?> _loadPictureUrl(MetingSearchItem item) async {
    if (!mounted ||
        (ref.read(playerControllerProvider).currentItem?.isSpoken ?? false)) {
      return null;
    }
    try {
      final String url = await ref
          .read(metingRepositoryProvider)
          .fetchPicture(item, size: 120);
      final String trimmedUrl = url.trim();
      return trimmedUrl.isEmpty ? null : trimmedUrl;
    } on Object {
      return null;
    }
  }

  Future<String?> _pictureFutureFor(MetingSearchItem item) {
    final String cacheKey =
        '${item.server.name}:${item.id}:${item.picId ?? ''}';
    return _pictureFutureCache.putIfAbsent(
      cacheKey,
      () => _loadPictureUrl(item),
    );
  }

  void _submitSearch() {
    final String keyword = _controller.text.trim();
    if (keyword.isEmpty || ref.read(metadataControllerProvider).isSearching) {
      return;
    }
    ref
        .read(metadataControllerProvider.notifier)
        .searchManual(keyword, server: _selectedServer);
  }

  Future<void> _rememberCurrentSource() async {
    final MetingSourceRule? rule = await showMetingSourceRuleDialog(
      context: context,
      initialKeyword: _controller.text.trim(),
      initialServer: _selectedServer,
    );
    if (rule == null || !mounted) {
      return;
    }

    await ref
        .read(metingSourcePreferenceLogicProvider.notifier)
        .upsertRule(keyword: rule.keyword, server: rule.server);
    if (!mounted) {
      return;
    }

    setState(() {
      _selectedServer = rule.server;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('已记住：${rule.keyword} → ${rule.server.label}')),
    );
  }
}

class _LyricSearchResultTile extends StatelessWidget {
  const _LyricSearchResultTile({
    required this.title,
    required this.author,
    required this.pictureUrlFuture,
    required this.enabled,
    required this.onTap,
  });

  final String title;
  final String author;
  final Future<String?> pictureUrlFuture;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      leading: FutureBuilder<String?>(
        future: pictureUrlFuture,
        builder: (BuildContext context, AsyncSnapshot<String?> snapshot) {
          return CommonCachedImage(
            imageUrl: snapshot.data,
            width: 44,
            height: 44,
            borderRadius: BorderRadius.circular(8),
            fallbackIcon: Icons.music_note_rounded,
            backgroundColor: colors.surfaceContainerHigh,
            iconColor: colors.onSurfaceVariant,
            iconSize: 20,
          );
        },
      ),
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      titleTextStyle: theme.textTheme.bodyMedium?.copyWith(
        fontWeight: FontWeight.w600,
      ),
      subtitle: Text(author, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitleTextStyle: theme.textTheme.bodySmall?.copyWith(
        color: colors.onSurfaceVariant,
      ),
      trailing: Icon(
        Icons.chevron_right_rounded,
        size: 18,
        color: colors.onSurfaceVariant,
      ),
      onTap: enabled ? onTap : null,
    );
  }
}
