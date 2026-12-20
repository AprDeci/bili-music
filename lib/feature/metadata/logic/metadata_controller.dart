import 'dart:async';

import 'package:bilimusic/common/logger.dart';
import 'package:bilimusic/feature/favorites/logic/favorites_controller.dart';
import 'package:bilimusic/feature/metadata/data/metadata_cache_repository.dart';
import 'package:bilimusic/feature/metadata/data/metadata_resolver.dart';
import 'package:bilimusic/feature/metadata/domain/metadata.dart';
import 'package:bilimusic/feature/metadata/domain/metadata_state.dart';
import 'package:bilimusic/feature/metadata/logic/metadata_lookup_service.dart';
import 'package:bilimusic/feature/metadata/logic/metadata_query_context.dart';
import 'package:bilimusic/feature/meting/data/meting_repository.dart';
import 'package:bilimusic/feature/meting/domain/meting_search_item.dart';
import 'package:bilimusic/feature/meting/domain/meting_search_response.dart';
import 'package:bilimusic/feature/meting/domain/meting_server.dart';
import 'package:bilimusic/feature/meting/logic/meting_source_preference_logic.dart';
import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:bilimusic/feature/player/domain/player_state.dart';
import 'package:bilimusic/feature/player/logic/display/player_display_metadata.dart';
import 'package:bilimusic/feature/player/logic/lyrics/lyric_calibration.dart';
import 'package:bilimusic/feature/player/logic/lyrics/player_subtitle_controller.dart';
import 'package:bilimusic/feature/player/logic/player_controller.dart';
import 'package:bilimusic/feature/player/logic/chapters/chapter_cache_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'metadata_controller.g.dart';

@Riverpod(keepAlive: true)
class MetadataController extends _$MetadataController {
  final AppLogger _logger = AppLogger('MetadataController');

  late final MetadataLookupService _lookupService = ref.read(
    metadataLookupServiceProvider,
  );

  int _generation = 0;
  Metadata? _calibrating;
  Future<bool>? _calibration;

  @override
  MetadataState build() {
    ref.listen(playerSubtitleControllerProvider, (previous, next) {
      if (next.tracks.isNotEmpty && previous?.tracks != next.tracks) {
        _tryAutoCalibration();
      }
    });
    ref.listen<PlayerState>(playerControllerProvider, (
      PlayerState? previous,
      PlayerState next,
    ) {
      final MetadataQueryContext? previousContext = _queryContextOf(previous);
      final MetadataQueryContext? nextContext = _queryContextOf(next);
      if (previousContext == null || nextContext == null) {
        if (previousContext == null && nextContext == null) {
          return;
        }
        unawaited(_loadCurrentItemMetadata());
        return;
      }
      if (previousContext.matches(nextContext)) {
        return;
      }
      unawaited(_loadCurrentItemMetadata());
    });
    final PlayerState playerState = ref.read(playerControllerProvider);
    final PlayableItem? item = playerState.currentItem;
    final bool canLookup = _queryContextOf(playerState) != null;
    if (canLookup) {
      final int generation = _generation;
      unawaited(
        Future<void>.microtask(() async {
          if (ref.mounted && generation == _generation) {
            await _loadCurrentItemMetadata();
          }
        }),
      );
    }
    return MetadataState(stableId: item?.stableId, isLoading: canLookup);
  }

  Future<void> retryCurrent() async {
    final PlayerState playerState = ref.read(playerControllerProvider);
    await _loadForState(playerState, ignoreCache: true);
  }

  void _tryAutoCalibration() {
    final metadata = state.metadata;
    if (metadata == null ||
        metadata.lyricOffsetResolved ||
        metadata.lyricOffsetMs != 0) {
      return;
    }
    final subtitles = ref.read(playerSubtitleControllerProvider);
    if (!subtitles.tracks.any((track) => !track.isTranslated)) return;
    unawaited(_autoCalibrate());
  }

  Future<void> _autoCalibrate() async {
    try {
      await calibrateOffset();
    } on Object catch (error) {
      _logger.e('automatic lyric calibration failed', error);
    }
  }

  Future<bool> calibrateOffset() async {
    final metadata = state.metadata;
    final lyrics = resolveDisplayLyrics(metadata);
    if (metadata == null ||
        lyrics == null ||
        ref.read(playerSubtitleControllerProvider).stableId !=
            metadata.stableId) {
      return false;
    }
    if (identical(_calibrating, metadata) && _calibration != null) {
      return _calibration!;
    }
    _calibrating = metadata;
    final pending = _calibrate(metadata, lyrics, _generation);
    _calibration = pending;
    try {
      return await pending;
    } finally {
      if (identical(_calibration, pending)) {
        _calibration = null;
        _calibrating = null;
      }
    }
  }

