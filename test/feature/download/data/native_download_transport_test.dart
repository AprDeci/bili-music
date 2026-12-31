import 'dart:async';
import 'dart:io';

import 'package:background_downloader/background_downloader.dart';
import 'package:bilimusic/feature/download/data/download_transport.dart';
import 'package:bilimusic/feature/download/data/native_download_transport.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory root;
  late File part;
  late _Downloader plugin;
  late NativeDownloadTransport transport;
  late CancelToken token;
  late List<(int, int)> progress;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('native-download-test-');
    part = File('${root.path}/downloads/test.m4a.part');
    await part.parent.create();
    plugin = _Downloader();
    transport = NativeDownloadTransport.withDownloader(plugin);
    token = CancelToken();
    progress = [];
  });

  tearDown(() async => root.delete(recursive: true));

  Future<void> fetch({bool recover = false}) => transport.fetch(
    DownloadRequest(
      url: recover ? '' : 'https://example.invalid/audio',
      savePath: part.path,
      headers: const {
        'Referer': 'https://www.bilibili.com/',
        'origin': 'https://www.bilibili.com',
        'User-Agent': 'player',
        'Cookie': 'private',
        'AUTHORIZATION': 'private',
        'X-Token': 'private',
      },
      cancelToken: token,
      onProgress: (n, total) => progress.add((n, total)),
    ),
  );

  Matcher failure(DownloadIssue issue) =>
      isA<DownloadFailure>().having((e) => e.issue, 'issue', issue);

  test('uses the relative part path and only passes safe headers', () async {
    await part.writeAsString('stale');
    final result = fetch();
    final task = await plugin.enqueued.future;
    expect(await part.exists(), isFalse);
    expect(task, isA<DownloadTask>());
    expect(task.baseDirectory, BaseDirectory.applicationDocuments);
    expect(task.directory, 'downloads');
    expect(task.filename, 'test.m4a.part');
    expect(task.allowPause, isTrue);
    expect(task.updates, Updates.statusAndProgress);
    expect(task.headers, {
      'Range': 'bytes=0-',
      'Referer': 'https://www.bilibili.com/',
      'origin': 'https://www.bilibili.com',
      'User-Agent': 'player',
    });
    plugin.progress(TaskProgressUpdate(task, 0.5, 4));
    await part.writeAsString('data');
    plugin.emit(TaskStatus.complete, headers: {'content-length': '4'});
    await result;
    expect(progress, [(2, 4), (4, 4)]);
    expect(plugin.database.record?.status, TaskStatus.complete);
    final finalFile = File('${part.parent.path}/test.m4a');
    expect(await finalFile.exists(), isFalse);
    await part.rename(finalFile.path);
    await transport.discard(part.path);
    expect(await finalFile.readAsString(), 'data');
    expect(plugin.database.record, isNull);
  });

  test(
    'waits for the paused event and resumes the same task after restart',
    () async {
      final result = fetch();
      final task = await plugin.enqueued.future;
      token.cancel('pause');
      final check = expectLater(result, throwsA(same(token.cancelError)));
      await plugin.pausing.future;
      expect(plugin.canceling.isCompleted, isFalse);
      plugin.emit(TaskStatus.paused);
      await check;
      expect(plugin.database.record?.status, TaskStatus.paused);
      transport = NativeDownloadTransport.withDownloader(plugin);
      token = CancelToken();
      final resumed = fetch(recover: true);
      expect(await plugin.resumed.future, task);
      await part.writeAsString('data');
      plugin.emit(
        TaskStatus.complete,
        headers: {'content-range': 'bytes 2-3/4', 'content-length': '2'},
      );
      await resumed;
      expect(plugin.enqueueCount, 1);
    },
  );

  for (final pause in [false, true]) {
    test(
      pause
          ? 'falls back to cancellation if pause is unsupported'
          : 'cleans up after cancellation',
      () async {
        plugin.allowPause = false;
        final result = fetch();
        await plugin.enqueued.future;
        await part.writeAsString('stale');
        token.cancel(pause ? 'pause' : 'cancel');
        final check = expectLater(result, throwsA(same(token.cancelError)));
        await plugin.canceling.future;
        expect(plugin.pausing.isCompleted, pause);
        expect(await part.exists(), isTrue);
        plugin.emit(TaskStatus.canceled);
        await check;
        expect(await part.exists(), isFalse);
        expect(plugin.database.record, isNull);
      },
    );
  }

  test('discard cancels paused native work even after restart', () async {
    final result = fetch();
    await plugin.enqueued.future;
    token.cancel('pause');
    final check = expectLater(result, throwsA(same(token.cancelError)));
    await plugin.pausing.future;
    plugin.emit(TaskStatus.paused);
    await check;
    await part.writeAsString('stale');
    final cleanup = NativeDownloadTransport.withDownloader(plugin)
        .discard(part.path);
    await plugin.canceling.future;
    plugin.emit(TaskStatus.canceled);
    await cleanup;
    expect(await part.exists(), isFalse);
    expect(plugin.database.record, isNull);
  });

  test('retries once without Range when a CDN rejects ranges', () async {
    final result = fetch();
    await plugin.enqueued.future;
    plugin.emit(TaskStatus.failed, exception: TaskHttpException('error', 416));
    final retry = await plugin.retried.future;
    expect(retry.headers.containsKey('Range'), isFalse);
    await part.writeAsString('data');
    plugin.emit(TaskStatus.complete, size: 4);
    await result;
    expect(plugin.enqueueCount, 2);
  });

  test('never trusts an orphan part or a dead task', () async {
    await part.writeAsString('data');
    await expectLater(
      fetch(recover: true),
      throwsA(failure(DownloadIssue.unavailable)),
    );
    expect(plugin.enqueueCount, 0);
    final result = fetch();
    await plugin.enqueued.future;
    plugin.emit(TaskStatus.failed, exception: TaskHttpException('error', 403));
    await expectLater(
      result,
      throwsA(
        isA<DownloadFailure>()
            .having((e) => e.issue, 'issue', DownloadIssue.http)
            .having((e) => e.statusCode, 'statusCode', 403),
      ),
    );
    await part.writeAsString('data');
    await expectLater(
      fetch(recover: true),
      throwsA(failure(DownloadIssue.unavailable)),
    );
    expect(plugin.enqueueCount, 1);
  });

  test('takes over running work, then checks the persisted completed size and file', () async {
    final result = fetch();
    final task = await plugin.enqueued.future;
    plugin.emit(TaskStatus.failed);
    await expectLater(result, throwsA(failure(DownloadIssue.network)));
    plugin.active = task;
    plugin.emit(TaskStatus.running);
    transport = NativeDownloadTransport.withDownloader(plugin);
    final recovered = fetch(recover: true);
    await plugin.attached.future;
    await part.writeAsString('data');
    plugin.emit(TaskStatus.complete, size: 4);
    await recovered;
    transport = NativeDownloadTransport.withDownloader(plugin);
    await fetch(recover: true);
    await part.writeAsString('bad');
    await expectLater(
      fetch(recover: true),
      throwsA(failure(DownloadIssue.invalidFile)),
    );
    await part.delete();
    await expectLater(
      fetch(recover: true),
      throwsA(failure(DownloadIssue.unavailable)),
    );
    expect(plugin.enqueueCount, 1);
  });

  for (final headers in [
    {'content-type': 'text/html; charset=utf-8'},
    {'content-type': 'application/json'},
    {'content-length': '99'},
  ]) {
    test('rejects an invalid response: $headers', () async {
      final result = fetch();
      await plugin.enqueued.future;
      await part.writeAsString('data');
      plugin.emit(TaskStatus.complete, headers: headers);
      await expectLater(result, throwsA(failure(DownloadIssue.invalidFile)));
    });
  }
}

