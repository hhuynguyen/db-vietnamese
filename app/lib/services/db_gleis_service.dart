import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;

import '../domain/models/journey.dart';
import '../models/gleis_info.dart';

const defaultGleisProxyUrl = String.fromEnvironment(
  'PROXY_URL',
  defaultValue: 'https://bahn-gleis-proxy.nguyenhhuy0703.workers.dev',
);

class _GeoStation {
  const _GeoStation(this.eva, this.latE5, this.lonE5, this.weight);
  final String eva;
  final int latE5;
  final int lonE5;
  final int weight;
}

class _EvaIndex {
  const _EvaIndex({
    required this.ifopt,
    required this.geo,
    required this.names,
  });

  static const empty = _EvaIndex(ifopt: {}, geo: [], names: {});

  final Map<String, String> ifopt;
  final List<_GeoStation> geo;
  final Map<String, String> names;
}

/// Service bổ sung thông tin đường ray (Gleis / đổi ray) từ Cloudflare Worker Proxy (DB OpenBoards).
/// Độ phân giải mã EVA 3 tầng ngoại tuyến: IFOPT/DELFI ID -> Tọa độ GPS (<= 350 m) -> Tên ga chuẩn hóa.
/// Theo mô hình Safe Fallback: mọi lỗi mạng / timeout đều trả về `null`, không làm gián đoạn UI.
class DbGleisService {
  DbGleisService({
    http.Client? client,
    String? baseUrl,
    this.timeout = const Duration(milliseconds: 6000),
    this.cacheTtl = const Duration(seconds: 60),
    this.maxConcurrent = 4,
    DateTime Function()? now,
  }) : _client = client ?? http.Client(),
       _baseUrl = _normalizeBaseUrl(baseUrl ?? defaultGleisProxyUrl),
       _now = now ?? DateTime.now;

  final http.Client _client;
  final String _baseUrl;
  final Duration timeout;
  final Duration cacheTtl;
  final int maxConcurrent;
  final DateTime Function() _now;

  final Map<String, GleisInfo> _cache = {};
  final Map<String, DateTime> _cacheExpiry = {};
  final Map<String, Future<GleisInfo?>> _inFlight = {};
  int _activeRequests = 0;
  final List<Completer<void>> _slotWaiters = [];

  Future<T> _withSlot<T>(Future<T> Function() action) async {
    while (_activeRequests >= maxConcurrent) {
      final waiter = Completer<void>();
      _slotWaiters.add(waiter);
      await waiter.future;
    }
    _activeRequests++;
    try {
      return await action();
    } finally {
      _activeRequests--;
      if (_slotWaiters.isNotEmpty) {
        _slotWaiters.removeAt(0).complete();
      }
    }
  }

  static String _normalizeBaseUrl(String raw) {
    var b = raw.trim();
    while (b.endsWith('/')) {
      b = b.substring(0, b.length - 1);
    }
    if (b.endsWith('/api/gleis')) {
      b = b.substring(0, b.length - '/api/gleis'.length);
    }
    return b;
  }

  static final _eva7Pattern = RegExp(r'^\d{7}$');
  static final _ifoptPattern = RegExp(r'(de:\d+:\d+)', caseSensitive: false);
  static final _trailingCityPattern = RegExp(r'^(.+?)\s*\(([^)]+)\)$');
  static final _transitPrefixPattern = RegExp(r'^(?:s\+u|s|u)\s+', caseSensitive: false);

