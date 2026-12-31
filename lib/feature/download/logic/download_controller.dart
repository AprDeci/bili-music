import 'dart:async';

import 'package:bilimusic/common/logger.dart';
import 'package:bilimusic/core/bili/session/bili_session.dart';
import 'package:bilimusic/core/bili/session/bili_session_controller.dart';
import 'package:bilimusic/feature/download/data/download_repository.dart';
import 'package:bilimusic/feature/download/domain/download_task.dart';
import 'package:bilimusic/feature/download/domain/downloaded_track.dart';
import 'package:bilimusic/feature/download/logic/download_worker.dart';
import 'package:bilimusic/feature/player/data/bili_player_repository.dart';
import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:bilimusic/feature/player/domain/player_audio_quality_preference.dart';
import 'package:bilimusic/feature/player/logic/playback/audio_cache_provider.dart';
import 'package:bilimusic/feature/player/logic/playback/player_audio_quality_preference_logic.dart';
import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'download_controller.g.dart';

class DownloadState {
  const DownloadState({
    this.tracks = const <DownloadedTrack>[],
    this.tasks = const <String, DownloadTask>{},
    this.totalBytes = 0,
    this.queueRevision = 0,
    this.errorMessage,
  });

  final List<DownloadedTrack> tracks;
  final Map<String, DownloadTask> tasks;
  final int totalBytes;
  final int queueRevision;
  final String? errorMessage;

  bool contains(String contentId) {
    return tracks.any((DownloadedTrack track) => track.contentId == contentId);
  }

  DownloadedTrack? trackFor(String contentId) {
    for (final DownloadedTrack track in tracks) {
      if (track.contentId == contentId) {
        return track;
      }
    }
    return null;
  }

  DownloadTask? taskFor(String contentId) => tasks[contentId];

  int get activeTaskCount => tasks.values.where((task) => task.isActive).length;

  bool get hasActiveTasks => activeTaskCount > 0;

  DownloadState copyWith({
    List<DownloadedTrack>? tracks,
    Map<String, DownloadTask>? tasks,
    int? totalBytes,
    bool progressOnly = false,
  }) {
    return DownloadState(
      tracks: tracks ?? this.tracks,
      tasks: tasks ?? this.tasks,
      totalBytes: totalBytes ?? this.totalBytes,
      queueRevision: tasks == null || progressOnly
          ? queueRevision
          : queueRevision + 1,
      errorMessage: errorMessage,
    );
  }
}

@Riverpod(keepAlive: true)
class DownloadController extends _$DownloadController {
  final AppLogger _logger = AppLogger('DownloadController');
  Future<void> _mutations = Future<void>.value();
  bool _enabled = false;
  final Map<String, CancelToken> _active = {};
  late DownloadRepository _repository;

  int get concurrentDownloads => 2;

  @override
  DownloadState build() {
    try {
      _repository = ref.watch(downloadRepositoryProvider);
      if (!_repository.usesNativeTasks) {
        ref.onDispose(() {
          for (final token in _active.values) {
            token.cancel('pause');
          }
        });
      }
      return _loadState();
    } on Object {
      _logger.w('download queue could not be loaded');
      return const DownloadState(errorMessage: '下载队列读取失败，请重启应用后重试');
    }
  }

  DownloadState _loadState() {
    final List<DownloadedTrack> tracks = _repository.loadAll();
    final Set<String> downloaded = tracks
        .map((track) => track.contentId)
        .toSet();
    final List<DownloadTask> tasks = _repository.loadTasks();
    return DownloadState(
      tracks: tracks,
      totalBytes: _totalBytesOf(tracks),
      tasks: <String, DownloadTask>{
        for (final DownloadTask task in tasks)
          if (!downloaded.contains(task.contentId))
            task.contentId: task.status == DownloadTaskStatus.running
                ? task.copyWith(
                    status: DownloadTaskStatus.queued,
                    receivedBytes: 0,
                    totalBytes: 0,
                  )
                : task,
      },
    );
  }

  Future<void> initialize() async {
    if (state.errorMessage != null) return;
    if (state.tracks.isNotEmpty) {
      await _mutate(() async {
        final valid = <DownloadedTrack>[];
        for (final track in state.tracks) {
          try {
            final current = await _repository.validTrack(track);
            if (current == null) {
              await _repository.forget(track.contentId);
            } else {
              valid.add(current);
            }
          } on Object {
            valid.add(track);
            _logger.w('download verification unavailable');
          }
        }
        if (ref.mounted) {
          state = state.copyWith(
            tracks: valid,
            totalBytes: _totalBytesOf(valid),
          );
        }
      });
    }
    if (!ref.mounted) return;
    _enabled = true;
    _start();
  }

  bool isDownloaded(PlayableItem item) => state.contains(item.contentId);

  Future<bool> download(PlayableItem item) async =>
      await downloadAll(<PlayableItem>[item]) > 0;

