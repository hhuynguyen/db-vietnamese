import 'dart:convert';

import 'package:flutter/services.dart';

import '../../domain/models/journey.dart';
import '../api/proxy_api_client.dart';
import '../../domain/models/station.dart';
import '../../domain/models/transit_group.dart';
import 'journey_repository.dart';

/// Kho dữ liệu mẫu (không cần mạng) để xem thử các trạng thái: trễ giờ, đổi đường ray,
/// chuyển tàu gấp < 5 phút, hủy chuyến. Bật bằng: --dart-define=DEMO=true
class DemoJourneyRepository implements JourneyRepository {
  @override
  Future<List<Station>> searchStations(String query) async {
    final q = query.toLowerCase();
    return [
      ...defaultFavoriteStations.where((s) => s.name.toLowerCase().contains(q)),
      const Station(
        name: 'Frankfurt (Main) Flughafen Fernbahnhof',
        city: 'Frankfurt am Main',
        lat: 50.0532,
        lon: 8.5701,
      ),
      const Station(name: 'Garmisch-Partenkirchen', city: 'Garmisch-Partenkirchen', lat: 47.4917, lon: 11.0973),
    ];
  }

  @override
  Future<JourneyResult> findJourneys({
    required Station from,
    required Station to,
    DateTime? time,
    String? cursor,
    Set<TransitGroup> modes = const {},
    bool excludeFlixBus = false,
    bool forceRefresh = false,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    final String raw;
    try {
      raw = await rootBundle.loadString('assets/demo/journeys.json');
    } catch (_) {
      // Bản web tải tệp dữ liệu mẫu qua mạng: máy chủ tắt/mất mạng thì báo rõ, không báo "lỗi không mong muốn".
      throw const AppException(busyMessage, isNetwork: true);
    }
    final json = jsonDecode(raw) as Map<String, dynamic>;
    return JourneyResult.fromJson({...json, 'laterCursor': null});
  }
}
