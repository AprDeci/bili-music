import 'dart:io';

import 'package:dart_jieba/dart_jieba.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

final RegExp _hasLetterOrNumber = RegExp(r'[\p{L}\p{N}]', unicode: true);
JiebaSegmenter? _segmenter;
Future<JiebaSegmenter?>? _loading;

Future<List<String>> segmentLyricTitles(List<String> titles) async {
  if (!titles.any(_hasLetterOrNumber.hasMatch)) {
    return const [];
  }
  final JiebaSegmenter? segmenter =
      _segmenter ?? await (_loading ??= _loadSegmenter());
  if (segmenter == null) {
    return const [];
  }
  return titles
      .expand((title) => segmenter.cut(title))
      .where(_hasLetterOrNumber.hasMatch)
      .toSet()
      .toList();
}

Future<JiebaSegmenter?> _loadSegmenter() async {
  try {
    final ByteData data = await rootBundle.load('assets/jieba/dict.dgz');
    final Directory cache = await getTemporaryDirectory();
    final Directory temp = await cache.createTemp('lyric-jieba-');
    try {
      final File file = File.fromUri(temp.uri.resolve('dict.dgz'));
      await file.writeAsBytes(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      );
      final JiebaSegmenter segmenter = await compute(
        _loadDictionary,
        file.path,
      );
      return _segmenter = segmenter;
    } finally {
      await temp.delete(recursive: true);
    }
  } on Object catch (error) {
    debugPrint('歌词标题分词词典加载失败：$error');
    return _segmenter;
  } finally {
    _loading = null;
  }
}

JiebaSegmenter _loadDictionary(String path) =>
    JiebaSegmenter()..initializeSync(dictPath: path);
