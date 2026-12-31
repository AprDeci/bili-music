import 'package:bilimusic/common/components/login_required.dart';
import 'package:bilimusic/common/components/status_view.dart';
import 'package:bilimusic/core/bili/session/bili_session_controller.dart';
import 'package:bilimusic/feature/up/domain/up_page_state.dart';
import 'package:bilimusic/feature/up/logic/up_page_controller.dart';
import 'package:bilimusic/feature/up/ui/components/up_collection_list.dart';
import 'package:bilimusic/feature/up/ui/components/up_profile_header.dart';
import 'package:bilimusic/feature/up/ui/components/up_profile_theme.dart';
import 'package:bilimusic/feature/up/ui/components/up_video_list.dart';
import 'package:bilimusic/feature/up/ui/components/up_video_playback.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kubai_icons/line.dart';

class UpPage extends ConsumerStatefulWidget {
  const UpPage({super.key, required this.mid});

  final int mid;

  @override
  ConsumerState<UpPage> createState() => _UpPageState();
}

class _UpPageState extends ConsumerState<UpPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController = TabController(
    length: 2,
    vsync: this,
  );

  @override
  void initState() {
    super.initState();
    _tabController.addListener(_handleTabChange);
  }

  @override
  void dispose() {
    _tabController.removeListener(_handleTabChange);
    _tabController.dispose();
    super.dispose();
  }

  void _handleTabChange() {
    if (_tabController.indexIsChanging) {
      return;
    }
    ref
        .read(upPageControllerProvider(widget.mid).notifier)
        .selectTab(
          _tabController.index == 0 ? UpPageTab.videos : UpPageTab.collections,
        );
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final Brightness statusBarIconBrightness =
        colorScheme.surface.computeLuminance() > 0.5
        ? Brightness.dark
        : Brightness.light;

    // 登陆提示
    if (!(ref.watch(biliSessionControllerProvider)?.isLoggedIn ?? false)) {
      return Scaffold(
        backgroundColor: colorScheme.surface,
        appBar: AppBar(
          leading: IconButton(
            icon: const KubaiLineIcon(KubaiLineIcons.arrowLeft),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ),
        body: const LoginRequiredView(description: 'UP 主空间需要登录 B 站账号'),
      );
    }

    final AsyncValue<UpPageState> state = ref.watch(
      upPageControllerProvider(widget.mid),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: statusBarIconBrightness,
        statusBarBrightness: statusBarIconBrightness == Brightness.dark
            ? Brightness.light
            : Brightness.dark,
      ),
      child: UpProfileTheme(
        avatarUrl: state.asData?.value.profile?.avatarUrl,
        child: Scaffold(
          body: SafeArea(
            top: false,
            bottom: false,
            child: state.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (Object error, StackTrace stackTrace) => StatusView(
                icon: KubaiLineIcons.circleAlert,
                iconColor: colorScheme.error,
                title: 'UP 主空间加载失败',
                onRetry: () =>
                    ref.invalidate(upPageControllerProvider(widget.mid)),
              ),
              data: (UpPageState data) {
                final int nextIndex = data.selectedTab == UpPageTab.videos
                    ? 0
                    : 1;
                if (_tabController.index != nextIndex) {
                  _tabController.index = nextIndex;
                }
                return UpVideoPlayback(
                  mid: widget.mid,
                  builder: (isPreparing, play) => NestedScrollView(
                    headerSliverBuilder:
                        (BuildContext context, bool innerBoxIsScrolled) {
                          return <Widget>[
                            SliverToBoxAdapter(
                              child: AnnotatedRegion<SystemUiOverlayStyle>(
                                value: SystemUiOverlayStyle.light.copyWith(
                                  statusBarColor: Colors.transparent,
                                ),
                                child: UpProfileHeader(
                                  profile: data.profile,
                                  error: data.profileError,
                                  isPreparing: isPreparing,
                                  onPlayAll:
                                      data.videos.isEmpty || data.isRefreshing
                                      ? null
                                      : () => play(),
                                ),
                              ),
                            ),
                            UpPinnedTabs(controller: _tabController),
                          ];
                        },
                    body: MediaQuery.removePadding(
                      context: context,
                      removeTop: true,
                      child: TabBarView(
                        controller: _tabController,
                        children: <Widget>[
                          UpVideoList(
                            mid: widget.mid,
                            items: data.videos,
                            isLoadingMore: data.isLoadingVideosMore,
                            hasMore: data.hasMoreVideos,
                            error: data.videoError,
                            loadMoreError: data.videoLoadMoreError,
                            isPreparing: isPreparing,
                            onPlay: (item) => play(startItem: item),
                          ),
                          UpCollectionList(
                            mid: widget.mid,
                            ownerName: data.profile?.name ?? '',
                            items: data.collections,
                            isLoadingMore: data.isLoadingCollectionsMore,
                            hasMore: data.hasMoreCollections,
                            error: data.collectionError,
                            loadMoreError: data.collectionLoadMoreError,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class UpPinnedTabs extends StatelessWidget {
  const UpPinnedTabs({super.key, required this.controller});

  final TabController controller;

  @override
  Widget build(BuildContext context) {
    final double safeTop = MediaQuery.paddingOf(context).top;
    final tabs = TabBar(
      controller: controller,
      tabs: const <Widget>[
        Tab(text: '投稿'),
        Tab(text: '合集'),
      ],
    );
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final double distanceToTop =
            constraints.viewportMainAxisExtent -
            constraints.remainingPaintExtent;
        return SliverPersistentHeader(
          pinned: true,
          delegate: _PinnedTabBarDelegate(
            topInset: (safeTop - distanceToTop).clamp(0.0, safeTop),
            child: tabs,
          ),
        );
      },
    );
  }
}

class _PinnedTabBarDelegate extends SliverPersistentHeaderDelegate {
  const _PinnedTabBarDelegate({required this.topInset, required this.child});

  final double topInset;
  final Widget child;

  @override
  double get minExtent => kTextTabBarHeight + topInset;

  @override
  double get maxExtent => minExtent;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return ColoredBox(
      color: Theme.of(context).colorScheme.surface,
      child: Padding(
        padding: EdgeInsets.only(top: topInset),
        child: SizedBox.expand(child: child),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _PinnedTabBarDelegate oldDelegate) {
    return oldDelegate.child != child || oldDelegate.topInset != topInset;
  }
}