  static const _knownEva = <String, String>{
    'münchen hbf': '8000261',
    'münchen ost': '8000262',
    'münchen-pasing': '8004158',
    'frankfurt (main) hbf': '8000105',
    'frankfurt hbf': '8000105',
    'frankfurt (main) süd': '8002041',
    'frankfurt (m) flughafen fernbf': '8070003',
    'frankfurt flughafen fernbahnhof': '8070003',
    'köln hbf': '8000207',
    'köln messe/deutz': '8003368',
    'köln messe/deutz gl. 11-12': '8003368',
    'köln/bonn flughafen': '8003330',
    'siegburg/bonn': '8005556',
    'berlin hbf': '8011160',
    'berlin ostbahnhof': '8010255',
    'berlin südkreuz': '8011113',
    'berlin gesundbrunnen': '8011102',
    'berlin spandau': '8010404',
    'berlin-charlottenburg': '8010403',
    'bochum hbf': '8000041',
    'braunschweig hbf': '8000049',
    'bad oeynhausen': '8000732',
    'dortmund hbf': '8000080',
    'düsseldorf hbf': '8000085',
    'düsseldorf flughafen': '8000082',
    'duisburg hbf': '8000086',
    'essen hbf': '8000098',
    'hamburg hbf': '8002549',
    'hamburg-altona': '8002553',
    'hamburg dammtor': '8002548',
    'hamburg-harburg': '8000147',
    'hannover hbf': '8000152',
    'stuttgart hbf': '8000096',
    'karlsruhe hbf': '8000191',
    'mannheim hbf': '8000244',
    'heidelberg hbf': '8000156',
    'freiburg (breisgau) hbf': '8000107',
    'ulm hbf': '8000170',
    'mainz hbf': '8000240',
    'koblenz hbf': '8000206',
    'trier hbf': '8000134',
    'saarbrücken hbf': '8000323',
    'bonn hbf': '8000044',
    'aachen hbf': '8000001',
    'wuppertal hbf': '8000266',
    'bielefeld hbf': '8000036',
    'bremen hbf': '8000050',
    'leipzig hbf': '8010205',
    'dresden hbf': '8010085',
    'erfurt hbf': '8010101',
    'darmstadt hbf': '8000068',
    'wiesbaden hbf': '8000250',
    'kassel-wilhelmshöhe': '8003200',
    'nürnberg hbf': '8000284',
    'würzburg hbf': '8000260',
    'regensburg hbf': '8000309',
    'augsburg hbf': '8000013',
    'münster hbf': '8000263',
    'münster (westf) hbf': '8000263',
    'osnabrück hbf': '8000294',
    'paderborn hbf': '8000297',
    'hamm (westf) hbf': '8000149',
    'hagen hbf': '8000142',
    'gelsenkirchen hbf': '8000118',
    'oberhausen hbf': '8000286',
    'mönchengladbach hbf': '8000253',
    'krefeld hbf': '8000211',
    'solingen hbf': '8000087',
    'gießen': '8000124',
    'friedberg (hessen)': '8000111',
    'hanau hbf': '8000150',
  };

  static Future<_EvaIndex>? _assetIndexFuture;

  static Future<_EvaIndex> _loadAssetEvaIndex() {
    return _assetIndexFuture ??= () async {
      try {
        final raw = await rootBundle.loadString('assets/data/db_eva.json');
        final decoded = jsonDecode(raw);
        if (decoded is! Map) return _EvaIndex.empty;
        final ifoptRaw = decoded['ifopt'] as Map? ?? const {};
        final namesRaw = decoded['names'] as Map? ?? const {};
        final geoRaw = decoded['geo'] as List? ?? const [];
        return _EvaIndex(
          ifopt: {
            for (final e in ifoptRaw.entries)
              if (e.key is String && e.value is String) e.key as String: e.value as String,
          },
          geo: [
            for (final row in geoRaw)
              if (row is List && row.length >= 4)
                _GeoStation(
                  row[0].toString(),
                  (row[1] as num).toInt(),
                  (row[2] as num).toInt(),
                  (row[3] as num).toInt(),
                ),
          ],
          names: {
            for (final e in namesRaw.entries)
              if (e.key is String && e.value is String) e.key as String: e.value as String,
          },
        );
      } catch (_) {
        return _EvaIndex.empty;
      }
    }();
  }

