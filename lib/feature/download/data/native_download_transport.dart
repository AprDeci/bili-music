import 'dart:async';
import 'dart:io';

import 'package:background_downloader/background_downloader.dart';
import 'package:bilimusic/feature/download/data/download_transport.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

class NativeDownloadTransport implements DownloadTransport {
  factory NativeDownloadTransport() => _shared;

  @visibleForTesting
  NativeDownloadTransport.withDownloader(this._downloader);

  static final _shared = NativeDownloadTransport.withDownloader(
    FileDownloader(),
  );
  static const _group = 'bilimusic-audio';
  static const _stopTimeout = Duration(seconds: 5);
  static const _headers = {'referer', 'origin', 'user-agent'};

  final FileDownloader _downloader;
  final _updates = StreamController<TaskUpdate>.broadcast(sync: true);
  Future<void>? _initialization;

  Future<void> _initialize() async {
    _downloader.registerCallbacks(
      group: _group,
      taskStatusCallback: _updates.add,
      taskProgressCallback: _updates.add,
    );
    try {
      await _downloader.trackTasksInGroup(
        _group,
        markDownloadedComplete: false,
      );
      await _downloader.resumeFromBackground();
    } on Object {
      _initialization = null;
      rethrow;
    }
  }

  static String _id(File file) => '$_group-${file.uri.pathSegments.last}';

  @override
  Future<void> discard(String savePath) async {
    await (_initialization ??= _initialize());
    final file = File(savePath);
    final id = _id(file);
    final stopped = Completer<void>();
    final subscription = _updates.stream.listen((update) {
      if (update.task.taskId == id &&
          update is TaskStatusUpdate &&
          update.status.isFinalState &&
          !stopped.isCompleted) {
        stopped.complete();
      }
    });
    try {
      if (await _downloader.taskForId(id) != null && !stopped.isCompleted) {
        final accepted = await _downloader.cancelTaskWithId(id);
        if (accepted) {
          await stopped.future.timeout(_stopTimeout, onTimeout: () {});
        }
        if (!stopped.isCompleted && await _downloader.taskForId(id) != null) {
          throw const DownloadFailure(DownloadIssue.network);
        }
      }
      await _downloader.database.deleteRecordWithId(id);
      if (await file.exists()) await file.delete();
    } finally {
      await subscription.cancel();
    }
  }

  @override
  Future<void> fetch(DownloadRequest request) async {
    try {
      await (_initialization ??= _initialize());
      try {
        await _run(request, range: true);
      } on DownloadFailure catch (failure) {
        if (failure.statusCode != 416 ||
            request.url.isEmpty ||
            request.cancelToken.isCancelled) {
          rethrow;
        }
        await discard(request.savePath);
        await _run(request, range: false);
      }
    } on Object catch (error) {
      if (!request.cancelToken.isCancelled) throw DownloadFailure.from(error);
    }
    if (request.cancelToken.isCancelled) {
      if (!request.paused) {
        try {
          await discard(request.savePath);
        } on Object {
          throw request.cancelToken.cancelError!;
        }
      }
      throw request.cancelToken.cancelError!;
    }
  }

