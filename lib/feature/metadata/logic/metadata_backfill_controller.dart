import 'dart:async';

import 'package:bilimusic/common/logger.dart';
import 'package:bilimusic/feature/favorites/logic/favorite_entry_metadata.dart';
import 'package:bilimusic/feature/metadata/data/metadata_cache_repository.dart';
import 'package:bilimusic/feature/metadata/data/metadata_resolver.dart';
import 'package:bilimusic/feature/metadata/domain/metadata.dart';
import 'package:bilimusic/feature/metadata/domain/metadata_backfill_state.dart';
import 'package:bilimusic/feature/metadata/logic/metadata_lookup_service.dart';
import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:bilimusic/feature/player/logic/chapters/chapter_cache_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'metadata_backfill_controller.g.dart';

@Riverpod(keepAlive: true)
class MetadataBackfillController extends _$MetadataBackfillController {
  static const int _maxWorkers = 5;
  static final AppLogger _logger = AppLogger('MetadataBackfill');

  final List<PlayableItem> _pending = <PlayableItem>[];
  final Set<String> _pendingContentIds = <String>{};
  int _activeWorkers = 0;
  bool get _isDraining => _activeWorkers > 0;
  bool _cancelRequested = false;
  int _processed = 0;
  int _total = 0;
  int _matched = 0;

  @override
  MetadataBackfillState build() => const MetadataBackfillState();

  // 加入收藏后入队；命中缓存的行会在 _drain 里被跳过。
  void enqueue(PlayableItem item) {
    if (item.isSpoken ||
        _isCompilation(item) ||
        !item.hasIdentity ||
        !_pendingContentIds.add(item.contentId)) {
      return;
    }
    _pending.add(item);
    _startWorkers();
  }

  // 每次点击都重扫集合：已匹配的跳过，未匹配的入队续扫。
  // 返回本次新入队的数量（0 表示没有需要补齐的）。
  Future<int> backfillMissing(Iterable<PlayableItem> items) async {
    final bool alreadyDraining = _isDraining;
    if (!alreadyDraining) {
      _processed = 0;
      _matched = 0;
      _cancelRequested = false;
    }

    int queued = 0;
    for (final PlayableItem item in items) {
      if (item.isSpoken ||
          _isCompilation(item) ||
          !item.hasIdentity ||
          _pendingContentIds.contains(item.contentId)) {
        continue;
      }
      final Metadata? cached = await ref
          .read(metadataCacheRepositoryProvider)
          .getCachedMetadataByContentId(item.contentId);
      if ((cached?.hasContent ?? false) ||
          !_pendingContentIds.add(item.contentId)) {
        continue;
      }
      _pending.add(item);
      queued++;
    }

    _startWorkers();
    return queued;
  }

  void cancel() {
    if (_isDraining) {
      _cancelRequested = true;
    }
  }

  void _startWorkers() {
    _total = _processed + _pendingContentIds.length;
    while (_activeWorkers < _maxWorkers &&
        _pending.isNotEmpty &&
        !_cancelRequested) {
      _activeWorkers++;
      unawaited(_drain());
    }
    _publish();
  }

  Future<void> _drain() async {
    try {
      while (_pending.isNotEmpty && !_cancelRequested) {
        final PlayableItem item = _pending.removeAt(0);
        if (item.isSpoken || _isCompilation(item)) {
          _pendingContentIds.remove(item.contentId);
          _processed++;
          _publish();
          continue;
        }

        try {
          final MetadataLookupService lookup = ref.read(
            metadataLookupServiceProvider,
          );
          final MetadataCacheRepository repository = ref.read(
            metadataCacheRepositoryProvider,
          );
          final Metadata? cached = await repository
              .getCachedMetadataByContentId(item.contentId);
          if (!(cached?.hasContent ?? false)) {
            final MetadataLookupResult result = await lookup.lookup(
              item: item,
              title: item.lyricSearchTitles.join('\n'),
              fallbackTitle: lookup.defaultSearchKeyword(item),
            );
            if (!_isCompilation(item)) {
              await repository.putCachedMetadata(
                item: item,
                metadata: result.metadata,
              );
              if (result.metadata.hasContent) {
                _matched++;
              }
              ref.invalidate(favoriteEntryMetadataProvider(item.contentId));
            }
          }
        } on Object catch (error) {
          _logger.d('backfill failed for ${item.contentId}: $error');
        }

        _pendingContentIds.remove(item.contentId);
        _processed++;
        _publish();
        if (_pending.isNotEmpty && !_cancelRequested) {
          await Future<void>.delayed(const Duration(milliseconds: 400));
        }
      }
    } finally {
      _activeWorkers--;
      if (!_isDraining) {
        _pendingContentIds.clear();
        _pending.clear();
        _cancelRequested = false;
        _publish();
      }
    }
  }

  bool _isCompilation(PlayableItem item) =>
      ref.read(chapterCacheRepositoryProvider).isCompilation(item);

  void _publish() {
    state = MetadataBackfillState(
      isRunning: _isDraining,
      processed: _processed,
      total: _total,
      matched: _matched,
    );
  }
}
