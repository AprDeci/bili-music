import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:http/io_client.dart';

class ImageFileService extends HttpFileService {
  late final _netease = HttpFileService(
    httpClient: IOClient(HttpClient()..userAgent = null),
  );

  @override
  Future<FileServiceResponse> get(String url, {Map<String, String>? headers}) {
    if (!kIsWeb && Uri.parse(url).host.endsWith('.music.126.net')) {
      return _netease.get(url, headers: headers);
    }
    return super.get(url, headers: headers);
  }
}

class AppImageCacheManager extends CacheManager with ImageCacheManager {
  AppImageCacheManager._()
    : super(
        Config(
          _cacheKey,
          fileService: ImageFileService(),
          stalePeriod: const Duration(days: 14),
          maxNrOfCacheObjects: 400,
        ),
      );

  static const String _cacheKey = 'bilimusic_image_cache';

  static final AppImageCacheManager instance = AppImageCacheManager._();
}

class AppAudioCacheManager extends CacheManager {
  AppAudioCacheManager._()
    : super(
        Config(
          _cacheKey,
          stalePeriod: const Duration(days: 365),
          maxNrOfCacheObjects: 120,
        ),
      );

  static const String _cacheKey = 'bilimusic_audio_cache';

  static final AppAudioCacheManager instance = AppAudioCacheManager._();
}

class AppLyricsCacheManager extends CacheManager {
  AppLyricsCacheManager._()
    : super(
        Config(
          _cacheKey,
          stalePeriod: const Duration(days: 60),
          maxNrOfCacheObjects: 500,
        ),
      );

  static const String _cacheKey = 'bilimusic_lyrics_cache';

  static final AppLyricsCacheManager instance = AppLyricsCacheManager._();
}