  Future<void> _run(DownloadRequest request, {required bool range}) async {
    final file = File(request.savePath);
    final id = _id(file);
    final transfer = _Transfer(request);
    final subscription = _updates.stream
        .where((e) => e.task.taskId == id)
        .listen(transfer.update);
    try {
      final active = await _downloader.taskForId(id);
      final record = await _downloader.database.recordForId(id);
      if (record != null &&
          record.expectedFileSize > 0 &&
          transfer.expectedBytes == 0) {
        transfer.expectedBytes = record.expectedFileSize;
      }
      if (request.cancelToken.isCancelled &&
          (active == null || record?.status == TaskStatus.paused)) {
        return;
      }
      final Task task;
      if (active != null) {
        task = active;
        if (record?.status == TaskStatus.paused && !transfer.done.isCompleted) {
          if (!await _downloader.resume(task)) {
            await discard(request.savePath);
            throw const DownloadFailure(DownloadIssue.unavailable);
          }
        }
      } else if (transfer.done.isCompleted) {
        task = (await transfer.done.future).task;
      } else if (record?.status == TaskStatus.complete && await file.exists()) {
        await transfer.validate(file);
        return;
      } else {
        if (request.url.isEmpty) {
          throw const DownloadFailure(DownloadIssue.unavailable);
        }
        if (record != null) await _downloader.database.deleteRecordWithId(id);
        if (await file.exists()) await file.delete();
        if (request.cancelToken.isCancelled) return;
        transfer.expectedBytes = 0;
        task = DownloadTask(
          taskId: id,
          group: _group,
          url: request.url,
          headers: {
            if (range) 'Range': 'bytes=0-',
            for (final entry in request.headers.entries)
              if (_headers.contains(entry.key.toLowerCase()))
                entry.key: entry.value,
          },
          directory: 'downloads',
          filename: file.uri.pathSegments.last,
          allowPause: true,
          updates: Updates.statusAndProgress,
        );
        if (!await _downloader.enqueue(task)) {
          throw const DownloadFailure(DownloadIssue.network);
        }
      }

      await Future.any<Object>([
        transfer.done.future,
        request.cancelToken.whenCancel,
      ]);
      if (request.cancelToken.isCancelled) {
        if (request.paused && !transfer.done.isCompleted) {
          try {
            if (await _downloader.pause(task)) {
              await transfer.done.future.timeout(_stopTimeout);
            }
          } on Object {
            if (!transfer.done.isCompleted) await discard(request.savePath);
            return;
          }
          if (!transfer.done.isCompleted) await discard(request.savePath);
        }
        return;
      }
      final result = await transfer.done.future;
      if (result.status != TaskStatus.complete) {
        if (request.url.isEmpty) {
          throw const DownloadFailure(DownloadIssue.unavailable);
        }
        throw _failure(result);
      }
      await transfer.validate(file, result);
    } finally {
      await subscription.cancel();
    }
  }

  static DownloadFailure _failure(TaskStatusUpdate update) {
    final exception = update.exception;
    if (exception is TaskFileSystemException) {
      return const DownloadFailure(DownloadIssue.storage);
    }
    final code = update.status == TaskStatus.notFound
        ? 404
        : exception is TaskHttpException
        ? exception.httpResponseCode
        : update.responseStatusCode;
    if (code != null && code >= 400) {
      return DownloadFailure(DownloadIssue.http, statusCode: code);
    }
    return const DownloadFailure(DownloadIssue.network);
  }
}

class _Transfer {
  _Transfer(this.request);

  final DownloadRequest request;
  final done = Completer<TaskStatusUpdate>();
  int expectedBytes = 0;

  void update(TaskUpdate update) {
    if (done.isCompleted) return;
    if (update is TaskStatusUpdate) {
      if (update.status.isFinalState || update.status == TaskStatus.paused) {
        done.complete(update);
      }
    } else if (update is TaskProgressUpdate &&
        update.progress >= 0 &&
        update.progress < 1 &&
        update.expectedFileSize > 0 &&
        !request.cancelToken.isCancelled) {
      expectedBytes = update.expectedFileSize;
      request.onProgress(
        (update.progress * expectedBytes).round(),
        expectedBytes,
      );
    }
  }

  Future<void> validate(File file, [TaskStatusUpdate? result]) async {
    if (!await file.exists()) {
      throw const DownloadFailure(DownloadIssue.unavailable);
    }
    final length = await file.length();
    final headers = result?.responseHeaders;
    final range = headers?['content-range'];
    final total = int.tryParse(
      range?.split('/').last ??
          (result?.responseStatusCode == 206
              ? ''
              : headers?['content-length'] ?? ''),
    );
    if (length <= 0 ||
        (expectedBytes > 0 && expectedBytes != length) ||
        (total != null && total != length)) {
      throw const DownloadFailure(DownloadIssue.invalidFile);
    }
    final type = (result?.mimeType ?? headers?['content-type'] ?? '')
        .toLowerCase();
    if (type.startsWith('text/') ||
        type.contains('json') ||
        type.contains('xml')) {
      throw const DownloadFailure(DownloadIssue.invalidFile);
    }
    request.onProgress(length, length);
  }
}