  /// Chuẩn hóa tên ga để tra mã EVA (bỏ dấu phẩy, (tief)/(oben), Bf/Bahnhof/ZOB, Hauptbahnhof -> Hbf).
  static String normalizeStationKeyForEva(String station) {
    return station
        .trim()
        .toLowerCase()
        .replaceAll(',', ' ')
        .replaceAll(RegExp(r'\s*\((?:tief|oben)\)\s*'), ' ')
        .replaceAll(RegExp(r'\bhauptbahnhof\b'), 'hbf')
        .replaceAll(RegExp(r'\s+(?:(?:bf|bahnhof)\s*/\s*zob|zob|bf|bahnhof)$'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static List<String> _nameCandidates(String station) {
    final out = <String>[];
    void add(String s) {
      final t = s.trim();
      if (t.isNotEmpty && !out.contains(t)) out.add(t);
    }

    final rawLower = station.trim().toLowerCase();
    add(rawLower);
    final normalized = normalizeStationKeyForEva(station);
    add(normalized);

    final noPrefix = normalized.replaceFirst(_transitPrefixPattern, '');
    add(noPrefix);

    final cityMatch = _trailingCityPattern.firstMatch(noPrefix);
    if (cityMatch != null) {
      final stem = normalizeStationKeyForEva(cityMatch.group(1)!).replaceFirst(_transitPrefixPattern, '');
      final city = cityMatch.group(2)!.trim();
      if (stem.isNotEmpty && city.isNotEmpty) {
        add('$city-$stem');
        add('$city $stem');
        add(stem);
      }
    }

    final noParens = noPrefix.replaceAll(RegExp(r'\s*\([^)]*\)\s*'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
    add(noParens);

    for (final v in [...out]) {
      add(v.replaceAll('ä', 'ae').replaceAll('ö', 'oe').replaceAll('ü', 'ue').replaceAll('ß', 'ss'));
    }
    return out;
  }

  static String? _lookupInMap(Map<String, String> map, String station) {
    if (map.isEmpty || station.trim().isEmpty) return null;
    for (final c in _nameCandidates(station)) {
      final hit = map[c];
      if (hit != null) return hit;
    }
    return null;
  }

  static String? _lookupIfopt(_EvaIndex index, String? parentId, String? stopId) {
    if (index.ifopt.isEmpty) return null;
    for (final raw in [parentId, stopId]) {
      if (raw == null || raw.trim().isEmpty) continue;
      final m = _ifoptPattern.firstMatch(raw);
      if (m == null) continue;
      final hit = index.ifopt[m.group(1)!.toLowerCase()];
      if (hit != null) return hit;
    }
    return null;
  }

  static String? _lookupGeo(_EvaIndex index, double? lat, double? lon) {
    if (lat == null || lon == null || !lat.isFinite || !lon.isFinite || index.geo.isEmpty) return null;
    final targetLatE5 = (lat * 1e5).round();
    final targetLonE5 = (lon * 1e5).round();
    final cosLat = math.cos(lat * math.pi / 180.0);
    const maxDistM = 350.0;

    final matches = <(_GeoStation station, double distM)>[];
    for (final g in index.geo) {
      if ((g.latE5 - targetLatE5).abs() > 400 || (g.lonE5 - targetLonE5).abs() > 600) continue;
      final dy = (g.latE5 - targetLatE5) * 1.1132; // mét / 1e-5 độ vĩ tuyến
      final dx = (g.lonE5 - targetLonE5) * 1.1132 * cosLat;
      final dist = math.sqrt(dx * dx + dy * dy);
      if (dist <= maxDistM) matches.add((g, dist));
    }
    if (matches.isEmpty) return null;

    matches.sort((a, b) => a.$2.compareTo(b.$2));
    final minDist = matches.first.$2;
    // Trong bán kính gần nhất + 120m (và <= 150m), ưu tiên ga chính có weight cao nhất (vd Berlin-Charlottenburg).
    var best = matches.first;
    for (final m in matches) {
      if (m.$2 <= math.max(150.0, minDist + 120.0) && m.$1.weight > best.$1.weight) {
        best = m;
      }
    }
    return best.$1.eva;
  }

  static Future<String?> _resolveEva({
    required String rawEva,
    required String station,
    double? lat,
    double? lon,
    String? stopId,
    String? parentId,
  }) async {
    if (_eva7Pattern.hasMatch(rawEva)) return rawEva;
    final index = await _loadAssetEvaIndex();

    // Tầng 1: tra IFOPT / DELFI ID trực tiếp.
    final fromIfopt = _lookupIfopt(index, parentId, stopId);
    if (fromIfopt != null) return fromIfopt;

    // Tầng 2: tra tọa độ GPS trong bán kính 350m (chống lệch tên giữa các bang/liên minh VBB, VRR, RMV...).
    final fromGeo = _lookupGeo(index, lat, lon);
    if (fromGeo != null) return fromGeo;

    // Tầng 3: tra tên ga chuẩn hóa.
    return _lookupInMap(_knownEva, station) ?? _lookupInMap(index.names, station);
  }

  /// Lấy thông tin đường ray cho ga [evaNumber] (hoặc [stationName], tọa độ, IFOPT) và chuyến tàu [trainName].
  /// Trả về `null` nếu thiếu tham số, quá thời gian hoặc có lỗi.
  Future<GleisInfo?> fetchGleis({
    required String evaNumber,
    required String trainName,
    String? stationName,
    DateTime? departureTime,
    double? lat,
    double? lon,
    String? stopId,
    String? parentId,
  }) async {
    final rawEva = evaNumber.trim();
    final train = trainName.trim();
    final station = stationName?.trim() ?? '';
    final eva = (await _resolveEva(
          rawEva: rawEva,
          station: station,
          lat: lat,
          lon: lon,
          stopId: stopId,
          parentId: parentId,
        )) ??
        rawEva;
    if ((eva.isEmpty && station.isEmpty) || train.isEmpty || _baseUrl.isEmpty) return null;

    final timeKey = departureTime == null
        ? null
        : () {
            final u = departureTime.toUtc();
            return DateTime.utc(u.year, u.month, u.day, u.hour, u.minute).toIso8601String();
          }();
    final key = '$eva-$train-${timeKey ?? ''}';
    final now = _now();
    final exp = _cacheExpiry[key];
    if (exp != null && exp.isAfter(now)) {
      return _cache[key];
    }
    _cache.remove(key);
    _cacheExpiry.remove(key);

    final pending = _inFlight[key];
    if (pending != null) return pending;

    final future = _fetchWithSlot(
      key: key,
      eva: eva,
      train: train,
      station: station,
      timeKey: timeKey,
    ).whenComplete(() {
      _inFlight.remove(key);
    });
    _inFlight[key] = future;
    return future;
  }

  Future<GleisInfo?> _fetchWithSlot({
    required String key,
    required String eva,
    required String train,
    required String station,
    required String? timeKey,
  }) {
    return _withSlot(() async {
      try {
        final params = <String>[
          'eva=${Uri.encodeQueryComponent(eva)}',
          'train=${Uri.encodeComponent(train)}',
          if (station.isNotEmpty) 'station=${Uri.encodeComponent(station)}',
          if (timeKey != null) 'time=${Uri.encodeComponent(timeKey)}',
        ];
        final uri = Uri.parse('$_baseUrl/api/gleis?${params.join('&')}');
        final res = await _client.get(uri, headers: const {'Accept': 'application/json'}).timeout(timeout);
        if (res.statusCode != 200) return null;
        final decoded = jsonDecode(utf8.decode(res.bodyBytes));
        if (decoded is! Map<String, dynamic>) return null;
        final info = GleisInfo.fromJson(decoded);
        if (info.effectiveGleis == null) return null;
        _cache[key] = info;
        _cacheExpiry[key] = _now().add(cacheTtl);
        return info;
      } catch (_) {
        return null;
      }
    });
  }

  /// Bổ sung thông tin đường ray cho các chặng tàu hỏa còn thiếu `track` (hoặc tất cả nếu [onlyMissing] = false).
  Future<Journey> enrichJourney(Journey journey, {bool onlyMissing = true}) async {
    final targets =
        <int, (String eva, String train, String station, DateTime? depTime, StopPoint from)>{};
    for (var i = 0; i < journey.legs.length; i++) {
      final leg = journey.legs[i];
      if (leg.isWalk || leg.isSev || leg.mode == 'BUS' || leg.mode == 'COACH') continue;
      if (onlyMissing && (leg.from.track?.trim().isNotEmpty ?? false)) continue;
      final eva = leg.fromStationEva ?? '';
      final station = leg.from.name.trim();
      final train = leg.lineName;
      if ((eva.isEmpty && station.isEmpty && leg.from.lat == null) || train.isEmpty) continue;
      targets[i] = (eva, train, station, leg.from.time.planned ?? leg.from.time.actual, leg.from);
    }
    if (targets.isEmpty) return journey;

    final entries = targets.entries.toList();
    final infos = await Future.wait([
      for (final e in entries)
        fetchGleis(
          evaNumber: e.value.$1,
          trainName: e.value.$2,
          stationName: e.value.$3,
          departureTime: e.value.$4,
          lat: e.value.$5.lat,
          lon: e.value.$5.lon,
          stopId: e.value.$5.stopId,
          parentId: e.value.$5.parentId,
        ),
    ]);

    var changed = false;
    final updatedLegs = [...journey.legs];
    for (var idx = 0; idx < entries.length; idx++) {
      final info = infos[idx];
      final effective = info?.effectiveGleis;
      if (info == null || effective == null) continue;
      final legIndex = entries[idx].key;
      final leg = updatedLegs[legIndex];
      final planned = info.plannedGleis ?? leg.from.plannedTrack ?? effective;
      final isTrackChanged = info.isChanged || (planned != effective);
      if (leg.from.track == effective &&
          leg.from.plannedTrack == planned &&
          leg.from.trackChanged == isTrackChanged) {
        continue;
      }
      updatedLegs[legIndex] = leg.copyWith(
        from: leg.from.copyWithTrack(
          track: effective,
          plannedTrack: planned,
          trackChanged: isTrackChanged,
        ),
      );
      changed = true;
    }
    if (!changed) return journey;
    final anyTrackChanged = updatedLegs.any((l) => l.from.trackChanged || l.to.trackChanged);
    return journey.copyWith(legs: updatedLegs, trackChanged: journey.trackChanged || anyTrackChanged);
  }
}
