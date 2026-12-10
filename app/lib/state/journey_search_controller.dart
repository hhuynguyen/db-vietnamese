import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/api/proxy_api_client.dart';
import '../data/location/location_service.dart';
import '../data/repositories/journey_repository.dart';
import '../domain/models/journey.dart';
import '../domain/models/station.dart';
import '../domain/models/transit_group.dart';
import '../services/db_gleis_service.dart';

/// Tra lại mã ga cho các ga mặc định chỉ có tên + tọa độ.
Future<Station> resolveStation(JourneyRepository repo, Station s) async {
  if (s.id != null || s.isMyLocation) return s;
  try {
    final found = await repo.searchStations(s.name);
    return found.firstWhere((f) => f.sameAs(s), orElse: () => found.isNotEmpty && !s.hasCoordinates ? found.first : s);
  } catch (_) {
    return s; // proxy sẽ dùng tọa độ
  }
}

const _unexpected = 'Đã có lỗi khi đọc dữ liệu chuyến tàu. Bác/Cô/Chú vui lòng thử lại sau giây lát.';

bool _matchesFilters(Journey j, {required Set<TransitGroup> modes, bool excludeFlixBus = true}) {
  if (j.usesFlix) return false;
  if (modes.isNotEmpty && !modes.contains(TransitGroup.fast) && j.usesFastTrain) return false;
  return true;
}

/// Trạng thái màn hình tra cứu chính.
class JourneySearchController extends ChangeNotifier {
  JourneySearchController(this._repo, {this._location, this.gleisService});
  final JourneyRepository _repo;
  final LocationService? _location;
  final DbGleisService? gleisService;

  int _generation = 0;
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  /// Có thể dùng vị trí hiện tại làm ga đi không (tắt trong một số bài kiểm thử).
  bool get canUseLocation => _location != null;

  /// Đang chờ GPS.
  bool locating = false;

  /// Lỗi vị trí (tiếng Việt) và cách sửa, hiện ngay dưới nút "Dùng vị trí hiện tại".
  LocationException? locationError;

  Station? from;
  Station? to;

  /// null = đi ngay bây giờ.
  DateTime? departureTime;

  /// Loại phương tiện được chọn (mặc định: chỉ đi tàu chậm / D-Ticket).
  Set<TransitGroup> modes = {TransitGroup.regional, TransitGroup.local};

  /// Bỏ FlixBus và FlixTrain trên toàn hệ thống.
  bool excludeFlixBus = true;

  bool get slowOnly => !modes.contains(TransitGroup.fast);

  void setSlowOnly(bool slow) {
    modes = slow ? {TransitGroup.regional, TransitGroup.local} : TransitGroup.values.toSet();
    notifyListeners();
  }

  bool loading = false;
  bool loadingMore = false;
  bool loadingEarlier = false;
  String? error;
  List<Journey> journeys = const [];
  JourneyResult? lastResult;

  /// true nếu đang hiện kết quả cũ vì lần tải mới bị lỗi mạng.
  bool showingStale = false;

  bool get canSearch => from != null && to != null && !loading;

  void setFrom(Station s) {
    from = s;
    locationError = null;
    notifyListeners();
  }

  /// "Dùng vị trí hiện tại": hỏi quyền, chờ GPS rồi đặt làm ga đi.
  Future<void> useCurrentLocation() async {
    final service = _location;
    if (service == null || locating) return;
    locating = true;
    locationError = null;
    notifyListeners();
    try {
      final here = await service.currentStation();
      if (!isNearGermany(here.lat!, here.lon!)) {
        locationError = const LocationException(locationOutsideMessage);
      } else {
        from = here;
        // Đang hiện vị trí hiện tại ở ga đến (sau khi đổi chiều): bỏ để không trùng nhau.
        if (to?.isMyLocation ?? false) to = null;
      }
    } on LocationException catch (e) {
      locationError = e;
    } catch (_) {
      locationError = const LocationException(locationTimeoutMessage);
    } finally {
      locating = false;
      notifyListeners();
    }
  }

  /// Mở cài đặt vị trí / cài đặt ứng dụng theo gợi ý của lỗi hiện tại.
  Future<void> openLocationFix() async {
    final fix = locationError?.fix ?? LocationFix.none;
    if (fix != LocationFix.none) await _location?.openSettings(fix);
  }

  void setTo(Station s) {
    to = s;
    notifyListeners();
  }

  void setDepartureTime(DateTime? t) {
    departureTime = t;
    notifyListeners();
  }

