import 'dart:async';

import 'package:bilimusic/common/components/bar_icon_button.dart';
import 'package:bilimusic/common/util/platform_util.dart';
import 'package:bilimusic/core/window/desktop_app_lifecycle.dart';
import 'package:bilimusic/feature/search/domain/search_state.dart';
import 'package:bilimusic/feature/search/logic/search_controller.dart';
import 'package:bilimusic/feature/search/ui/components/highlight_text.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kubai_icons/line.dart';
import 'package:window_manager/window_manager.dart';

class DesktopTopBar extends ConsumerStatefulWidget {
  const DesktopTopBar({super.key});

  @override
  ConsumerState<DesktopTopBar> createState() => _DesktopTopBarState();
}

class _DesktopTopBarState extends ConsumerState<DesktopTopBar> {
  final LayerLink _searchLayerLink = LayerLink();
  late final TextEditingController _searchController;
  late final FocusNode _searchFocusNode;
  final Window? _window = DesktopAppLifecycle.current?.window;
  ListenerId? _windowListenerId;
  bool _isMaximized = false;
  bool _isDropdownOpen = false;
  Timer? _closeDropdownTimer;
  OverlayEntry? _dropdownEntry;

  @override
  void initState() {
    super.initState();
    _windowListenerId = _window?.addListener((WindowEvent event) {
      if (event is WindowMaximizedEvent || event is WindowRestoredEvent) {
        _syncWindowState();
      }
    });
    _isMaximized = _window?.isMaximized ?? false;
    _searchController = TextEditingController();
    _searchFocusNode = FocusNode()..addListener(_handleFocusChanged);
  }

  @override
  void dispose() {
    _closeDropdownTimer?.cancel();
    _removeDropdown();
    _searchFocusNode
      ..removeListener(_handleFocusChanged)
      ..dispose();
    _searchController.dispose();
    final ListenerId? listenerId = _windowListenerId;
    if (listenerId != null) {
      _window?.removeListener(listenerId);
    }
    super.dispose();
  }

  void _handleFocusChanged() {
    if (_searchFocusNode.hasFocus) {
      _closeDropdownTimer?.cancel();
      _showDropdown();
      return;
    }

    _scheduleDropdownClose();
  }

  void _scheduleDropdownClose() {
    _closeDropdownTimer?.cancel();
    _closeDropdownTimer = Timer(const Duration(milliseconds: 160), () {
      if (mounted && !_searchFocusNode.hasFocus) {
        _removeDropdown();
      }
    });
  }

  void _showDropdown() {
    _closeDropdownTimer?.cancel();
    if (_isDropdownOpen) {
      _dropdownEntry?.markNeedsBuild();
      return;
    }

    final OverlayState? overlay = Overlay.maybeOf(context);
    if (overlay == null) {
      return;
    }

    _dropdownEntry = OverlayEntry(
      builder: (BuildContext context) {
        return _DesktopSearchDropdownEntry(
          layerLink: _searchLayerLink,
          onRequestClose: _removeDropdown,
          onTapInside: () => _closeDropdownTimer?.cancel(),
          onTapOutside: () {
            FocusScope.of(this.context).unfocus();
            _removeDropdown();
          },
          onSubmitKeyword: _submitSearch,
        );
      },
    );
    overlay.insert(_dropdownEntry!);
    _isDropdownOpen = true;
  }

  void _removeDropdown() {
    _dropdownEntry?.remove();
    _dropdownEntry = null;
    _isDropdownOpen = false;
  }

  Future<void> _submitSearch([String? value]) async {
    final SearchPageController controller = ref.read(
      searchPageControllerProvider.notifier,
    );
    await controller.submitSearch(value);
    if (!mounted) {
      return;
    }

    _searchFocusNode.unfocus();
    _removeDropdown();
    if (GoRouterState.of(context).uri.path != '/search') {
      context.push('/search');
    }
  }

