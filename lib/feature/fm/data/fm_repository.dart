import 'dart:convert';

import 'package:bilimusic/core/net/bili_client.dart';
import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:dio/dio.dart';
import 'package:hive_ce/hive.dart';

class FmException implements Exception {
  const FmException(this.message);
  final String message;

  @override
  String toString() => message;
}

class FmRepository {
  FmRepository({
    required this._client,
    required this._prefs,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  static const _budgetKey = 'fm.related.budget.v1';
  static const _cacheKey = 'fm.related.cache.v1';
  static const _hour = Duration.millisecondsPerHour;
  static const _gap = 15000;
  static const _riskCodes = {
    -352,
    -403,
    -412,
    -509,
    -799,
    -1202,
    403,
    412,
    429,
    509,
  };
  static final _bvid = RegExp(r'^BV[a-zA-Z0-9]{10}$');
  static final _exclude = RegExp(
    r'教学|教程|合集|合辑|采访|盘点|解说|整活|鬼畜|串烧|巡礼|废话版|但[是只全]|换气声|[升降]\s*\d+\s*(个?调|key)|全程[一E]|只会一句|伴奏',
    caseSensitive: false,
  );
  static const _music = {
    'MV',
    '音乐现场',
    '翻唱',
    '原创音乐',
    '演奏',
    '音乐综合',
    'VOCALOID·UTAU',
    '电音',
    'AI音乐',
  };
  static final _inFlight =
      Expando<({String seed, Future<List<PlayableItem>> future})>();
  final BiliHttpClient _client;
  final Box<String> _prefs;
  final DateTime Function() _now;
  int _requests = 0;
  int _hits = 0;
  int get requests => _requests;
  int get hits => _hits;

  Future<void> clearCache() => _prefs.delete(_cacheKey);

  Future<List<PlayableItem>> related(String bvid) async {
    if (!_bvid.hasMatch(bvid)) throw const FmException('无效的推荐基点');
    final cache = _cache();
    final entry = cache[bvid];
    if (entry is Map && entry['songs'] is List) {
      _hits++;
      return _parse(entry['songs'] as List, bvid, cached: true);
    }
    final active = _inFlight[_prefs];
    if (active != null) {
      if (active.seed == bvid) return active.future;
      throw const FmException('正在获取推荐，请稍后再试');
    }
    final future = _fetch(bvid);
    _inFlight[_prefs] = (seed: bvid, future: future);
    try {
      return await future;
    } finally {
      _inFlight[_prefs] = null;
    }
  }

  Map<String, dynamic> _cache() {
    final raw = _prefs.get(_cacheKey);
    if (raw == null) return {};
    try {
      final data = jsonDecode(raw);
      final now = _now().millisecondsSinceEpoch;
      if (data is Map<String, dynamic>) {
        data.removeWhere(
          (_, v) =>
              v is! Map ||
              v['at'] is! int ||
              now - (v['at'] as int) >= 24 * _hour ||
              v['at'] > now,
        );
        return data;
      }
    } on FormatException {
      return {};
    }
    return {};
  }

  Future<List<PlayableItem>> _fetch(String bvid) async {
    final now = _now().millisecondsSinceEpoch;
    final List<int> times;
    final int until;
    final int failures;
    try {
      final budget = jsonDecode(
        _prefs.get(_budgetKey) ?? '{"times":[],"until":0,"failures":0}',
      ) as Map<String, dynamic>;
      times = (budget['times'] as List)
          .cast<int>()
          .where((v) => now - v < _hour)
          .toList();
      until = budget['until'] as int;
      failures = budget['failures'] as int;
    } on Object {
      throw const FmException('推荐请求记录不可用，已暂停联网');
    }
    if (now < until ||
        times.length >= 20 ||
        (times.isNotEmpty && now - times.last < _gap)) {
      throw const FmException('私人 FM 请求冷却中，请稍后再试');
    }
    times.add(now);
    Future<void> saveBudget(int delay, int count) async {
      try {
        await _prefs.put(
          _budgetKey,
          jsonEncode({
            'times': times,
            'until': _now().millisecondsSinceEpoch + delay,
            'failures': count,
          }),
        );
      } on Object {
        throw const FmException('无法保存请求记录，已暂停联网');
      }
    }

    await saveBudget(_hour, failures);
    _requests++;
    final List<PlayableItem> songs;
    bool limited = false;
    try {
      final response = await _client.get<Object?>(
        '/x/web-interface/archive/related',
        queryParameters: {'bvid': bvid},
        mode: BiliRequestMode.anonymous,
        options: Options(followRedirects: false),
      );
      final body = response.data;
      limited =
          _riskCodes.contains(response.statusCode) ||
          (body is Map && _riskCodes.contains(int.tryParse('${body['code']}')));
      if (limited ||
          response.statusCode != 200 ||
          body is! Map ||
          body['code'] != 0 ||
          body['data'] is! List) {
        throw const FormatException();
      }
      songs = _parse(body['data'] as List, bvid);
    } on Object catch (e) {
      if (e is DioException) {
        limited = _riskCodes.contains(e.response?.statusCode);
      }
      final delay = limited ? _hour : 60000 << failures.clamp(0, 5).toInt();
      await saveBudget(delay, failures + 1);
      throw FmException(limited ? 'B 站限制了请求，私人 FM 暂停联网一小时' : '暂时无法获取推荐，请稍后再试');
    }
    await saveBudget(_gap, 0);
    final cache = _cache();
    cache[bvid] = {
      'at': _now().millisecondsSinceEpoch,
      'songs': songs
          .map(
            (song) => {
              'bvid': song.bvid,
              'title': song.title,
              'aid': song.aid,
              'cid': song.cid,
              'pic': song.coverUrl,
              'owner': {'name': song.author, 'mid': song.ownerMid},
              'durationText': song.durationText,
            },
          )
          .toList(),
    };
    while (cache.length > 32) {
      cache.remove(cache.keys.first);
    }
    await _prefs.put(_cacheKey, jsonEncode(cache));
    return songs;
  }

  List<PlayableItem> _parse(
    List<dynamic> rows,
    String seed, {
    bool cached = false,
  }) {
    final seen = {seed};
    final songs = <PlayableItem>[];
    for (final row in rows.whereType<Map>().take(40)) {
      final bvid = row['bvid'];
      final aid = row['aid'];
      final cid = row['cid'];
      final title = row['title'];
      final owner = row['owner'];
      if (bvid is! String ||
          !_bvid.hasMatch(bvid) ||
          aid is! int ||
          aid <= 0 ||
          cid is! int ||
          cid <= 0 ||
          title is! String ||
          title.trim().isEmpty ||
          _exclude.hasMatch(title) ||
          owner is! Map ||
          owner['name'] is! String) {
        continue;
      }
      final String durationText;
      if (cached) {
        if (row['durationText'] is! String) continue;
        durationText = row['durationText'] as String;
      } else {
        final seconds = row['duration'];
        if (!_music.contains(row['tname']) ||
            (row['pid_name_v2'] != null && row['pid_name_v2'] != '音乐') ||
            row['videos'] != 1 ||
            seconds is! int ||
            seconds < 90 ||
            seconds > 480) {
          continue;
        }
        durationText =
            '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
      }
      if (!seen.add(bvid)) continue;
      songs.add(
        PlayableItem(
          aid: aid,
          bvid: bvid,
          cid: cid,
          page: 1,
          title: title.trim(),
          author: owner['name'] as String,
          ownerMid: owner['mid'] is int ? owner['mid'] as int : null,
          coverUrl: row['pic'] is String
              ? (row['pic'] as String).replaceFirst('http://', 'https://')
              : '',
          durationText: durationText,
        ),
      );
    }
    return songs;
  }
}
