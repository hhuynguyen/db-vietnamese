import 'package:flutter/foundation.dart';

import '../data/api/proxy_api_client.dart';
import '../data/location/location_service.dart';
import '../data/repositories/journey_repository.dart';
import '../domain/models/journey.dart';
import '../domain/models/station.dart';
import '../domain/models/transit_group.dart';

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

/// Trạng thái màn hình tra cứu chính.
class JourneySearchController extends ChangeNotifier {
  JourneySearchController(this._repo, {this._location});
  final JourneyRepository _repo;
  final LocationService? _location;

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

  /// Loại phương tiện được chọn (mặc định: tất cả).
  Set<TransitGroup> modes = TransitGroup.values.toSet();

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

  void swap() {
    final f = from;
    from = to;
    to = f;
    notifyListeners();
  }

  Future<void> search() async {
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
    loading = true;
    error = null;
    notifyListeners();
    try {
      final rf = await resolveStation(_repo, f);
      final rt = await resolveStation(_repo, t);
      from = rf;
      to = rt;
      final res = await _repo.findJourneys(from: rf, to: rt, time: departureTime, modes: modes);
      lastResult = res;
      journeys = res.journeys;
      showingStale = false;
      if (journeys.isEmpty) {
        error = 'Không tìm thấy chuyến phù hợp. Bác/Cô/Chú thử giờ khác, ga khác hoặc thêm loại tàu.';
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

  /// "Chuyến muộn hơn" / "Chuyến sớm hơn" (dùng con trỏ trang của Transitous).
  Future<void> loadLater() => _page(later: true);
  Future<void> loadEarlier() => _page(later: false);

  Future<void> _page({required bool later}) async {
    final cursor = later ? lastResult?.laterCursor : lastResult?.earlierCursor;
    if (cursor == null || from == null || to == null || loadingMore || loadingEarlier) return;
    later ? loadingMore = true : loadingEarlier = true;
    notifyListeners();
    try {
      final res = await _repo.findJourneys(from: from!, to: to!, cursor: cursor, modes: modes);
      final known = journeys.map((j) => j.id).toSet();
      final fresh = res.journeys.where((j) => !known.contains(j.id)).toList();
      journeys = later ? [...journeys, ...fresh] : [...fresh, ...journeys];
      lastResult = JourneyResult(
        journeys: journeys,
        sourceText: res.sourceText,
        disclaimer: res.disclaimer,
        fetchedAt: res.fetchedAt,
        laterCursor: later ? res.laterCursor : lastResult?.laterCursor,
        earlierCursor: later ? lastResult?.earlierCursor : res.earlierCursor,
      );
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
  });
  final String title;
  final Station from;
  final Station to;
  final DateTime time;
  final String? excludeId;
  final Set<TransitGroup> modes;
}

/// Trạng thái màn hình "Lộ trình thay thế".
class AlternativesController extends ChangeNotifier {
  AlternativesController(this._repo, this.request);
  final JourneyRepository _repo;
  final AlternativeRequest request;

  bool loading = false;
  String? error;
  JourneyResult? result;
  List<Journey> get journeys => (result?.journeys ?? const [])
      .where((j) => j.id != request.excludeId && j.status != JourneyStatus.cancelled)
      .toList();

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final from = await resolveStation(_repo, request.from);
      result = await _repo.findJourneys(from: from, to: request.to, time: request.time, modes: request.modes);
      if (journeys.isEmpty) error = 'Chưa tìm thấy lộ trình thay thế. Vui lòng hỏi nhân viên tại ga (DB Information).';
    } on AppException catch (e) {
      error = e.message;
    } catch (_) {
      error = _unexpected;
    } finally {
      loading = false;
      notifyListeners();
    }
  }
}
