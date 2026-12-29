import 'package:bilimusic/common/components/cached_image.dart';
import 'package:bilimusic/common/components/group_card.dart';
import 'package:bilimusic/feature/favorites/logic/favorite_entry_metadata.dart';
import 'package:bilimusic/feature/fm/logic/fm_controller.dart';
import 'package:bilimusic/feature/fm/ui/components/fm_artwork.dart';
import 'package:bilimusic/feature/metadata/domain/metadata.dart';
import 'package:bilimusic/feature/metadata/domain/metadata_state.dart';
import 'package:bilimusic/feature/metadata/logic/metadata_controller.dart';
import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:bilimusic/feature/player/logic/player_controller.dart';
import 'package:bilimusic/router/util/player_navigation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class FmCard extends ConsumerStatefulWidget {
  const FmCard({super.key, this.car = false});

  final bool car;

  @override
  ConsumerState<FmCard> createState() => _FmCardState();
}

class _FmCardState extends ConsumerState<FmCard> with WidgetsBindingObserver {
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = TickerMode.valuesOf(context).enabled;
    if (visible && !_visible) {
      ref.read(fmControllerProvider.notifier).checkSession();
    }
    _visible = visible;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(fmControllerProvider.notifier).checkSession();
    }
  }

  @override
  Widget build(BuildContext context) {
    final car = widget.car;
    final FmState state = ref.watch(fmControllerProvider);
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final PlayableItem? track = state.track;

    Metadata? metadata;
    String? previewCover;
    if (track != null && state.active) {
      metadata = ref.watch(
        metadataControllerProvider.select(
          (MetadataState data) =>
              data.stableId == track.stableId ? data.metadata : null,
        ),
      );
    } else if (track != null) {
      final cached = ref.watch(favoriteEntryMetadataProvider(track.contentId));
      metadata = cached.asData?.value;
      if (!cached.isLoading &&
          (metadata?.albumArtUrl?.trim().isEmpty ?? true)) {
        previewCover = ref.watch(fmPreviewCoverProvider(track)).asData?.value;
      }
    }

    final String scrapedArtwork =
        previewCover ?? metadata?.albumArtUrl?.trim() ?? '';
    final String coverUrl = scrapedArtwork.isNotEmpty
        ? scrapedArtwork
        : track?.coverUrl.trim() ?? '';

    final String title = metadata?.title?.trim() ?? '';
    final String artist = metadata?.artist?.trim() ?? '';
    final String trackTitle = title.isEmpty
        ? track?.lyricSearchTitles.firstOrNull ?? ''
        : artist.isEmpty
        ? title
        : '$title - $artist';

    final bool loading = state.busy && !state.playing;
    final String label = loading
        ? '正在寻找音乐…'
        : trackTitle.isNotEmpty
        ? trackTitle
        : '发现你可能喜欢的音乐';

    final Duration fade = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 300);

    void start() => ref.read(fmControllerProvider.notifier).start();

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double available = constraints.maxWidth;
        final double width = ((available - 12) / 2)
            .clamp(160.0, car ? 240.0 : 190.0)
            .clamp(0.0, available);
        final double scale = width / 290;
        final double coverWidth = 260 * scale;
        final double coverHeight = 242 * scale;
        final Color ink = theme.brightness == Brightness.light
            ? Colors.black
            : colors.onSurface;
        return Align(
          alignment: Alignment.topLeft,
          heightFactor: 1,
          child: SizedBox(
            width: width,
            child: GroupCard(
              radius: 32 * scale,
              child: InkWell(
                onTap: state.playing
                    ? () => openPlayerPage(context)
                    : loading
                    ? null
                    : start,
                child: Padding(
                  padding: EdgeInsets.all(15 * scale),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(20 * scale),
                        child: SizedBox(
                          width: coverWidth,
                          height: coverHeight,
                          child: AnimatedSwitcher(
                            duration: fade,
                            child: coverUrl.isEmpty
                                ? FmArtwork(size: coverWidth)
                                : CommonCachedImage(
                                    key: ValueKey(coverUrl),
                                    imageUrl: coverUrl,
                                    width: coverWidth,
                                    height: coverHeight,
                                    placeholder: FmArtwork(size: coverWidth),
                                  ),
                          ),
                        ),
                      ),
                      SizedBox(height: 11 * scale),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 3 * scale),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              height: 29 * scale,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxWidth: 345 * scale,
                                  ),
                                  child: Text(
                                    label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(
                                          fontSize: 23 * scale,
                                          height: 1.25,
                                          fontWeight: FontWeight.w500,
                                          color: ink,
                                        ),
                                  ),
                                ),
                              ),
                            ),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '私人 FM',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.headlineLarge
                                        ?.copyWith(
                                          fontSize: 34 * scale,
                                          height: 1.15,
                                          fontWeight: FontWeight.w900,
                                          color: ink,
                                        ),
                                  ),
                                ),
                                _FmPlayButton(
                                  playing: state.playing,
                                  hasSession: state.hasSession,
                                  loading: loading,
                                  scale: scale,
                                  onStart: start,
                                  onPause: () => ref
                                      .read(playerControllerProvider.notifier)
                                      .pause(),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _FmPlayButton extends StatelessWidget {
  const _FmPlayButton({
    required this.playing,
    required this.hasSession,
    required this.loading,
    required this.scale,
    required this.onStart,
    required this.onPause,
  });

  final bool playing;
  final bool hasSession;
  final bool loading;
  final double scale;
  final VoidCallback onStart;
  final VoidCallback onPause;

  @override
  Widget build(BuildContext context) {
    final String tooltip = playing
        ? '暂停'
        : hasSession
        ? '继续播放'
        : '开始播放';

    return IconButton.filled(
      tooltip: tooltip,
      style: IconButton.styleFrom(
        minimumSize: Size.zero,
        fixedSize: Size(48, 34) * (scale / .65).clamp(1.0, 1.25),
        shape: const StadiumBorder(),
        backgroundColor: const Color(0xFF00FFC2),
        foregroundColor: Colors.black,
        padding: EdgeInsets.zero,
      ),
      onPressed: playing
          ? onPause
          : loading
          ? null
          : onStart,
      icon: loading
          ? const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(
              playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
              size: 22,
            ),
    );
  }
}
