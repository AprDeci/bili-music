import 'package:bilimusic/common/domain/collection_kind.dart';
import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'download_task.freezed.dart';

enum DownloadTaskStatus { queued, running, paused, failed }

enum DownloadMessage {
  timeout('下载超时，请检查网络后重试'),
  network('网络连接失败，请检查网络后重试'),
  storage('写入失败，请检查存储空间和目录权限'),
  unavailable('无法获取音频，请检查内容是否可用'),
  unauthorized('无法访问音频，请检查登录状态和访问权限'),
  limited('请求过于频繁，请稍后重试'),
  invalid('音频文件不完整或格式异常，请重试'),
  server('音频服务器响应异常，请稍后重试'),
  unknown('下载失败，请重试');

  const DownloadMessage(this.text);
  final String text;

  static String safe(String? value) {
    if (value == '下载失败，请检查网络、登录状态或存储空间后重试') return value!;
    return values
        .firstWhere((e) => e.text == value, orElse: () => unknown)
        .text;
  }
}

@freezed
abstract class DownloadTask with _$DownloadTask {
  const DownloadTask._();

  const factory DownloadTask({
    required PlayableItem item,
    @Default(DownloadTaskStatus.queued) DownloadTaskStatus status,
    @Default(0) int receivedBytes,
    @Default(0) int totalBytes,
    String? errorMessage,
  }) = _DownloadTask;

  String get contentId => item.contentId;

  double? get progress =>
      totalBytes <= 0 ? null : (receivedBytes / totalBytes).clamp(0.0, 1.0);

  bool get isActive => status != DownloadTaskStatus.failed;

  Map<String, Object?> toJson() => <String, Object?>{
    'item': <String, Object?>{
      'aid': item.aid,
      'bvid': item.bvid,
      'cid': item.cid,
      'page': item.page,
      'pageTitle': item.pageTitle,
      'title': item.title,
      'author': item.author,
      'coverUrl': item.coverUrl,
      'kind': item.kind.name,
      'collectionId': item.collectionId,
    },
    'status': status.name,
    'receivedBytes': receivedBytes,
    'totalBytes': totalBytes,
    'errorMessage': status != DownloadTaskStatus.failed
        ? null
        : DownloadMessage.safe(errorMessage),
  };

  static DownloadTask? fromJson(Object? value) {
    if (value is! Map<String, dynamic> ||
        value['item'] is! Map<String, dynamic>) {
      return null;
    }
    try {
      final Map<String, dynamic> json = value['item'] as Map<String, dynamic>;
      final int aid = json['aid'] as int;
      final String bvid = json['bvid'] as String;
      final int? cid = json['cid'] as int?;
      final int? page = json['page'] as int?;
      final int receivedBytes = value['receivedBytes'] as int? ?? 0;
      final int totalBytes = value['totalBytes'] as int? ?? 0;
      final String? errorMessage = value['errorMessage'] as String?;
      if (aid < 0 ||
          (aid == 0 && bvid.isEmpty) ||
          (cid != null && cid < 0) ||
          (page != null && page <= 0) ||
          receivedBytes < 0 ||
          totalBytes < 0) {
        return null;
      }
      return DownloadTask(
        item: PlayableItem(
          aid: aid,
          bvid: bvid,
          cid: cid,
          page: page,
          pageTitle: json['pageTitle'] as String?,
          title: json['title'] as String,
          author: json['author'] as String,
          coverUrl: json['coverUrl'] as String,
          kind: CollectionKind.values.firstWhere(
            (CollectionKind kind) => kind.name == (json['kind'] ?? 'music'),
          ),
          collectionId: json['collectionId'] as String?,
        ),
        status: DownloadTaskStatus.values.firstWhere(
          (DownloadTaskStatus status) =>
              status.name == (value['status'] ?? 'queued'),
        ),
        receivedBytes: receivedBytes,
        totalBytes: totalBytes,
        errorMessage: value['status'] == DownloadTaskStatus.failed.name
            ? DownloadMessage.safe(errorMessage)
            : null,
      );
    } on Object {
      return null;
    }
  }
}
