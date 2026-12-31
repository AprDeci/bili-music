import 'dart:async';
import 'dart:io';

import 'package:bilimusic/common/logger.dart';
import 'package:bilimusic/common/util/net_util.dart';
import 'package:bilimusic/feature/download/data/download_repository.dart';
import 'package:bilimusic/feature/download/data/download_transport.dart';
import 'package:bilimusic/feature/download/domain/download_task.dart';
import 'package:bilimusic/feature/download/domain/downloaded_track.dart';
import 'package:bilimusic/feature/player/data/bili_player_repository.dart';
import 'package:bilimusic/feature/player/domain/audio_stream_info.dart';
import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:dio/dio.dart';

class DownloadWorker {
  DownloadWorker({
    required this.repository,
    required this.item,
    required this.cancelToken,
    required this.resolve,
    required this.lookupCache,
    required this.onProgress,
    required this.onStatus,
    this.isOffline = NetUtil.isOffline,
  });

  static final _logger = AppLogger('DownloadWorker');
  final DownloadRepository repository;
  final PlayableItem item;
  final CancelToken cancelToken;
  final Future<PlayerLoadResult> Function() resolve;
  final Future<File?> Function(PlayerLoadResult) lookupCache;
  final void Function(int, int) onProgress;
  final void Function(String?) onStatus;
  final Future<bool> Function() isOffline;

  void _check() {
    if (cancelToken.isCancelled) throw cancelToken.cancelError!;
  }

  Future<T> _interruptible<T>(Future<T> future) => Future.any([
    future,
    cancelToken.whenCancel.then<T>((error) => throw error),
  ]);

  Future<void> _waitForNetwork() async {
    try {
      while (await _interruptible(isOffline())) {
        onStatus('等待网络恢复');
        await _interruptible(Future<void>.delayed(const Duration(seconds: 3)));
      }
    } on Object {
      _check();
    }
    onStatus(null);
  }

  Future<DownloadedTrack> run() async {
    final pending = repository.pendingTransfer(item);
    if (pending != null) {
      try {
        return await _save(pending);
      } on Object catch (error) {
        _check();
        final failure = DownloadFailure.from(error);
        if (failure.issue == DownloadIssue.storage) rethrow;
        _log('restore', failure, 0);
        await repository.discardPartial(item);
      }
    }
    PlayerLoadResult? result;
    bool refreshed = false;
    bool checkedCache = false;
    int nextUrl = 0;
    List<String> urls = const [];
    for (int attempt = 1; ; attempt++) {
      _check();
      try {
        final PlayerLoadResult current =
            result ?? await _interruptible<PlayerLoadResult>(resolve());
        result = current;
        _check();
        final stream = current.audioStream;
        if (!checkedCache) {
          checkedCache = true;
          final cached = await _cache(current);
          if (cached != null) return cached;
        }
        urls = <String>{
          stream.streamUrl,
          ...stream.backupUrls,
        }.where((url) => url.isNotEmpty).toList(growable: false);
        if (urls.isEmpty) {
          throw const DownloadFailure(DownloadIssue.unavailable);
        }
        await repository.rememberTransfer(item, stream);
        _check();
        final url = urls[nextUrl++ % urls.length];
        return await _save(stream, url: url, resolved: current.item);
      } on Object catch (error) {
        _check();
        final failure = DownloadFailure.from(error);
        _log(result == null ? 'resolve' : 'transfer', failure, attempt);
        if (attempt >= 4) rethrow;
        final stream = result?.audioStream;
        final hasBackup = stream != null && nextUrl < urls.length;
        if (failure.refreshable && !hasBackup && !refreshed && stream != null) {
          refreshed = true;
          result = null;
          nextUrl = 0;
        } else if (!failure.transient &&
            !(hasBackup &&
                (failure.refreshable ||
                    failure.issue == DownloadIssue.invalidFile))) {
          rethrow;
        }
        if (failure.transient) await _waitForNetwork();
        onStatus('正在重试（$attempt/3）');
        final delay = failure.statusCode == 429
            ? 5000 * attempt
            : hasBackup
            ? 150
            : 500 * (1 << (attempt - 1));
        await _interruptible(
          Future<void>.delayed(Duration(milliseconds: delay)),
        );
        onStatus(null);
      }
    }
  }

  Future<DownloadedTrack?> _cache(PlayerLoadResult result) async {
    final File? file;
    try {
      file = await _interruptible(
        lookupCache(result).timeout(const Duration(seconds: 15)),
      );
    } on Object {
      _check();
      return null;
    }
    if (file == null) return null;
    try {
      return await _save(
        result.audioStream,
        cachedFile: file,
        resolved: result.item,
      );
    } on DownloadFailure catch (failure) {
      if (failure.issue != DownloadIssue.invalidFile) rethrow;
      return null;
    } on FileSystemException {
      if (await file.exists()) rethrow;
      return null;
    }
  }

  Future<DownloadedTrack> _save(
    AudioStreamInfo stream, {
    String? url,
    File? cachedFile,
    PlayableItem? resolved,
  }) async {
    _check();
    final enriched = resolved ?? item;
    final target = enriched.contentId == item.contentId ? enriched : item;
    return repository.downloadTrack(
      item: target,
      stream: stream,
      cachedFile: cachedFile,
      url: url,
      cancelToken: cancelToken,
      onProgress: onProgress,
    );
  }

  static void _log(String stage, DownloadFailure failure, int attempt) {
    _logger.w(
      'download $stage attempt=$attempt issue=${failure.issue.name} status=${failure.statusCode ?? '-'}',
    );
  }

  static DownloadMessage message(Object error) {
    if (error is BiliPlayerException) {
      return error.code == -101 || error.code == -403
          ? DownloadMessage.unauthorized
          : DownloadMessage.unavailable;
    }
    final failure = DownloadFailure.from(error);
    return switch (failure.issue) {
      DownloadIssue.network => DownloadMessage.network,
      DownloadIssue.timeout => DownloadMessage.timeout,
      DownloadIssue.invalidFile => DownloadMessage.invalid,
      DownloadIssue.storage => DownloadMessage.storage,
      DownloadIssue.unavailable => DownloadMessage.unavailable,
      DownloadIssue.unauthorized => DownloadMessage.unauthorized,
      DownloadIssue.unknown => DownloadMessage.unknown,
      DownloadIssue.http => switch (failure.statusCode) {
        401 || 403 => DownloadMessage.unauthorized,
        404 || 410 => DownloadMessage.unavailable,
        429 => DownloadMessage.limited,
        _ => DownloadMessage.server,
      },
    };
  }
}
