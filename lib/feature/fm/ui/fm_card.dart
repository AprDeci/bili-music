import 'package:bilimusic/common/components/cached_image.dart';
import 'package:bilimusic/feature/favorites/logic/favorite_entry_metadata.dart';
import 'package:bilimusic/feature/fm/logic/fm_controller.dart';
import 'package:bilimusic/feature/fm/ui/components/fm_artwork.dart';
import 'package:bilimusic/feature/home/ui/components/recommendation_card.dart';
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

    return RecommendationCard(
      car: car,
      title: '私人 FM',
      label: label,
      loading: loading,
      playing: state.playing,
      tooltip: state.playing
          ? '暂停'
          : state.hasSession
          ? '继续播放'
          : '开始播放',
      onTap: state.playing
          ? () => openPlayerPage(context)
          : loading
          ? null
          : start,
      onPlay: state.playing
          ? () => ref.read(playerControllerProvider.notifier).pause()
          : loading
          ? null
          : start,
      artwork: (width, height) => AnimatedSwitcher(
        duration: fade,
        child: coverUrl.isEmpty
            ? FmArtwork(size: width)
            : CommonCachedImage(
                key: ValueKey(coverUrl),
                imageUrl: coverUrl,
                width: width,
                height: height,
                placeholder: FmArtwork(size: width),
              ),
      ),
    );
  }
}
