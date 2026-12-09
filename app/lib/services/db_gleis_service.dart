import 'dart:async';
import 'dart:convert';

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

  /// Lấy thông tin đường ray cho ga [evaNumber] (hoặc [stationName]) và chuyến tàu [trainName].
  /// Trả về `null` nếu thiếu tham số, quá thời gian (3.5s) hoặc có lỗi.
  Future<GleisInfo?> fetchGleis({
    required String evaNumber,
    required String trainName,
    String? stationName,
    DateTime? departureTime,
  }) async {
    final eva = evaNumber.trim();
    final train = trainName.trim();
    final station = stationName?.trim() ?? '';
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
