import 'package:material_ui/material_ui.dart';

import '../data/repositories/journey_repository.dart';
import '../domain/models/journey.dart';
import '../domain/models/station.dart';
import '../domain/models/transit_group.dart';
import '../services/db_gleis_service.dart';
import '../state/journey_search_controller.dart';
import '../state/settings_controller.dart';
import 'screens/alternatives_screen.dart';
import 'screens/journey_detail_screen.dart';

/// Gom các bước điều hướng dùng chung giữa màn hình kết quả, chi tiết và thay thế.
class AppNavigator {
  const AppNavigator({
    required this.repo,
    required this.settings,
    this.modes = const {},
    this.excludeFlixBus = true,
    this.gleisService,
  });
  final JourneyRepository repo;
  final SettingsController settings;

  /// Loại phương tiện người dùng đã chọn – lộ trình thay thế dùng cùng bộ lọc.
  final Set<TransitGroup> modes;
  final bool excludeFlixBus;
  final DbGleisService? gleisService;

  void openDetails(
    BuildContext context,
    Journey j, {
    required Station from,
    required Station to,
    void Function(Journey updated)? onJourneyUpdated,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => JourneyDetailScreen(
          journey: j,
          from: from,
          to: to,
          nav: this,
          gleisService: gleisService,
          onJourneyUpdated: onJourneyUpdated,
        ),
      ),
    );
  }

  /// "Tìm chuyến khác": các chuyến kế tiếp cùng tuyến, bắt đầu sau giờ đi của chuyến này.
  void openOtherTrains(BuildContext context, Journey j, {required Station from, required Station to}) {
    final base = j.departure.planned ?? j.departure.actual ?? DateTime.now();
    _openAlternatives(
      context,
      AlternativeRequest(
        title: 'Các chuyến khác',
        from: from,
        to: to,
        time: base.add(const Duration(minutes: 1)),
        excludeId: j.id,
      ),
    );
  }

  /// "Tìm lộ trình thay thế": từ ga đổi tàu (nếu chuyển tàu gấp/lỡ chuyến) hoặc từ ga đi (nếu hủy chuyến).
  void openAlternative(BuildContext context, Journey j, Transfer? t, {required Station from, required Station to}) {
    if (t == null) {
      _openAlternatives(
        context,
        AlternativeRequest(
          title: 'Lộ trình thay thế',
          from: from,
          to: to,
          time: j.departure.planned ?? DateTime.now(),
          excludeId: j.id,
        ),
      );
      return;
    }
    final transferStation = Station(name: t.station, id: t.stationId, lat: t.lat, lon: t.lon);
    _openAlternatives(
      context,
      AlternativeRequest(
        title: 'Lộ trình thay thế từ ${t.station}',
        from: transferStation,
        to: to,
        time: t.arriveActual ?? DateTime.now(),
      ),
    );
  }

  void _openAlternatives(BuildContext context, AlternativeRequest r) {
    final req = AlternativeRequest(
      title: r.title,
      from: r.from,
      to: r.to,
      time: r.time,
      excludeId: r.excludeId,
      modes: modes,
      excludeFlixBus: excludeFlixBus,
    );
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AlternativesScreen(
          controller: AlternativesController(repo, req, gleisService: gleisService)..load(),
          nav: this,
        ),
      ),
    );
  }
}
