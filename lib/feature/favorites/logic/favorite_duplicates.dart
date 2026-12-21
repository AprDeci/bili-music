import 'package:bilimusic/feature/favorites/domain/favorite_entry.dart';
import 'package:bilimusic/feature/favorites/logic/favorite_sort.dart';
import 'package:bilimusic/feature/metadata/domain/metadata.dart';

typedef DuplicateGroup = ({
  String title,
  String label,
  List<FavoriteEntry> entries,
});

final _versions = RegExp(
  r'\b(?:live|remix|cover|instrumental|acoustic|slowed|sped up)\b|现场|演唱会|混音|翻唱|伴奏|纯音乐|加速|减速|慢速|升调|降调',
);
final _promotion = RegExp(r'高音质|无损(?:音质)?|官方\s*mv|纯享版');
final _emptyBrackets = RegExp(r'【\s*】|\[\s*\]|\(\s*\)');
final _fullWidth = RegExp(r'[！-～]');
final _spaces = RegExp(r'\s+');

String _normalize(String text) => text
    .replaceAllMapped(
      _fullWidth,
      (m) => String.fromCharCode(m[0]!.codeUnitAt(0) - 0xfee0),
    )
    .toLowerCase()
    .replaceAll(_spaces, ' ')
    .trim();

String _title(FavoriteEntry entry, Metadata? metadata) {
  final title = metadata?.title?.trim() ?? '';
  return title.isEmpty
      ? entry.toPlayableItem().lyricSearchTitles.firstOrNull ?? ''
      : title;
}

bool _similarDurations(List<FavoriteEntry> entries) {
  int? shortest;
  int? longest;
  for (final entry in entries) {
    final seconds = favoriteDurationSeconds(entry.durationText);
    if (seconds == null) return false;
    if (shortest == null || seconds < shortest) shortest = seconds;
    if (longest == null || seconds > longest) longest = seconds;
    if (longest - shortest > 5) return false;
  }
  return true;
}

List<DuplicateGroup> findDuplicates(
  List<FavoriteEntry> items,
  Map<String, Metadata> metadata,
) {
  final byContent = <String, List<FavoriteEntry>>{};
  for (final entry in items) {
    if (entry.aid > 0 || entry.bvid.isNotEmpty) {
      (byContent[entry.contentId] ??= []).add(entry);
    }
  }

  final groups = <DuplicateGroup>[];
  final bySong = <(String, String, String), List<FavoriteEntry>>{};
  for (final entries in byContent.values) {
    final entry = entries.first;
    final data = metadata[entry.contentId];
    final title = _title(entry, data);
    if (entries.length > 1) {
      if (entries.map((e) => e.cid).whereType<int>().toSet().length <= 1) {
        groups.add((title: title, label: '完全重复', entries: entries));
      }
      continue;
    }
    if (entry.toPlayableItem().isCompilation) continue;
    final matched = data?.title?.trim().isNotEmpty ?? false;
    final artist = matched ? _normalize(data?.artist ?? '') : '';
    final name = _normalize(title)
        .replaceAll(_promotion, '')
        .replaceAll(_emptyBrackets, '')
        .replaceAll(_spaces, ' ')
        .trim();
    if (name.isEmpty) continue;
    final text = _normalize('$title ${entry.title} ${entry.pageTitle ?? ''}');
    final versions =
        _versions.allMatches(text).map((m) => m[0]!).toSet().toList()..sort();
    (bySong[(name, artist, versions.join(','))] ??= []).add(entry);
  }

  for (final MapEntry(key: (_, artist, _), value: entries) in bySong.entries) {
    if (entries.length < 2) continue;
    final videos = <String>{};
    final multipleParts = <String>{};
    String video(FavoriteEntry e) => e.bvid.isEmpty ? 'aid:${e.aid}' : e.bvid;
    for (final entry in entries) {
      if (!videos.add(video(entry))) multipleParts.add(video(entry));
    }
    entries.removeWhere((e) => multipleParts.contains(video(e)));
    if (entries.length < 2) continue;
    final label = artist.isEmpty
        ? '可能重复'
        : _similarDurations(entries)
        ? '高度重复'
        : '疑似重复';
    groups.add((
      title: _title(entries.first, metadata[entries.first.contentId]),
      label: label,
      entries: entries,
    ));
  }
  return groups;
}