  Future<bool> _calibrate(
    Metadata metadata,
    String lyrics,
    int generation,
  ) async {
    final lines = await ref
        .read(playerSubtitleControllerProvider.notifier)
        .calibrationLines();
    if (!ref.mounted ||
        generation != _generation ||
        !identical(state.metadata, metadata) ||
        lines.isEmpty ||
        ref.read(playerControllerProvider).currentItem?.stableId !=
            metadata.stableId) {
      return false;
    }
    final target = calibratedLyricOffsetMs(lyrics, lines);
    if (target == null) return false;
    final delta = target - resolveDisplayLyricOffsetMs(metadata);
    if (delta != 0 || !metadata.lyricOffsetResolved) await adjustOffset(delta);
    return true;
  }

  Future<void> adjustOffset(int deltaMs) async {
    final PlayerState playerState = ref.read(playerControllerProvider);
    final PlayableItem? item = playerState.currentItem;
    final String? stableId = item?.stableId;
    final Metadata? metadata = state.metadata;
    if (item == null || item.isSpoken || state.stableId != stableId) {
      return;
    }
    if (metadata == null || metadata.stableId != stableId) {
      return;
    }

    final Metadata updatedMetadata = metadata.copyWith(
      lyricOffsetMs: metadata.lyricOffsetMs + deltaMs,
      lyricOffsetResolved: true,
      updatedAt: DateTime.now(),
    );
    state = state.copyWith(metadata: updatedMetadata);
    await _saveCacheIfEligible(
      item: item,
      metadata: updatedMetadata,
      context: _activeContext,
    );
  }

  Future<void> resetOffset() async {
    final PlayerState playerState = ref.read(playerControllerProvider);
    final PlayableItem? item = playerState.currentItem;
    final String? stableId = item?.stableId;
    final Metadata? metadata = state.metadata;
    if (item == null || item.isSpoken || state.stableId != stableId) {
      return;
    }
    if (metadata == null || metadata.stableId != stableId) {
      return;
    }

    final Metadata updatedMetadata = metadata.copyWith(
      lyricOffsetMs: 0,
      lyricOffsetResolved: true,
      updatedAt: DateTime.now(),
    );
    state = state.copyWith(metadata: updatedMetadata);
    await _saveCacheIfEligible(
      item: item,
      metadata: updatedMetadata,
      context: _activeContext,
    );
  }

  Future<void> searchManual(String keyword, {MetingServer? server}) async {
    final PlayerState playerState = ref.read(playerControllerProvider);
    final PlayableItem? item = playerState.currentItem;
    final String? stableId = item?.stableId;
    if (item == null || item.isSpoken || state.stableId != stableId) {
      return;
    }

    final int requestGeneration = _generation;
    final String trimmedKeyword = keyword.trim();
    state = state.copyWith(
      searchKeyword: trimmedKeyword,
      manualSearchError: null,
      isSearching: true,
    );

    try {
      final MetingSearchResponse response = await _searchManually(
        keyword: trimmedKeyword,
        server: server,
      );
      if (!_isActiveRequest(requestGeneration, item, _contextFor(item))) {
        return;
      }
      state = state.copyWith(
        searchKeyword: response.keyword,
        searchResults: response.results,
        manualSearchError: null,
        isSearching: false,
      );
    } on MetingException catch (error) {
      if (!_isActiveRequest(requestGeneration, item, _contextFor(item))) {
        return;
      }
      state = state.copyWith(
        searchKeyword: trimmedKeyword,
        searchResults: const <MetingSearchItem>[],
        manualSearchError: error.message,
        isSearching: false,
      );
    } on Object catch (error) {
      if (!_isActiveRequest(requestGeneration, item, _contextFor(item))) {
        return;
      }
      _logger.e('manual metadata search failed', error);
      state = state.copyWith(
        searchKeyword: trimmedKeyword,
        searchResults: const <MetingSearchItem>[],
        manualSearchError: '搜索失败：$error',
        isSearching: false,
      );
    }
  }

