import '../../domain/models/journey.dart';
import '../../domain/models/station.dart';
import '../../domain/models/transit_group.dart';
import '../api/proxy_api_client.dart';

/// Giao diện kho dữ liệu: UI/state chỉ phụ thuộc vào lớp này, dễ thay thế khi test hoặc lên iOS.
abstract class JourneyRepository {
  Future<List<Station>> searchStations(String query);

  Future<JourneyResult> findJourneys({
    required Station from,
    required Station to,
    DateTime? time,
    String? cursor,
    Set<TransitGroup> modes = const {},
    bool excludeFlixBus = true,
    bool forceRefresh = false,
  });
}

/// Gọi proxy; bộ nhớ đệm 60 giây nằm trong [ProxyApiClient] nên cùng tham số không gửi lại request.
class ProxyJourneyRepository implements JourneyRepository {
  ProxyJourneyRepository(this._api);
  final ProxyApiClient _api;

  @override
  Future<List<Station>> searchStations(String query) async {
    final body = await _api.getJson('/api/stations', {'q': query.trim()});
    return [for (final s in (body['stations'] as List? ?? const [])) Station.fromJson(s as Map<String, dynamic>)];
  }

  @override
  Future<JourneyResult> findJourneys({
    required Station from,
    required Station to,
    DateTime? time,
    String? cursor,
    Set<TransitGroup> modes = const {},
    bool excludeFlixBus = true,
    bool forceRefresh = false,
  }) async {
    final body = await _api.getJson(
      '/api/journeys',
      {
        'from': from.id,
        'fromLat': from.lat?.toString(),
        'fromLon': from.lon?.toString(),
        'to': to.id,
        'toLat': to.lat?.toString(),
        'toLon': to.lon?.toString(),
        // Tên chỉ để proxy hiển thị thay cho "START"/"END" của điểm tọa độ; không gửi tới Transitous.
        'fromName': from.isMyLocation ? from.name : null,
        'toName': to.isMyLocation ? to.name : null,
        // Làm tròn tới phút để các lần tra liên tiếp trùng khóa bộ nhớ đệm.
        'time': time == null
            ? null
            : DateTime.utc(
                time.toUtc().year,
                time.toUtc().month,
                time.toUtc().day,
                time.toUtc().hour,
                time.toUtc().minute,
              ).toIso8601String(),
        'cursor': cursor,
        'modes': TransitGroup.toQuery(modes),
        'noFlixBus': excludeFlixBus ? '1' : null,
      },
      forceRefresh: forceRefresh,
    );
    return JourneyResult.fromJson(body);
  }
}
