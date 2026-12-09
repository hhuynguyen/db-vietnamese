import '../../core/app_info.dart';
import '../../domain/models/journey.dart';
import '../../domain/models/station.dart';
import '../../domain/models/transit_group.dart';
import '../api/proxy_api_client.dart';
import '../transitous/aliases.dart';
import '../transitous/normalize.dart';
import '../transitous/transitous_client.dart';
import 'journey_repository.dart';

const sourceText =
    'Nguồn dữ liệu lịch trình: Transitous (https://transitous.org/sources/). '
    'Dữ liệu bản đồ & đường đi bộ © OpenStreetMap contributors.';

const noRouteMessage = 'Không tìm được lộ trình với hai ga này. Vui lòng chọn lại ga đi hoặc ga đến.';

/// Nhóm loại phương tiện dễ hiểu -> mã transitModes của Transitous (MOTIS).
const modeGroups = {
  TransitGroup.fast: ['HIGHSPEED_RAIL', 'LONG_DISTANCE', 'NIGHT_RAIL'],
  TransitGroup.regional: ['REGIONAL_FAST_RAIL', 'REGIONAL_RAIL', 'SUBURBAN'],
  TransitGroup.local: ['SUBWAY', 'METRO', 'TRAM', 'BUS', 'COACH', 'FERRY'],
};

/// Chọn không gì hoặc đủ cả 3 nhóm = mọi phương tiện (null), trừ khi bật [excludeFlixBus] (loại 'COACH').
String? transitModesFor(Set<TransitGroup> groups, {bool excludeFlixBus = false}) {
  final allOrEmpty = groups.isEmpty || groups.length >= TransitGroup.values.length;
  if (!excludeFlixBus && allOrEmpty) return null;
  final effective = allOrEmpty ? TransitGroup.values.toSet() : groups;
  final ordered = effective.toList()..sort((a, b) => a.index.compareTo(b.index));
  final modes = <String>{
    for (final g in ordered)
      for (final m in modeGroups[g]!)
        if (!excludeFlixBus || m != 'COACH') m,
  };
  return modes.join(',');
}

String? _coords(Station s) => s.hasCoordinates ? '${s.lat},${s.lon}' : null;

/// App gọi thẳng Transitous (không cần proxy): dùng được ở mọi nơi có Internet, kể cả 4G.
class TransitousJourneyRepository implements JourneyRepository {
  TransitousJourneyRepository([TransitousClient? client]) : _client = client ?? TransitousClient();
  final TransitousClient _client;

  @override
  Future<List<Station>> searchStations(String query) async {
    final q = toGermanQuery(query);
    if (q.length < 2) return const [];
    final body = await _guard(
      () => _client.getJson('/v1/geocode', {'text': q, 'language': 'de', 'type': 'STOP'}, longCache: true),
    );
    final seen = <String>{};
    final out = <Station>[];
    for (final raw in (body['items'] as List? ?? const [])) {
      if (raw is! Map<String, dynamic> || raw['type'] != 'STOP') continue;
      final s = normalizeStation(raw);
      final country = s['country'] as String?;
      if (country != null && country != 'DE') continue;
      if (!seen.add(s['name'] as String)) continue;
      out.add(Station.fromJson(s));
      if (out.length == 8) break;
    }
    return out;
  }

  @override
  Future<JourneyResult> findJourneys({
    required Station from,
    required Station to,
    DateTime? time,
    String? cursor,
    Set<TransitGroup> modes = const {},
    bool excludeFlixBus = false,
  }) async {
    final fromCoord = _coords(from), toCoord = _coords(to);
    final fromPlace = from.id ?? fromCoord;
    final toPlace = to.id ?? toCoord;
    if (fromPlace == null || toPlace == null) throw const AppException('Vui lòng chọn cả ga đi và ga đến.');
    if (fromPlace == toPlace) throw const AppException('Ga đi và ga đến đang trùng nhau.');

    Map<String, String?> params(String f, String t, String? c) => {
      'fromPlace': f,
      'toPlace': t,
      // Làm tròn tới phút để các lần tra liên tiếp trùng khóa bộ nhớ đệm.
      'time': time == null ? null : _minuteUtc(time),
      'pageCursor': c,
      'numItineraries': '5',
      'transitModes': transitModesFor(modes, excludeFlixBus: excludeFlixBus),
      'joinInterlinedLegs': 'true',
    };

    final raw = await _guard(() async {
      try {
        return await _client.getJson('/v5/plan', params(fromPlace, toPlace, cursor));
      } on TransitousException catch (e) {
        // Mã ga có thể đổi theo năm dữ liệu: thử lại bằng tọa độ nếu có.
        if (e.kind != 'badRequest' || (fromCoord == null && toCoord == null)) rethrow;
        return _client.getJson('/v5/plan', params(fromCoord ?? fromPlace, toCoord ?? toPlace, null));
      }
    });
    final plan = normalizePlan(
      raw,
      fromName: from.isMyLocation ? from.name : null,
      toName: to.isMyLocation ? to.name : null,
    );
    return JourneyResult.fromJson({
      ...plan,
      'source': {'name': 'Transitous', 'url': AppInfo.transitousSourcesUrl, 'text': sourceText},
      'disclaimer': AppInfo.disclaimer,
      'fetchedAt': DateTime.now().toUtc().toIso8601String(),
    });
  }

  static String _minuteUtc(DateTime t) {
    final u = t.toUtc();
    return DateTime.utc(u.year, u.month, u.day, u.hour, u.minute).toIso8601String();
  }

  /// Đổi lỗi kỹ thuật thành thông báo tiếng Việt dễ hiểu.
  static Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on TransitousException catch (e) {
      if (e.kind == 'badRequest') throw const AppException(noRouteMessage);
      throw const AppException(busyMessage, isNetwork: true);
    }
  }
}
