import 'dart:convert';
import 'dart:io';

import 'package:bilimusic/common/logger.dart';
import 'package:bilimusic/common/util/platform_util.dart';
import 'package:bilimusic/feature/download/data/dio_download_transport.dart';
import 'package:bilimusic/feature/download/data/download_transport.dart';
import 'package:bilimusic/feature/download/data/native_download_transport.dart';
import 'package:bilimusic/feature/download/domain/download_task.dart';
import 'package:bilimusic/feature/download/domain/downloaded_track.dart';
import 'package:bilimusic/feature/player/domain/audio_stream_info.dart';
import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:hive_ce/hive.dart';
import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'download_repository.g.dart';

const String downloadedTracksBoxName = 'downloaded_tracks';
const String downloadTasksBoxName = 'download_tasks';

@riverpod
DownloadRepository downloadRepository(Ref ref) {
  return DownloadRepository(
    HiveDownloadIndexStore(Hive.box<String>(downloadedTracksBoxName)),
    taskStore: HiveDownloadIndexStore(Hive.box<String>(downloadTasksBoxName)),
    transport: PlatformUtil.isMobile
        ? NativeDownloadTransport()
        : DioDownloadTransport(),
  );
}

abstract interface class DownloadIndexStore {
  Map<String, String> loadAll();

  Future<void> put(String contentId, String json);

  Future<void> remove(String contentId);

  Future<void> clear();
}

class HiveDownloadIndexStore implements DownloadIndexStore {
  HiveDownloadIndexStore(this._box);

  final Box<String> _box;

  String? get(String key) => _box.get(key);

  @override
  Map<String, String> loadAll() {
    final Map<String, String> result = <String, String>{};
    for (final String key in _box.keys.whereType<String>()) {
      final String? value = _box.get(key);
      if (value != null) {
        result[key] = value;
      }
    }
    return result;
  }

  @override
  Future<void> put(String contentId, String json) => _box.put(contentId, json);

  @override
  Future<void> remove(String contentId) => _box.delete(contentId);

  @override
  Future<void> clear() => _box.clear();
}

typedef DownloadFetcher = Future<void> Function({
  required String url,
  required String savePath,
  required Map<String, String> headers,
  required CancelToken cancelToken,
  void Function(int received, int total)? onProgress,
});

class DownloadRepository {
  DownloadRepository(
    this._store, {
    this.taskStore,
    this._fetcher,
    DownloadTransport? transport,
    Future<Directory> Function()? readDirectory,
  }) : _transport = transport ?? const DioDownloadTransport(),
       _readDirectory = readDirectory ?? _defaultDirectory;

  static final AppLogger _logger = AppLogger('DownloadRepository');

  final DownloadIndexStore _store;
  final DownloadIndexStore? taskStore;
  final DownloadFetcher? _fetcher;
  final DownloadTransport _transport;
  bool get usesNativeTasks => _transport is NativeDownloadTransport;
  final Future<Directory> Function() _readDirectory;

  String? _taskValue(String key) => switch (taskStore) {
    HiveDownloadIndexStore store => store.get(key),
    _ => taskStore?.loadAll()[key],
  };

  List<DownloadTask> loadTasks() {
    final String? snapshot = _taskValue('queue');
    if (snapshot == null) {
      return <DownloadTask>[];
    }
    final Object? value;
    try {
      value = jsonDecode(snapshot);
    } on FormatException {
      return <DownloadTask>[];
    }
    if (value is! List<dynamic>) {
      return <DownloadTask>[];
    }
    return value
        .map(DownloadTask.fromJson)
        .whereType<DownloadTask>()
        .map(
          (DownloadTask task) => task.status == DownloadTaskStatus.running
              ? task.copyWith(
                  status: DownloadTaskStatus.queued,
                  receivedBytes: 0,
                  totalBytes: 0,
                  errorMessage: null,
                )
              : task,
        )
        .toList(growable: false);
  }

  Future<void> saveTasks(List<DownloadTask> tasks) async {
    await taskStore?.put(
      'queue',
      jsonEncode(tasks.map((DownloadTask task) => task.toJson()).toList()),
    );
  }

  Future<void> rememberTransfer(
    PlayableItem item,
    AudioStreamInfo stream,
  ) async {
    if (!usesNativeTasks) return;
    await taskStore?.put(
      'transfer:${item.contentId}',
      jsonEncode({
        'cid': stream.cid,
        'duration': stream.duration?.inMilliseconds,
        'bandwidth': stream.bandwidth,
        'quality': stream.qualityId,
        'label': stream.qualityLabel,
        'part': stream.pageTitle,
      }),
    );
  }

