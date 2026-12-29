import 'package:bilimusic/feature/player/domain/playable_item.dart';

abstract final class RecommendationTrack {
  static final _noise = RegExp(
    r'整活|鬼畜|只剩|只会一句|但全程|但是|废话版|换气声|升降调|[升降]\s*\d+\s*(?:个?调|key)|教学|教程|盘点|采访|解说|巡礼|串烧|合集|合辑|循环播放|reaction',
    caseSensitive: false,
  );
  static final _quoted = RegExp(r'《([^》]+)》');
  static final _decoration = RegExp(
    r'【[^】]*】|\[[^\]]*\]|[（(][^）)]*[）)]|[248]k(?:60fps)?|无损(?:音质)?|高清|官方|修复版?|\bmv\b|现场版?',
  );
  static final _separator = RegExp(r'\s+[-–—]\s+|[-–—]');
  static final _space = RegExp(r'\s+');

  static String songKey(PlayableItem item) {
    final title = item.lyricSearchTitles.firstOrNull?.toLowerCase() ?? '';
    final name =
        _quoted.firstMatch(title)?[1] ??
        title.replaceAll(_decoration, '').split(_separator).last;
    final key = name.replaceAll(_space, '');
    return 'song:${key.isEmpty ? title : key}';
  }

  static bool valid(PlayableItem item) =>
      item.bvid.isNotEmpty &&
      item.title.trim().isNotEmpty &&
      !item.isSpoken &&
      !item.isCompilation &&
      !_noise.hasMatch('${item.title} ${item.pageTitle ?? ''}');
}