  Future<void> applyManualResult(MetingSearchItem item) async {
    final PlayerState playerState = ref.read(playerControllerProvider);
    final PlayableItem? currentItem = playerState.currentItem;
    final String? stableId = currentItem?.stableId;
    if (currentItem == null ||
        currentItem.isSpoken ||
        state.stableId != stableId) {
      return;
    }
    final MetadataQueryContext context = _contextFor(currentItem);

    final int requestGeneration = ++_generation;
    state = state.copyWith(
      manualSearchError: null,
      isSearching: true,
      isLoading: false,
    );

    try {
      final Metadata metadata = await _lookupService
          .buildMetadataFromSearchItem(
            item: currentItem,
            searchItem: item,
            isActive: () =>
                _isActiveRequest(requestGeneration, currentItem, context),
          );
      if (!_isActiveRequest(requestGeneration, currentItem, context)) {
        return;
      }
      final Metadata withOffset = _withChapterOffset(metadata, context);
      state = state.copyWith(
        metadata: withOffset,
        errorMessage: null,
        manualSearchError: null,
        isSearching: false,
        hasSearched: true,
      );
      await _saveCacheIfEligible(
        item: currentItem,
        metadata: withOffset,
        context: context,
      );
      if (ref.mounted && identical(state.metadata, withOffset)) {
        _tryAutoCalibration();
      }
    } on MetingException catch (error) {
      if (!_isActiveRequest(requestGeneration, currentItem, context)) {
        return;
      }
      state = state.copyWith(
        manualSearchError: error.message,
        isSearching: false,
      );
    } on Object catch (error) {
      if (!_isActiveRequest(requestGeneration, currentItem, context)) {
        return;
      }
      _logger.e('apply manual metadata result failed', error);
      state = state.copyWith(
        manualSearchError: '歌词加载失败：$error',
        isSearching: false,
      );
    }
  }

  Future<void> _loadCurrentItemMetadata() async {
    final PlayerState playerState = ref.read(playerControllerProvider);
    await _loadForState(playerState);
  }