  AudioStreamInfo? pendingTransfer(PlayableItem item) {
    if (!usesNativeTasks) return null;
    final String? saved = _taskValue('transfer:${item.contentId}');
    if (saved == null) return null;
    try {
      final data = jsonDecode(saved) as Map<String, dynamic>;
      final duration = data['duration'] as int?;
      return AudioStreamInfo(
        streamUrl: '',
        backupUrls: const [],
        headers: const {},
        cid: data['cid'] as int,
        bandwidth: data['bandwidth'] as int,
        availableQualities: const [],
        duration: duration == null ? null : Duration(milliseconds: duration),
        qualityId: data['quality'] as int?,
        qualityLabel: data['label'] as String?,
        pageTitle: data['part'] as String?,
      );
    } on Object {
      return null;
    }
  }

  Future<DownloadedTrack?> validTrack(DownloadedTrack track) async {
    final File file = File(track.filePath);
    if (track.byteLength > 0 &&
        await file.exists() &&
        await file.length() == track.byteLength) {
      return track;
    }
    final File relocated = await _targetFile(track.toPlayableItem());
    if (track.byteLength <= 0 ||
        relocated.path == track.filePath ||
        !await relocated.exists() ||
        await relocated.length() != track.byteLength) {
      return null;
    }
    final updated = track.toJson()..['filePath'] = relocated.path;
    await _store.put(track.contentId, jsonEncode(updated));
    return DownloadedTrack.fromJson(updated);
  }

  Future<void> forget(String contentId) => _store.remove(contentId);

  List<DownloadedTrack> loadAll() {
    final List<DownloadedTrack> tracks = <DownloadedTrack>[];
    for (final String json in _store.loadAll().values) {
      try {
        final DownloadedTrack? track = DownloadedTrack.fromJson(
          jsonDecode(json),
        );
        if (track != null) {
          tracks.add(track);
        }
      } on Object {
        _logger.w('skip broken download record');
      }
    }
    tracks.sort(
      (DownloadedTrack left, DownloadedTrack right) =>
          right.downloadedAtMs.compareTo(left.downloadedAtMs),
    );
    return tracks;
  }

  int totalBytes() {
    return loadAll().fold<int>(
      0,
      (int sum, DownloadedTrack track) => sum + track.byteLength,
    );
  }

  DownloadedTrack? findByContentId(String contentId) {
    final String? json = switch (_store) {
      HiveDownloadIndexStore store => store.get(contentId),
      _ => _store.loadAll()[contentId],
    };
    if (json == null) {
      return null;
    }
    try {
      return DownloadedTrack.fromJson(jsonDecode(json));
    } on Object {
      return null;
    }
  }