  /// Bật/tắt một loại phương tiện; luôn giữ ít nhất một loại.
  void toggleMode(TransitGroup g) {
    if (modes.contains(g)) {
      if (modes.length == 1) return;
      modes = {...modes}..remove(g);
    } else {
      modes = {...modes, g};
    }
    notifyListeners();
  }

  void toggleExcludeFlixBus() {
    excludeFlixBus = !excludeFlixBus;
    notifyListeners();
  }

  void swap() {
    final f = from;
    from = to;
    to = f;
    notifyListeners();
  }

  Future<void> refresh() async {
    if (from == null || to == null) return;
    await search(forceRefresh: true);
  }

  Future<void> search({bool forceRefresh = false}) async {
    final f = from, t = to;
    if (f == null || t == null) {
      error = 'Bác/Cô/Chú vui lòng chọn cả ga đi và ga đến.';
      notifyListeners();
      return;
    }
    if (f.sameAs(t)) {
      error = 'Ga đi và ga đến đang trùng nhau. Vui lòng chọn lại.';
      notifyListeners();
      return;
    }
    final gen = ++_generation;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final rf = await resolveStation(_repo, f);
      final rt = await resolveStation(_repo, t);
      from = rf;
      to = rt;
      final res = await _repo.findJourneys(
        from: rf,
        to: rt,
        time: departureTime,
        modes: modes,
        excludeFlixBus: excludeFlixBus,
        forceRefresh: forceRefresh,
      );
      lastResult = res;
      journeys = res.journeys.where((j) => _matchesFilters(j, modes: modes, excludeFlixBus: excludeFlixBus)).toList();
      showingStale = false;
      if (journeys.isEmpty) {
        error = 'Không tìm thấy chuyến phù hợp. Bác/Cô/Chú thử giờ khác, ga khác hoặc thêm loại tàu.';
      } else {
        unawaited(_enrichJourneys(gen));
      }
    } on AppException catch (e) {
      error = e.message;
      showingStale = journeys.isNotEmpty;
    } catch (_) {
      error = _unexpected;
      showingStale = journeys.isNotEmpty;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  /// "Chuyến muộn hơn" / "Chuyến sớm hơn" (dùng con trỏ trang của Transitous hoặc lùi mốc giờ).
  Future<void> loadLater() => _page(later: true);

  Future<void> loadEarlier() async {
    if (lastResult?.earlierCursor != null) {
      await _page(later: false);
      return;
    }
    if (from == null || to == null || journeys.isEmpty || loadingMore || loadingEarlier) return;
    DateTime? earliest;
    for (final j in journeys) {
      final dt = j.departure.actual ?? j.departure.planned;
      if (dt != null && (earliest == null || dt.isBefore(earliest))) earliest = dt;
    }
    if (earliest == null) return;
    final gen = ++_generation;
    loadingEarlier = true;
    notifyListeners();
    try {
      final res = await _repo.findJourneys(
        from: from!,
        to: to!,
        time: earliest.subtract(const Duration(minutes: 45)),
        modes: modes,
        excludeFlixBus: excludeFlixBus,
      );
      final known = journeys.map((j) => j.id).toSet();
      final fresh = res.journeys
          .where((j) => !known.contains(j.id) && _matchesFilters(j, modes: modes, excludeFlixBus: excludeFlixBus))
          .toList();
      if (fresh.isNotEmpty) {
        journeys = [...fresh, ...journeys];
        lastResult = JourneyResult(
          journeys: journeys,
          sourceText: res.sourceText,
          disclaimer: res.disclaimer,
          fetchedAt: res.fetchedAt,
          laterCursor: lastResult?.laterCursor,
          earlierCursor: res.earlierCursor,
        );
        unawaited(_enrichJourneys(gen));
      }
    } on AppException catch (e) {
      error = e.message;
    } catch (_) {
      error = _unexpected;
    } finally {
      loadingEarlier = false;
      notifyListeners();
    }
  }

  Future<void> _page({required bool later}) async {
    final cursor = later ? lastResult?.laterCursor : lastResult?.earlierCursor;
    if (cursor == null || from == null || to == null || loadingMore || loadingEarlier) return;
    final gen = ++_generation;
    later ? loadingMore = true : loadingEarlier = true;
    notifyListeners();
    try {
      final res = await _repo.findJourneys(
        from: from!,
        to: to!,
        cursor: cursor,
        modes: modes,
        excludeFlixBus: excludeFlixBus,
      );
      final known = journeys.map((j) => j.id).toSet();
      final fresh = res.journeys
          .where((j) => !known.contains(j.id) && _matchesFilters(j, modes: modes, excludeFlixBus: excludeFlixBus))
          .toList();
      journeys = later ? [...journeys, ...fresh] : [...fresh, ...journeys];
      lastResult = JourneyResult(
        journeys: journeys,
        sourceText: res.sourceText,
        disclaimer: res.disclaimer,
        fetchedAt: res.fetchedAt,
        laterCursor: later ? res.laterCursor : lastResult?.laterCursor,
        earlierCursor: later ? lastResult?.earlierCursor : res.earlierCursor,
      );
      if (fresh.isNotEmpty) unawaited(_enrichJourneys(gen));
    } on AppException catch (e) {
      error = e.message;
    } catch (_) {
      error = _unexpected;
    } finally {
      loadingMore = false;
      loadingEarlier = false;
      notifyListeners();
    }
  }

  void applyUpdatedJourney(Journey updated) {
    final idx = journeys.indexWhere((j) => j.id == updated.id);
    if (idx == -1 || identical(journeys[idx], updated)) return;
    journeys = [...journeys]..[idx] = updated;
    notifyListeners();
  }

  Future<void> _enrichJourneys(int gen) async {
    final svc = gleisService;
    if (svc == null || journeys.isEmpty) return;
    final snapshot = List<Journey>.of(journeys);
    for (final original in snapshot) {
      if (_disposed || gen != _generation) return;
      final updated = await svc.enrichJourney(original, onlyMissing: true);
      if (_disposed || gen != _generation) return;
      if (!identical(updated, original)) {
        applyUpdatedJourney(updated);
      }
    }
  }
}

/// Yêu cầu tìm lộ trình thay thế / chuyến khác.
class AlternativeRequest {
  const AlternativeRequest({
    required this.title,
    required this.from,
    required this.to,
    required this.time,
    this.excludeId,
    this.modes = const {},
    this.excludeFlixBus = true,
  });
  final String title;
  final Station from;
  final Station to;
  final DateTime time;
  final String? excludeId;
  final Set<TransitGroup> modes;
  final bool excludeFlixBus;
}

/// Trạng thái màn hình "Lộ trình thay thế".
class AlternativesController extends ChangeNotifier {
  AlternativesController(this._repo, this.request, {this.gleisService});
  final JourneyRepository _repo;
  final AlternativeRequest request;
  final DbGleisService? gleisService;