  Future<void> _loadForState(
    PlayerState playerState, {
    bool ignoreCache = false,
  }) async {
    final int requestGeneration = ++_generation;
    final PlayableItem? item = playerState.currentItem;
    final MetadataQueryContext? context = _queryContextOf(playerState);
    if (item == null || context == null) {
      if (item != null) {
        _logger.d(
          '[BM] ${item.stableId} 跳过：${item.isSpoken ? '听书' : '播放源未就绪'}',
        );
      }
      _activeContext = null;
      state = MetadataState(stableId: item?.stableId);
      return;
    }

    final String stableId = item.stableId;
    final String trace =
        '[BM] $stableId page=${item.page ?? 1} chapterMs=${context.chapterStartMs ?? '-'}';
    _activeContext = context;
    if (!context.hasChapter &&
        ref.read(chapterCacheRepositoryProvider).isCompilation(item)) {
      _logger.d('$trace 跳过：合集未定位到章节');
      state = MetadataState(stableId: stableId);
      return;
    }
    state = MetadataState(stableId: stableId, isLoading: true);

    if (!ignoreCache) {
      final Metadata? cached = await ref
          .read(metadataCacheRepositoryProvider)
          .getCachedMetadata(
            item: item,
            chapterStartMs: context.chapterStartMs,
          );
      if (!_isActiveRequest(requestGeneration, item, context)) {
        _logger.d('$trace 跳过：读取缓存期间播放项或请求已变更');
        return;
      }
      if (cached != null) {
        _logger.d(
          '$trace 跳过：命中本地元数据缓存，含歌词=${resolveDisplayLyrics(cached) != null}',
        );
        state = MetadataState(
          stableId: stableId,
          metadata: _withChapterOffset(cached, context),
          hasSearched: true,
        );
        _tryAutoCalibration();
        return;
      }
    }

    _logger.d(
      '$trace ${context.titles.isEmpty
          ? '跳过：标题为空'
          : ignoreCache
          ? '手动重试，绕过缓存'
          : '缓存未命中，开始识别'}',
    );
    try {
      final MetadataLookupResult lookupResult = await _resolve(
        item,
        context,
        requestGeneration,
      );
      if (!_isActiveRequest(requestGeneration, item, context)) {
        return;
      }

      final Metadata metadata = _withChapterOffset(
        lookupResult.metadata,
        context,
      );
      state = MetadataState(
        stableId: stableId,
        metadata: metadata,
        searchKeyword: lookupResult.searchKeyword,
        searchResults: lookupResult.searchResults,
        hasSearched: true,
      );
      await _saveCacheIfEligible(
        item: item,
        metadata: metadata,
        context: context,
      );
      if (ref.mounted && identical(state.metadata, metadata)) {
        _tryAutoCalibration();
      }
    } on MetingException catch (error) {
      if (!_isActiveRequest(requestGeneration, item, context)) {
        return;
      }
      state = MetadataState(
        stableId: stableId,
        errorMessage: error.message,
        searchKeyword: context.defaultKeyword,
        hasSearched: true,
      );
    } on Object catch (error) {
      if (!_isActiveRequest(requestGeneration, item, context)) {
        return;
      }
      _logger.e('load metadata failed', error);
      state = MetadataState(
        stableId: stableId,
        errorMessage: '元信息查询失败：$error',
        searchKeyword: context.defaultKeyword,
        hasSearched: true,
      );
    }
  }

  MetadataQueryContext? _activeContext;

  MetadataQueryContext _contextFor(PlayableItem item) {
    final PlayerState playerState = ref.read(playerControllerProvider);
    if (playerState.currentItem?.stableId != item.stableId) {
      return MetadataQueryContext(
        stableId: item.stableId,
        titles: <String>[
          if (item.pageTitle?.trim().isNotEmpty ?? false)
            item.pageTitle!.trim(),
          if (item.title.trim().isNotEmpty) item.title.trim(),
        ],
        chapterStartMs: null,
      );
    }
    return MetadataQueryContext.fromState(item: item, state: playerState);
  }

  MetadataQueryContext? _queryContextOf(PlayerState? playerState) {
    if (playerState == null ||
        (!playerState.isReady && playerState.audioStream == null)) {
      return null;
    }
    final PlayableItem? item = playerState.currentItem;
    if (item == null || item.isSpoken) {
      return null;
    }
    return MetadataQueryContext.fromState(item: item, state: playerState);
  }

  Metadata _withChapterOffset(Metadata metadata, MetadataQueryContext context) {
    if (!context.hasChapter) {
      return metadata;
    }
    return metadata.copyWith(lyricBaseOffsetMs: context.lyricBaseOffsetMs);
  }

  bool _isActiveRequest(
    int requestGeneration,
    PlayableItem item,
    MetadataQueryContext context,
  ) {
    if (!ref.mounted || requestGeneration != _generation) {
      return false;
    }
    final PlayerState playerState = ref.read(playerControllerProvider);
    final PlayableItem? currentItem = playerState.currentItem;
    if (currentItem == null || currentItem.isSpoken) {
      return false;
    }
    if (currentItem.stableId != item.stableId ||
        currentItem.kind != item.kind ||
        currentItem.collectionId != item.collectionId ||
        state.stableId != item.stableId) {
      return false;
    }
    return MetadataQueryContext.fromState(
      item: currentItem,
      state: playerState,
    ).matches(context);
  }

  Future<void> _saveCacheIfEligible({
    required PlayableItem item,
    required Metadata metadata,
    MetadataQueryContext? context,
  }) async {
    if (!_shouldCacheMetadata(item) ||
        (!(context?.hasChapter ?? false) &&
            ref.read(chapterCacheRepositoryProvider).isCompilation(item))) {
      return;
    }

    await ref
        .read(metadataCacheRepositoryProvider)
        .putCachedMetadata(
          item: item,
          metadata: metadata,
          chapterStartMs: context?.chapterStartMs,
        );
  }

  bool _shouldCacheMetadata(PlayableItem item) {
    if (item.isSpoken) {
      return false;
    }
    return ref
        .read(favoritesControllerProvider)
        .collectionsForItem(item)
        .isNotEmpty;
  }

  MetingServer _resolveServer(String text) {
    return ref.read(metingSourcePreferenceLogicProvider).resolve(text);
  }

  Future<MetingSearchResponse> _searchManually({
    required String keyword,
    MetingServer? server,
  }) async {
    final MetingRepository metingRepository = ref.read(
      metingRepositoryProvider,
    );
    final String trimmedKeyword = keyword.trim();
    return MetingSearchResponse(
      keyword: trimmedKeyword,
      results: await metingRepository.search(
        keyword: trimmedKeyword,
        server: server ?? _resolveServer(trimmedKeyword),
      ),
    );
  }

  Future<MetadataLookupResult> _resolve(
    PlayableItem item,
    MetadataQueryContext context,
    int requestGeneration,
  ) {
    if (context.titles.isNotEmpty) {
      return _lookupService.lookup(
        item: item,
        title: context.lookupTitle,
        fallbackTitle: context.defaultKeyword,
        isActive: () => _isActiveRequest(requestGeneration, item, context),
      );
    }
    return Future.value(
      MetadataLookupResult(
        metadata: Metadata(stableId: item.stableId, updatedAt: DateTime.now()),
        searchKeyword: context.defaultKeyword,
        searchResults: const <MetingSearchItem>[],
      ),
    );
  }
}