  void _syncWindowState() {
    final bool isMaximized = _window?.isMaximized ?? false;
    if (!mounted || isMaximized == _isMaximized) {
      return;
    }

    setState(() {
      _isMaximized = isMaximized;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final SearchState state = ref.watch(searchPageControllerProvider);

    if (_searchController.text != state.query) {
      _searchController.value = TextEditingValue(
        text: state.query,
        selection: TextSelection.collapsed(offset: state.query.length),
      );
    }

    if (_isDropdownOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _dropdownEntry?.markNeedsBuild();
      });
    }

    return SizedBox(
      height: 56,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onPanStart: (_) => _window?.startDragging(),
        child: Row(
          children: <Widget>[
            const SizedBox(width: 16),
            Expanded(
              child: Row(
                children: <Widget>[
                  Expanded(
                    flex: 2,
                    child: CompositedTransformTarget(
                      link: _searchLayerLink,
                      child: _DesktopSearchField(
                        controller: _searchController,
                        focusNode: _searchFocusNode,
                        textStyle: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurface,
                        ),
                        onChanged: (String value) {
                          ref
                              .read(searchPageControllerProvider.notifier)
                              .updateQuery(value);
                          _showDropdown();
                        },
                        onSubmitted: (_) => _submitSearch(),
                        onTap: _showDropdown,
                        onClear: () {
                          _searchController.clear();
                          ref
                              .read(searchPageControllerProvider.notifier)
                              .clearQuery();
                          _showDropdown();
                        },
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onDoubleTap: _toggleMaximize,
                      child: const SizedBox.expand(),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            if (!PlatformUtil.isMacOS) ...[
              Tooltip(
                waitDuration: const Duration(seconds: 1),
                message: '最小化',
                child: BarIconButton(
                  icon: const KubaiLineIcon(KubaiLineIcons.minus),
                  iconSize: 18,
                  onPressed: _window?.minimize,
                ),
              ),
              Tooltip(
                waitDuration: const Duration(seconds: 1),
                message: _isMaximized ? '还原' : '最大化',
                child: BarIconButton(
                  icon: KubaiLineIcon(
                    _isMaximized ? KubaiLineIcons.copy : KubaiLineIcons.square,
                  ),
                  iconSize: 16,
                  onPressed: _toggleMaximize,
                ),
              ),
              Tooltip(
                waitDuration: const Duration(seconds: 1),
                message: '关闭',
                child: BarIconButton(
                  icon: const KubaiLineIcon(KubaiLineIcons.x),
                  iconSize: 18,
                  onPressed: DesktopAppLifecycle.current?.hideWindow,
                ),
              ),
              const SizedBox(width: 8),
            ],
          ],
        ),
      ),
    );
  }

  void _toggleMaximize() {
    final Window? window = _window;
    if (window == null) {
      return;
    }
    if (window.isMaximized) {
      window.unmaximize();
    } else {
      window.maximize();
    }
    _syncWindowState();
  }
}

class _DesktopSearchField extends StatelessWidget {
  const _DesktopSearchField({
    required this.controller,
    required this.focusNode,
    required this.textStyle,
    required this.onChanged,
    required this.onSubmitted,
    required this.onTap,
    required this.onClear,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final TextStyle? textStyle;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onTap;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;

    return SizedBox(
      height: 38,
      child: CupertinoSearchTextField(
        controller: controller,
        focusNode: focusNode,
        style: textStyle,
        onTap: onTap,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        suffixMode: OverlayVisibilityMode.always,
        onSuffixTap: onClear,
        placeholder: '搜索音乐',
        placeholderStyle: theme.textTheme.bodyMedium?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
        backgroundColor: Colors.grey.withValues(alpha: 0.2),
        itemColor: colorScheme.onSurface,
        borderRadius: BorderRadius.circular(12),
        padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 10, 8),
      ),
    );
  }
}

class _DesktopSearchDropdownEntry extends ConsumerWidget {
  const _DesktopSearchDropdownEntry({
    required this.layerLink,
    required this.onRequestClose,
    required this.onTapInside,
    required this.onTapOutside,
    required this.onSubmitKeyword,
  });

  final LayerLink layerLink;
  final VoidCallback onRequestClose;
  final VoidCallback onTapInside;
  final VoidCallback onTapOutside;
  final Future<void> Function([String? value]) onSubmitKeyword;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final SearchState state = ref.watch(searchPageControllerProvider);
    final String query = state.query.trim();
    final bool showSuggestions = query.isNotEmpty;

    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: onTapOutside,
          ),
        ),
        CompositedTransformFollower(
          link: layerLink,
          showWhenUnlinked: false,
          targetAnchor: Alignment.bottomLeft,
          followerAnchor: Alignment.topLeft,
          offset: const Offset(0, 8),
          child: Material(
            color: Colors.transparent,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (_) => onTapInside(),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 540),
                child: _DesktopSearchDropdownCard(
                  state: state,
                  showSuggestions: showSuggestions,
                  onSelectKeyword: (String value) async {
                    onTapInside();
                    await onSubmitKeyword(value);
                  },
                  onClearHistory: () {
                    ref
                        .read(searchPageControllerProvider.notifier)
                        .clearHistory();
                    if (!showSuggestions && state.recentKeywords.isEmpty) {
                      onRequestClose();
                    }
                  },
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DesktopSearchDropdownCard extends StatelessWidget {
  const _DesktopSearchDropdownCard({
    required this.state,
    required this.showSuggestions,
    required this.onSelectKeyword,
    required this.onClearHistory,
  });

  final SearchState state;
  final bool showSuggestions;
  final ValueChanged<String> onSelectKeyword;
  final VoidCallback onClearHistory;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colorScheme.outlineVariant),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: colorScheme.shadow.withValues(alpha: 0.12),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 360),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (showSuggestions)
                Expanded(
                  child: _DesktopSuggestionPane(
                    query: state.query.trim(),
                    suggestions: state.suggestions,
                    isLoadingSuggestions: state.isLoadingSuggestions,
                    onSelectKeyword: onSelectKeyword,
                  ),
                ),
              if (showSuggestions)
                VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: colorScheme.outlineVariant.withValues(alpha: 0.7),
                ),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 280),
                child: _DesktopHistoryPane(
                  recentKeywords: state.recentKeywords,
                  onSelectKeyword: onSelectKeyword,
                  onClearHistory: onClearHistory,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DesktopSuggestionPane extends StatelessWidget {
  const _DesktopSuggestionPane({
    required this.query,
    required this.suggestions,
    required this.isLoadingSuggestions,
    required this.onSelectKeyword,
  });

  final String query;
  final List<String> suggestions;
  final bool isLoadingSuggestions;
  final ValueChanged<String> onSelectKeyword;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextStyle baseTextStyle =
        theme.textTheme.bodyMedium ?? const TextStyle(fontSize: 14);
    final Color hoverColor = colorScheme.primary.withValues(alpha: 0.08);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            height: 36,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '搜索建议',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: isLoadingSuggestions && suggestions.isEmpty
                ? Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: colorScheme.primary,
                      ),
                    ),
                  )
                : suggestions.isEmpty
                ? Align(
                    alignment: Alignment.topLeft,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        '继续输入以获取联想词',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  )
                : ListView.builder(
                    itemCount: suggestions.length,
                    itemBuilder: (BuildContext context, int index) {
                      final String suggestion = suggestions[index];
                      return Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () => onSelectKeyword(suggestion),
                          mouseCursor: SystemMouseCursors.click,
                          hoverColor: hoverColor,
                          // borderRadius: BorderRadius.circular(10),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 8,
                            ),
                            child: Row(
                              children: <Widget>[
                                Expanded(
                                  child: HighlightText(
                                    text: suggestion,
                                    highlight: query,
                                    normalStyle: baseTextStyle.copyWith(
                                      color: colorScheme.onSurface,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    highlightStyle: baseTextStyle.copyWith(
                                      color: colorScheme.primary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _DesktopHistoryPane extends StatelessWidget {
  const _DesktopHistoryPane({
    required this.recentKeywords,
    required this.onSelectKeyword,
    required this.onClearHistory,
  });

  final List<String> recentKeywords;
  final ValueChanged<String> onSelectKeyword;
  final VoidCallback onClearHistory;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final Color hoverColor = colorScheme.primary.withValues(alpha: 0.08);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            height: 36,
            child: Row(
              children: <Widget>[
                Text(
                  '搜索历史',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Spacer(),
                if (recentKeywords.isNotEmpty)
                  TextButton(
                    onPressed: onClearHistory,
                    child: const Text('清空'),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: recentKeywords.isEmpty
                ? Align(
                    alignment: Alignment.topLeft,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        '暂无搜索历史',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ),
                  )
                : ListView.builder(
                    itemCount: recentKeywords.length,
                    itemBuilder: (BuildContext context, int index) {
                      final String item = recentKeywords[index];
                      return Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () => onSelectKeyword(item),
                          mouseCursor: SystemMouseCursors.click,
                          hoverColor: hoverColor,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 8,
                            ),
                            child: Row(
                              children: <Widget>[
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    item,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: colorScheme.onSurface,
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