  Future<int> downloadAll(List<PlayableItem> items) async {
    final int added = await _mutate(() async {
      final Map<String, DownloadTask> tasks = Map.of(state.tasks);
      final existing = {
        for (final track in state.tracks) track.contentId: track,
      };
      int count = 0;
      for (final PlayableItem item in items) {
        if (!item.hasIdentity || (item.page != null && item.page! <= 0)) {
          if (items.length == 1) throw ArgumentError('歌曲信息无效，无法下载');
          continue;
        }
        if (tasks[item.contentId]?.isActive ?? false) continue;
        if (existing[item.contentId] case final DownloadedTrack track) {
          if (await _repository.validTrack(track) != null) continue;
          await _repository.forget(item.contentId);
          existing.remove(item.contentId);
        }
        tasks.remove(item.contentId);
        tasks[item.contentId] = DownloadTask(item: item);
        count++;
      }
      if (count > 0) {
        if (existing.length != state.tracks.length) {
          final tracks = existing.values.toList();
          state = state.copyWith(
            tracks: tracks,
            totalBytes: _totalBytesOf(tracks),
          );
        }
        await _saveTasks(tasks);
      }
      return count;
    });
    _enabled = true;
    _start();
    return added;
  }

  Future<void> cancel(String contentId) => _mutate(() async {
    if (!state.tasks.containsKey(contentId)) {
      return;
    }
    final DownloadTask task = state.tasks[contentId]!;
    final token = _active[contentId];
    if (token == null || token.isCancelled) {
      await _repository.discardPartial(task.item);
    }
    final Map<String, DownloadTask> tasks = Map.of(state.tasks)
      ..remove(contentId);
    await _saveTasks(tasks);
    token?.cancel();
  });

  Future<void> pause(String contentId) => _setPaused(true, contentId);
  Future<void> resume(String contentId) => _setPaused(false, contentId);
  Future<void> pauseAll() => _setPaused(true);
  Future<void> resumeAll() => _setPaused(false);

  Future<void> _setPaused(bool paused, [String? contentId]) async {
    await _mutate(() async {
      final tasks = Map.of(state.tasks);
      final changed = <String>[];
      for (final task in state.tasks.values) {
        if (contentId != null && task.contentId != contentId) continue;
        if (!task.isActive ||
            (task.status == DownloadTaskStatus.paused) == paused) {
          continue;
        }
        changed.add(task.contentId);
        tasks[task.contentId] = task.copyWith(
          status: paused
              ? DownloadTaskStatus.paused
              : DownloadTaskStatus.queued,
          errorMessage: null,
        );
      }
      if (changed.isEmpty) return;
      await _saveTasks(tasks);
      if (paused) {
        for (final key in changed) {
          _active[key]?.cancel('pause');
        }
      }
    });
    if (!paused) _start();
  }

  Future<bool> retry(String contentId) async {
    final DownloadTask? task = state.tasks[contentId];
    if (task == null || task.status != DownloadTaskStatus.failed) {
      return false;
    }
    return download(task.item);
  }

  Future<int> retryFailed() => downloadAll(<PlayableItem>[
    for (final DownloadTask task in state.tasks.values)
      if (task.status == DownloadTaskStatus.failed) task.item,
  ]);

  Future<void> removeTrack(DownloadedTrack track) => _mutate(() async {
    await _repository.saveTasks(state.tasks.values.toList(growable: false));
    await _repository.remove(track);
    if (!ref.mounted) {
      return;
    }
    final List<DownloadedTrack> tracks = state.tracks
        .where((item) => item.contentId != track.contentId)
        .toList(growable: false);
    state = state.copyWith(tracks: tracks, totalBytes: _totalBytesOf(tracks));
  });

  Future<void> clearAll() => _mutate(() async {
    await _repository.saveTasks(state.tasks.values.toList(growable: false));
    for (final DownloadedTrack track in state.tracks.toList(growable: false)) {
      await _repository.remove(track);
      if (!ref.mounted) {
        return;
      }
      final List<DownloadedTrack> tracks = state.tracks
          .where((item) => item.contentId != track.contentId)
          .toList(growable: false);
      state = state.copyWith(tracks: tracks, totalBytes: _totalBytesOf(tracks));
    }
  });

  Future<T> _mutate<T>(Future<T> Function() action) {
    final Future<T> next = _mutations.then((_) {
      if (!ref.mounted) {
        throw StateError('下载队列已关闭');
      }
      if (state.errorMessage != null) {
        throw StateError(state.errorMessage!);
      }
      return action();
    });
    _mutations = next.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return next;
  }

  Future<void> _saveTasks(Map<String, DownloadTask> tasks) async {
    final Map<String, DownloadTask> previous = state.tasks;
    await _repository.saveTasks(tasks.values.toList(growable: false));
    if (ref.mounted) {
      state = state.copyWith(
        tasks: <String, DownloadTask>{
          for (final MapEntry<String, DownloadTask> entry in tasks.entries)
            entry.key: identical(entry.value, previous[entry.key])
                ? (state.tasks[entry.key] ?? entry.value)
                : entry.value,
        },
      );
    }
  }

  void _start() {
    if (!_enabled || !ref.mounted || state.errorMessage != null) {
      return;
    }
    for (final task in state.tasks.values) {
      if (_active.length >= concurrentDownloads) return;
      if (task.status != DownloadTaskStatus.queued ||
          _active.containsKey(task.contentId)) {
        continue;
      }
      final token = CancelToken();
      _active[task.contentId] = token;
      unawaited(_runDownload(task, token));
    }
  }