  Future<DownloadedTrack> downloadTrack({
    required PlayableItem item,
    required AudioStreamInfo stream,
    File? cachedFile,
    String? url,
    CancelToken? cancelToken,
    void Function(int received, int total)? onProgress,
  }) async {
    final CancelToken token = cancelToken ?? CancelToken();
    _checkCancelled(token);
    final DownloadedTrack? existing = findByContentId(item.contentId);
    if (existing != null) {
      final File existingFile = File(existing.filePath);
      if (await existingFile.exists() &&
          existing.byteLength > 0 &&
          await existingFile.length() == existing.byteLength) {
        _checkCancelled(token);
        return existing;
      }
    }
    final File file = await _targetFile(item);
    final File partial = File('${file.path}.part');
    bool committed = false;
    bool indexing = false;
    int expectedBytes = 0;
    try {
      _checkCancelled(token);
      await file.parent.create(recursive: true);
      _checkCancelled(token);
      void progress(int received, int total) {
        if (total > 0) expectedBytes = total;
        onProgress?.call(received, total > 0 ? total : 0);
      }

      if (cachedFile != null) {
        expectedBytes = await cachedFile.length();
        await cachedFile.copy(partial.path);
      } else if (_fetcher case final DownloadFetcher fetcher) {
        if (await partial.exists()) await partial.delete();
        await fetcher(
          url: url ?? stream.streamUrl,
          savePath: partial.path,
          headers: stream.headers,
          cancelToken: token,
          onProgress: progress,
        );
      } else {
        await _transport.fetch(
          DownloadRequest(
            url: url ?? stream.streamUrl,
            savePath: partial.path,
            headers: stream.headers,
            cancelToken: token,
            onProgress: progress,
          ),
        );
      }
      _checkCancelled(token);
      final int byteLength = await partial.length();
      if (byteLength <= 0 ||
          (expectedBytes > 0 && byteLength != expectedBytes) ||
          await _isErrorDocument(partial, byteLength)) {
        throw const DownloadFailure(DownloadIssue.invalidFile);
      }
      _checkCancelled(token);
      await partial.rename(file.path);
      committed = true;
      _checkCancelled(token);
      final DownloadedTrack track = DownloadedTrack(
        contentId: item.contentId,
        aid: item.aid,
        bvid: item.bvid,
        cid: stream.cid > 0 ? stream.cid : (item.cid ?? 0),
        page: item.page ?? 1,
        pageTitle: stream.pageTitle ?? item.pageTitle,
        title: item.title,
        author: item.author,
        coverUrl: item.coverUrl,
        filePath: file.path,
        byteLength: byteLength,
        downloadedAtMs: DateTime.now().millisecondsSinceEpoch,
        durationMs: stream.duration?.inMilliseconds,
        qualityId: stream.qualityId,
        qualityLabel: stream.qualityLabel,
        bandwidth: stream.bandwidth,
        collectionId: item.collectionId,
        kind: item.kind,
      );
      indexing = true;
      await _store.put(track.contentId, jsonEncode(track.toJson()));
      _checkCancelled(token);
      return track;
    } on Object {
      if (indexing) {
        try {
          await _store.remove(item.contentId);
        } on Object {
          _logger.w('rollback download index failed');
        }
      }
      if (token.cancelError?.error != 'pause') await _deleteFile(partial);
      if (committed) {
        await _deleteFile(file);
      }
      rethrow;
    }
  }

  static void _checkCancelled(CancelToken token) {
    if (token.isCancelled) {
      throw token.cancelError!;
    }
  }

  static Future<bool> _isErrorDocument(File file, int length) async {
    final List<int> bytes = await file.openRead(0, length.clamp(1, 128)).first;
    final String prefix = utf8.decode(bytes, allowMalformed: true).trimLeft();
    return prefix.startsWith('<') ||
        prefix.startsWith('{') ||
        prefix.startsWith('[');
  }

  static Future<void> _deleteFile(File file) async {
    try {
      if (await file.exists()) {
        await file.delete();
      }
    } on Object {
      _logger.w('cleanup download file failed');
    }
  }

  Future<void> cleanAfterAttempt(
    PlayableItem item, {
    required bool preserveResume,
  }) async {
    if (!preserveResume) return discardPartial(item);
    final File target = await _targetFile(item);
    await _deleteFile(File('${target.path}.part'));
  }

  Future<void> discardPartial(PlayableItem item) async {
    final File target = await _targetFile(item);
    final File partial = File('${target.path}.part');
    if (_fetcher == null) await _transport.discard(partial.path);
    if (usesNativeTasks) await taskStore?.remove('transfer:${item.contentId}');
    if (await partial.exists()) {
      await partial.delete();
    }
  }

  Future<void> remove(DownloadedTrack track) async {
    await _store.remove(track.contentId);
    try {
      final File file = File(track.filePath);
      if (await file.exists()) {
        await file.delete();
      }
    } on Object {
      _logger.w('delete downloaded file failed');
    }
  }

  Future<void> clearAll() async {
    final List<DownloadedTrack> tracks = loadAll();
    await _store.clear();
    for (final DownloadedTrack track in tracks) {
      try {
        final File file = File(track.filePath);
        if (await file.exists()) {
          await file.delete();
        }
      } on Object {
        _logger.w('delete downloaded file failed');
      }
    }
  }

  Future<File> _targetFile(PlayableItem item) async {
    final Directory directory = await _readDirectory();
    final String name = sha1.convert(utf8.encode(item.contentId)).toString();
    return File('${directory.path}${Platform.pathSeparator}$name.m4a');
  }

  static Future<Directory> _defaultDirectory() async {
    final Directory base = PlatformUtil.isDesktop
        ? await getApplicationSupportDirectory()
        : await getApplicationDocumentsDirectory();
    final Directory directory = Directory(
      '${base.path}${Platform.pathSeparator}downloads',
    );
    await directory.create(recursive: true);
    return directory;
  }
}