  bool _disposed = false;
  int _generation = 0;
  bool loading = false;
  String? error;
  JourneyResult? result;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  List<Journey> get journeys => (result?.journeys ?? const [])
      .where(
        (j) =>
            j.id != request.excludeId &&
            j.status != JourneyStatus.cancelled &&
            _matchesFilters(j, modes: request.modes, excludeFlixBus: request.excludeFlixBus),
      )
      .toList();

  Future<void> load() async {
    final gen = ++_generation;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final from = await resolveStation(_repo, request.from);
      result = await _repo.findJourneys(
        from: from,
        to: request.to,
        time: request.time,
        modes: request.modes,
        excludeFlixBus: request.excludeFlixBus,
      );
      if (journeys.isEmpty) {
        error = 'Chưa tìm thấy lộ trình thay thế. Vui lòng hỏi nhân viên tại ga (DB Information).';
      } else {
        unawaited(_enrichAlternatives(gen));
      }
    } on AppException catch (e) {
      error = e.message;
    } catch (_) {
      error = _unexpected;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  void applyUpdatedJourney(Journey updated) {
    final res = result;
    if (res == null) return;
    final idx = res.journeys.indexWhere((j) => j.id == updated.id);
    if (idx == -1 || identical(res.journeys[idx], updated)) return;
    result = JourneyResult(
      journeys: [...res.journeys]..[idx] = updated,
      sourceText: res.sourceText,
      disclaimer: res.disclaimer,
      fetchedAt: res.fetchedAt,
      laterCursor: res.laterCursor,
      earlierCursor: res.earlierCursor,
    );
    notifyListeners();
  }

  Future<void> _enrichAlternatives(int gen) async {
    final svc = gleisService;
    final res = result;
    if (svc == null || res == null || res.journeys.isEmpty) return;
    final snapshot = List<Journey>.of(res.journeys);
    for (final original in snapshot) {
      if (_disposed || gen != _generation) return;
      final updated = await svc.enrichJourney(original, onlyMissing: true);
      if (_disposed || gen != _generation) return;
      if (!identical(updated, original)) {
        applyUpdatedJourney(updated);
      }
    }
  }
}
