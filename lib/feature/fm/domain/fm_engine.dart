import 'dart:math';

import 'package:bilimusic/feature/player/domain/playable_item.dart';

class FmEngine {
  FmEngine({Random? random}) : _random = random ?? Random();

  final Random _random;
  final _pool = <({PlayableItem item, String parent})>[];
  final _recent = <String>{};
  final _expanded = <String>{};
  final _frontier = <String>{};
  final _positive = <String>{};
  final _negative = <String>{};
  String? _priority;
  bool _busy = false;
  int _discarded = 0;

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

  String _song(PlayableItem item) {
    final title = item.lyricSearchTitles.firstOrNull?.toLowerCase() ?? '';
    final name =
        _quoted.firstMatch(title)?[1] ??
        title.replaceAll(_decoration, '').split(_separator).last;
    final key = name.replaceAll(_space, '');
    return 'song:${key.isEmpty ? title : key}';
  }

  bool _valid(PlayableItem item) =>
      item.bvid.isNotEmpty &&
      item.title.trim().isNotEmpty &&
      !item.isSpoken &&
      !item.isCompilation &&
      !_noise.hasMatch('${item.title} ${item.pageTitle ?? ''}') &&
      !blocked(item);

  bool _matches(Set<String> keys, PlayableItem item) =>
      keys.contains(item.bvid) || keys.contains(_song(item));

  void _remember(Set<String> keys, String key, int limit) {
    keys.remove(key);
    keys.add(key);
    while (keys.length > limit) {
      keys.remove(keys.first);
    }
  }

  bool blocked(PlayableItem item) => _matches(_negative, item);
  bool isBoosted(PlayableItem item) => _positive.contains(item.bvid);

  FmEngine newSession() {
    final next = FmEngine()..restore(toJson());
    next._frontier.clear();
    next._priority = null;
    while (next._expanded.length > 5) {
      next._expanded.remove(next._expanded.first);
    }
    return next;
  }

  void boost(PlayableItem item) {
    if (!_valid(item) || isBoosted(item)) return;
    _remember(_positive, item.bvid, 64);
    _priority = item.bvid;
  }

  void dislike(PlayableItem item) {
    _remember(_negative, item.bvid, 512);
    _remember(_negative, _song(item), 512);
    if (_priority == item.bvid) _priority = null;
    _positive.remove(item.bvid);
    _frontier.remove(item.bvid);
    _pool.removeWhere((e) => e.parent == item.bvid || blocked(e.item));
  }

  String get diagnostics =>
      '候选 ${_pool.length} · 已扩展 ${_expanded.length} · 过滤及去重 $_discarded\n最近基点 ${_expanded.lastOrNull ?? '—'}';

  Map<String, dynamic> toJson() => <String, dynamic>{
    'positive': _positive.toList(),
    'negative': _negative.toList(),
    'recent': _recent.toList(),
    'expanded': _expanded.toList(),
    'frontier': _frontier.toList(),
    'priority': _priority,
  };

  void restore(Map<String, dynamic> json) {
    void load(Set<String> keys, String name, int limit) {
      keys.clear();
      final values = json[name];
      if (values is List) {
        keys.addAll(
          values.whereType<String>().where((v) => v.isNotEmpty).take(limit),
        );
      }
    }

    _pool.clear();
    load(_positive, 'positive', 64);
    load(_negative, 'negative', 512);
    load(_recent, 'recent', 200);
    load(_expanded, 'expanded', 64);
    load(_frontier, 'frontier', 48);
    _priority = _positive.contains(json['priority'])
        ? json['priority'] as String
        : null;
  }

  String? _seed(Set<String> roots, bool refresh) {
    if (_priority != null && !_negative.contains(_priority)) return _priority;
    if (refresh && roots.isNotEmpty) {
      final fresh = roots.difference(_expanded);
      if (fresh.isNotEmpty) {
        return fresh.elementAt(_random.nextInt(fresh.length));
      }
      return _expanded.firstWhere(roots.contains);
    }
    final freshRoots = {
      ...roots,
      ..._positive,
    }.difference(_expanded).difference(_negative);
    final branches = _frontier.difference(_expanded).difference(_negative);
    if (!refresh &&
        branches.isNotEmpty &&
        (freshRoots.isEmpty || _random.nextBool())) {
      return branches.elementAt(_random.nextInt(branches.length));
    }
    if (freshRoots.isNotEmpty) {
      return freshRoots.elementAt(_random.nextInt(freshRoots.length));
    }
    if (branches.isNotEmpty) {
      return branches.elementAt(_random.nextInt(branches.length));
    }
    return _expanded
        .where((id) => roots.contains(id) && !_negative.contains(id))
        .firstOrNull;
  }

  Future<List<PlayableItem>> batch({
    required List<PlayableItem> favorites,
    required List<PlayableItem> exclude,
    required int count,
    required Future<List<PlayableItem>> Function(String) related,
    Future<PlayableItem?> Function(bool Function(PlayableItem))? fallbackSeed,
    bool Function(PlayableItem)? isCollected,
    bool refresh = false,
  }) async {
    if (_busy || count <= 0) return [];
    _busy = true;
    try {
      final roots = favorites.where(_valid);
      final used = {..._recent};
      for (final item in [...exclude, ...favorites]) {
        used.addAll([item.bvid, _song(item)]);
      }
      bool excluded(PlayableItem item) =>
          _matches(used, item) || isCollected?.call(item) == true;
      _pool.removeWhere((e) => excluded(e.item));
      if (refresh || _priority != null || _pool.length < count) {
        var seed = _seed(roots.map((i) => i.bvid).toSet(), refresh);
        if (favorites.isEmpty &&
            fallbackSeed != null &&
            (seed == null || (refresh && _priority == null))) {
          PlayableItem? repeated;
          final track =
              await fallbackSeed((item) {
                if (!_valid(item) || excluded(item)) return false;
                if (!_expanded.contains(item.bvid)) return true;
                if (refresh) repeated ??= item;
                return false;
              }) ??
              repeated;
          if (track != null) {
            seed = track.bvid;
            used.add(_song(track));
          }
        }
        if (seed != null) {
          try {
            final items = await related(seed);
            if (_priority == seed) _priority = null;
            _remember(_expanded, seed, 64);
            _frontier.remove(seed);
            if (!_negative.contains(seed)) {
              for (final e in _pool) {
                used.addAll([e.item.bvid, _song(e.item)]);
              }
              final additions = <({PlayableItem item, String parent})>[];
              for (final item in items) {
                if (!_valid(item) || item.bvid == seed || excluded(item)) {
                  _discarded++;
                  continue;
                }
                used.addAll([item.bvid, _song(item)]);
                additions.add((item: item, parent: seed));
              }
              _pool.insertAll(0, additions..shuffle(_random));
              if (_pool.length > 100) _pool.length = 100;
            }
          } on Object {
            if (_pool.isEmpty) rethrow;
          }
        }
      }
      final result = <PlayableItem>[];
      while (result.length < count && _pool.isNotEmpty) {
        final item = _pool.removeAt(0).item;
        if (!_expanded.contains(item.bvid)) _remember(_frontier, item.bvid, 48);
        result.add(item);
      }
      for (final item in result) {
        _remember(_recent, item.bvid, 200);
        _remember(_recent, _song(item), 200);
      }
      return result..shuffle(_random);
    } finally {
      _busy = false;
    }
  }
}
