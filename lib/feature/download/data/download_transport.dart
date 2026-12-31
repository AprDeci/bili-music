import 'dart:io';

import 'package:dio/dio.dart';

abstract interface class DownloadTransport {
  Future<void> fetch(DownloadRequest request);

  Future<void> discard(String savePath);
}

class DownloadRequest {
  const DownloadRequest({
    required this.url,
    required this.savePath,
    required this.headers,
    required this.cancelToken,
    required this.onProgress,
  });

  final String url;
  final String savePath;
  final Map<String, String> headers;
  final CancelToken cancelToken;
  final void Function(int, int) onProgress;

  bool get paused => cancelToken.cancelError?.error == 'pause';
}

enum DownloadIssue {
  network,
  timeout,
  http,
  invalidFile,
  storage,
  unavailable,
  unauthorized,
  unknown,
}

class DownloadFailure implements Exception {
  const DownloadFailure(this.issue, {this.statusCode});

  final DownloadIssue issue;
  final int? statusCode;

  static DownloadFailure from(Object error) => switch (error) {
    DownloadFailure failure => failure,
    DioException(:final response?) when response.statusCode != null =>
      DownloadFailure(DownloadIssue.http, statusCode: response.statusCode),
    DioException(
      type: DioExceptionType.connectionTimeout ||
          DioExceptionType.sendTimeout ||
          DioExceptionType.receiveTimeout,
    ) =>
      const DownloadFailure(DownloadIssue.timeout),
    DioException(type: DioExceptionType.connectionError) ||
    DioException(error: SocketException()) ||
    SocketException() ||
    HttpException() => const DownloadFailure(DownloadIssue.network),
    FileSystemException() || DioException(error: FileSystemException()) =>
      const DownloadFailure(DownloadIssue.storage),
    _ => const DownloadFailure(DownloadIssue.unknown),
  };

  bool get transient => switch (issue) {
    DownloadIssue.network || DownloadIssue.timeout => true,
    DownloadIssue.http =>
      statusCode == 408 || statusCode == 429 || (statusCode ?? 0) >= 500,
    _ => false,
  };

  bool get refreshable =>
      statusCode == 403 || statusCode == 404 || statusCode == 410;
}