class _Database extends Fake implements Database {
  TaskRecord? record;

  @override
  Future<TaskRecord?> recordForId(String taskId) async =>
      record?.taskId == taskId ? record : null;

  @override
  Future<void> deleteRecordWithId(String taskId) async {
    if (record?.taskId == taskId) record = null;
  }
}

class _Downloader extends Fake implements FileDownloader {
  @override
  final _Database database = _Database();
  late TaskStatusCallback status;
  late TaskProgressCallback progress;
  late String group;
  Task? active;
  int enqueueCount = 0;
  bool allowPause = true;
  final enqueued = Completer<Task>();
  final retried = Completer<Task>();
  final resumed = Completer<Task>();
  final pausing = Completer<void>();
  final canceling = Completer<void>();
  final attached = Completer<void>();

  @override
  FileDownloader registerCallbacks({
    String group = FileDownloader.defaultGroup,
    TaskStatusCallback? taskStatusCallback,
    TaskProgressCallback? taskProgressCallback,
    TaskNotificationTapCallback? taskNotificationTapCallback,
  }) {
    this.group = group;
    status = taskStatusCallback!;
    progress = taskProgressCallback!;
    return this;
  }

  @override
  Future<FileDownloader> trackTasksInGroup(
    String group, {
    bool markDownloadedComplete = true,
  }) async {
    expect(group, this.group);
    expect(markDownloadedComplete, isFalse);
    return this;
  }

  @override
  Future<void> resumeFromBackground() async {}

  @override
  Future<Task?> taskForId(String taskId) async {
    if (active?.taskId != taskId) return null;
    if (!attached.isCompleted) attached.complete();
    return active;
  }

  @override
  Future<bool> enqueue(Task task) async {
    expect(task.group, group);
    active = task;
    enqueueCount++;
    emit(TaskStatus.running);
    (enqueued.isCompleted ? retried : enqueued).complete(task);
    return true;
  }

  @override
  Future<bool> resume(Task task) async {
    resumed.complete(task);
    emit(TaskStatus.running);
    return true;
  }

  @override
  Future<bool> pause(Task task) async {
    expect(task, active);
    pausing.complete();
    return allowPause;
  }

  @override
  Future<bool> cancelTaskWithId(String taskId) async {
    expect(taskId, active?.taskId);
    canceling.complete();
    return true;
  }

  void emit(
    TaskStatus state, {
    TaskException? exception,
    Map<String, String>? headers,
    int size = -1,
  }) {
    final task = active!;
    database.record = TaskRecord(task, state, 0, size, exception);
    if (state.isFinalState) active = null;
    status(TaskStatusUpdate(task, state, exception, null, headers));
  }
}
