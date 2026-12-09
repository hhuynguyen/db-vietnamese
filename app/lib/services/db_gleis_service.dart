import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;

import '../domain/models/journey.dart';
import '../models/gleis_info.dart';

const defaultGleisProxyUrl = String.fromEnvironment(
  'PROXY_URL',
  defaultValue: 'https://bahn-gleis-proxy.nguyenhhuy0703.workers.dev',
);

/// Service bổ sung thông tin đường ray (Gleis / đổi ray) từ Cloudflare Worker Proxy (DB RIS::Boards).
/// Theo mô hình Safe Fallback: mọi lỗi mạng / timeout đều trả về `null`, không làm gián đoạn UI.
class DbGleisService {
  DbGleisService({
    http.Client? client,
    String? baseUrl,
    this.timeout = const Duration(milliseconds: 3500),
    this.cacheTtl = const Duration(seconds: 60),
    DateTime Function()? now,
  }) : _client = client ?? http.Client(),
       _baseUrl = _normalizeBaseUrl(baseUrl ?? defaultGleisProxyUrl),
       _now = now ?? DateTime.now;

  final http.Client _client;
  final String _baseUrl;
  final Duration timeout;
  final Duration cacheTtl;
  final DateTime Function() _now;

  final Map<String, GleisInfo> _cache = {};
  final Map<String, DateTime> _cacheExpiry = {};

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

  static Future<Map<String, String>>? _assetEvaFuture;

  static Future<Map<String, String>> _loadAssetEvaMap() {
    return _assetEvaFuture ??= () async {
      try {
        final raw = await rootBundle.loadString('assets/data/db_eva.json');
        final decoded = jsonDecode(raw);
        if (decoded is! Map) return const <String, String>{};
        return {
          for (final e in decoded.entries)
            if (e.key is String && e.value is String) e.key as String: e.value as String,
        };
      } catch (_) {
        return const <String, String>{};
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

  static String? _lookupInMap(Map<String, String> map, String station) {
    if (map.isEmpty) return null;
    final rawLower = station.trim().toLowerCase();
    if (map.containsKey(rawLower)) return map[rawLower];
    final normalized = normalizeStationKeyForEva(station);
    if (map.containsKey(normalized)) return map[normalized];
    final noParens = normalized.replaceAll(RegExp(r'\s*\([^)]*\)\s*'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
    if (map.containsKey(noParens)) return map[noParens];
    for (final variant in [normalized, noParens]) {
      final ascii = variant
          .replaceAll('ä', 'ae')
          .replaceAll('ö', 'oe')
          .replaceAll('ü', 'ue')
          .replaceAll('ß', 'ss');
      if (map.containsKey(ascii)) return map[ascii];
    }
    return null;
  }

  static Future<String?> _resolveEva(String rawEva, String station) async {
    if (_eva7Pattern.hasMatch(rawEva)) return rawEva;
    if (station.isEmpty) return null;
    final fromKnown = _lookupInMap(_knownEva, station);
    if (fromKnown != null) return fromKnown;
    final assetMap = await _loadAssetEvaMap();
    return _lookupInMap(assetMap, station);
  }

  /// Lấy thông tin đường ray cho ga [evaNumber] (hoặc [stationName]) và chuyến tàu [trainName].
  /// Trả về `null` nếu thiếu tham số, quá thời gian (3.5s) hoặc có lỗi.
  Future<GleisInfo?> fetchGleis({
    required String evaNumber,
    required String trainName,
    String? stationName,
    DateTime? departureTime,
  }) async {
    final rawEva = evaNumber.trim();
    final train = trainName.trim();
    final station = stationName?.trim() ?? '';
    final eva = (await _resolveEva(rawEva, station)) ?? rawEva;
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
  }

  /// Bổ sung thông tin đường ray cho các chặng tàu hỏa còn thiếu `track` (hoặc tất cả nếu [onlyMissing] = false).
  Future<Journey> enrichJourney(Journey journey, {bool onlyMissing = true}) async {
    final targets = <int, (String eva, String train, String station, DateTime? depTime)>{};
    for (var i = 0; i < journey.legs.length; i++) {
      final leg = journey.legs[i];
      if (leg.isWalk || leg.isSev || leg.mode == 'BUS' || leg.mode == 'COACH') continue;
      if (onlyMissing && (leg.from.track?.isNotEmpty ?? false)) continue;
      final eva = leg.fromStationEva ?? '';
      final station = leg.from.name.trim();
      final train = leg.lineName;
      if ((eva.isEmpty && station.isEmpty) || train.isEmpty) continue;
      targets[i] = (eva, train, station, leg.from.time.planned ?? leg.from.time.actual);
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
