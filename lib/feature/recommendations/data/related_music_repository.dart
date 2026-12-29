import 'dart:async';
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

class FmRepository extends RelatedMusicRepository {
  FmRepository({required super.client, required super.prefs, super.now})
    : super._(daily: false);
}

class DailyRepository extends RelatedMusicRepository {
  DailyRepository({
    required super.client,
    required super.prefs,
    super.now,
    super.wait,
  }) : super._(daily: true);
}

class _Request {
  _Request(this.source, this.seed);
  final RelatedMusicRepository source;
  final String seed;
  final result = Completer<List<PlayableItem>>();
}

class _RequestQueue {
  final _jobs = <_Request>[];
  Completer<void>? _wake;

  Future<List<PlayableItem>> submit(
    RelatedMusicRepository source,
    String seed,
  ) {
    for (final job in _jobs) {
      if (job.seed == seed) return job.result.future;
    }
    if (!source._daily && _jobs.any((job) => !job.source._daily)) {
      throw const FmException('正在获取推荐，请稍后再试');
    }
    final job = _Request(source, seed);
    _jobs.add(job);
    if (_jobs.length == 1) {
      scheduleMicrotask(_run);
    } else if (!source._daily) {
      _wake?.complete();
    }
    return job.result.future;
  }

  Future<void> _run() async {
    while (_jobs.isNotEmpty) {
      final job = _jobs.firstWhere(
        (job) => !job.source._daily,
        orElse: () => _jobs.first,
      );
      final source = job.source;
      try {
        final budget = source._budget();
        if (budget.waitMs > 0) {
          final wake = _wake = Completer<void>();
          try {
            await Future.any([
              source._wait(Duration(milliseconds: budget.waitMs)),
              wake.future,
            ]);
          } finally {
            _wake = null;
          }
          continue;
        }
        job.result.complete(await source._fetch(job.seed, budget));
      } on Object catch (error, stack) {
        job.result.completeError(error, stack);
      }
      _jobs.remove(job);
    }
  }
}

typedef _Budget = ({List<int> times, int failures, int waitMs});

sealed class RelatedMusicRepository {
  RelatedMusicRepository._({
    required this._client,
    required this._prefs,
    required this._daily,
    Future<void> Function(Duration)? wait,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now,
       _wait = wait ?? Future<void>.delayed;

  final bool _daily;
  final Future<void> Function(Duration) _wait;
  String get _budgetKey =>
      _daily ? 'daily.related.budget.v1' : 'fm.related.budget.v1';
  static const _riskKey = 'related.riskUntil.v1';
  static const _cacheKey = 'fm.related.cache.v1';
  static const _hour = Duration.millisecondsPerHour;
  int get _gap => _daily ? 1000 : 5000;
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
    r'翻唱|教学|教程|合集|合辑|采访|盘点|解说|整活|鬼畜|串烧|巡礼|废话版|但[是只全]|换气声|[升降]\s*\d+\s*(个?调|key)|全程[一E]|只会一句|伴奏',
    caseSensitive: false,
  );
  static const _music = {
    'MV',
    '音乐现场',
    '原创音乐',
    '演奏',
    '音乐综合',
    'VOCALOID·UTAU',
    '电音',
    'AI音乐',
  };
  static final _queues = Expando<_RequestQueue>();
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
    return (_queues[_prefs] ??= _RequestQueue()).submit(this, bvid);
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

  _Budget _budget() {
    final date = _now();
    final now = date.millisecondsSinceEpoch;
    final midnight = date
        .copyWith(hour: 0, minute: 0, second: 0, millisecond: 0, microsecond: 0)
        .millisecondsSinceEpoch;
    final List<int> times;
    final int until;
    final int failures;
    final int riskUntil;
    try {
      riskUntil = int.parse(_prefs.get(_riskKey) ?? '0');
      final budget = jsonDecode(
        _prefs.get(_budgetKey) ?? '{"times":[],"until":0,"failures":0}',
      ) as Map<String, dynamic>;
      times = (budget['times'] as List)
          .cast<int>()
          .where((v) => _daily ? v >= midnight : now - v < _hour)
          .toList();
      until = budget['until'] as int;
      failures = budget['failures'] as int;
    } on Object {
      throw const FmException('推荐请求记录不可用，已暂停联网');
    }
    if (now < riskUntil) throw const FmException('B 站限制了请求，推荐暂时停止联网');
    if (times.length >= (_daily ? 25 : 40)) {
      throw FmException(_daily ? '今日推荐请求已达上限' : '私人 FM 本小时请求已达上限');
    }
    final waitMs = until - now;
    if (waitMs > 0 && (!_daily || failures > 0 || waitMs > _gap)) {
      throw FmException(_daily ? '每日推荐请求冷却中，请稍后再试' : '私人 FM 请求冷却中，请稍后再试');
    }
    return (times: times, failures: failures, waitMs: waitMs);
  }

  bool _isLimited(int? status, Object? body) =>
      _riskCodes.contains(status) ||
      (body is Map && _riskCodes.contains(int.tryParse('${body['code']}')));

  Future<List<PlayableItem>> _fetch(String bvid, _Budget budget) async {
    final times = budget.times..add(_now().millisecondsSinceEpoch);
    final failures = budget.failures;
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

    await saveBudget(_gap, 0);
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
      limited = _isLimited(response.statusCode, body);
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
        limited = _isLimited(e.response?.statusCode, e.response?.data);
      }
      final delay = limited ? _hour : 60000 << failures.clamp(0, 5).toInt();
      if (limited) {
        await _prefs.put(_riskKey, '${_now().millisecondsSinceEpoch + _hour}');
      }
      await saveBudget(delay, failures + 1);
      throw FmException(limited ? 'B 站限制了请求，推荐暂停联网一小时' : '暂时无法获取推荐，请稍后再试');
    }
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