  Future<void> _runDownload(DownloadTask task, CancelToken token) async {
    final String contentId = task.contentId;
    try {
      final bool claimed = await _mutate(() async {
        if (!identical(state.tasks[contentId], task)) {
          return false;
        }
        state = state.copyWith(
          tasks: Map<String, DownloadTask>.of(state.tasks)
            ..[contentId] = task.copyWith(status: DownloadTaskStatus.running),
        );
        return true;
      });
      if (!claimed || !ref.mounted || token.isCancelled) {
        return;
      }
      final PlayerAudioQualityPreference preference = ref.read(
        playerAudioQualityPreferenceLogicProvider,
      );
      final clock = Stopwatch()..start();
      final DownloadedTrack track = await DownloadWorker(
        repository: _repository,
        item: task.item,
        cancelToken: token,
        resolve: () {
          final BiliSession? session = ref.read(biliSessionControllerProvider);
          return ref
              .read(biliPlayerRepositoryProvider)
              .resolveAudioStream(
                task.item,
                session: session,
                qualityPreference: preference,
              );
        },
        lookupCache: (result) => ref
            .read(playerAudioCacheRepositoryProvider)
            .completedOrPendingFile(
              item: result.item,
              audioStream: result.audioStream,
            ),
        onStatus: (message) {
          if (!ref.mounted || token.isCancelled) return;
          final current = state.tasks[contentId];
          if (current == null || current.errorMessage == message) return;
          state = state.copyWith(
            tasks: Map.of(state.tasks)
              ..[contentId] = current.copyWith(errorMessage: message),
          );
        },
        onProgress: (int received, int total) {
          _updateProgress(contentId, token, received, total, clock);
        },
      ).run();
      if (!ref.mounted) return;
      await _mutate(() async {
        if (token.isCancelled || !state.tasks.containsKey(contentId)) {
          await _repository.remove(track);
          return;
        }
        try {
          await _repository.saveTasks([
            for (final pending in state.tasks.values)
              if (pending.contentId != contentId) pending,
          ]);
        } on Object {
          _logger.w('completed task cleanup could not be persisted');
        }
        if (!ref.mounted) {
          return;
        }
        final List<DownloadedTrack> tracks = <DownloadedTrack>[
          track,
          ...state.tracks.where((existing) => existing.contentId != contentId),
        ];
        state = state.copyWith(
          tracks: tracks,
          totalBytes: _totalBytesOf(tracks),
          tasks: Map.of(state.tasks)..remove(contentId),
        );
      });
    } on Object catch (error) {
      if (!ref.mounted || token.isCancelled) {
        return;
      }
      await _mutate(() async {
        if (token.isCancelled || !state.tasks.containsKey(contentId)) {
          return;
        }
        final String message = DownloadWorker.message(error).text;
        final Map<String, DownloadTask> tasks = Map.of(state.tasks)
          ..[contentId] = state.tasks[contentId]!.copyWith(
            status: DownloadTaskStatus.failed,
            errorMessage: message,
          );
        try {
          await _saveTasks(tasks);
        } on Object {
          if (ref.mounted) {
            state = state.copyWith(
              tasks: Map.of(state.tasks)
                ..[contentId] = tasks[contentId]!.copyWith(
                  errorMessage: '$message（队列保存失败）',
                ),
            );
          }
          _logger.w('failed task could not be persisted');
        }
      });
    } finally {
      if (ref.mounted) {
        final current = state.tasks[contentId];
        if (current == null ||
            (token.isCancelled && token.cancelError?.error != 'pause') ||
            (current.status == DownloadTaskStatus.failed &&
                !_repository.usesNativeTasks)) {
          try {
            await _repository.cleanAfterAttempt(
              task.item,
              preserveResume: current?.status == DownloadTaskStatus.failed,
            );
          } on Object {
            _logger.w('download cleanup failed');
          }
        }
      }
      _active.remove(contentId);
      _start();
    }
  }

  void _updateProgress(
    String contentId,
    CancelToken token,
    int received,
    int total,
    Stopwatch clock,
  ) {
    if (!ref.mounted ||
        token.isCancelled ||
        !identical(_active[contentId], token)) {
      return;
    }
    final DownloadTask? task = state.tasks[contentId];
    if (task == null || task.status != DownloadTaskStatus.running) {
      return;
    }
    if (clock.elapsedMilliseconds < 250 &&
        task.receivedBytes > 0 &&
        task.totalBytes == total &&
        received >= task.receivedBytes &&
        received != total) {
      return;
    }
    clock.reset();
    state = state.copyWith(
      progressOnly: true,
      tasks: Map<String, DownloadTask>.of(state.tasks)
        ..[contentId] = task.copyWith(
          receivedBytes: received,
          totalBytes: total,
        ),
    );
  }

  int _totalBytesOf(List<DownloadedTrack> tracks) => tracks.fold<int>(
    0,
    (int sum, DownloadedTrack track) => sum + track.byteLength,
  );
}
