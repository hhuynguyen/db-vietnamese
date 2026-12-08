/// Mô hình lộ trình đã được proxy chuẩn hóa (xem proxy/src/normalize.js).
library;

DateTime? _date(Object? v) => v is String ? DateTime.tryParse(v) : null;

/// Một mốc giờ: giờ theo lịch (planned) và giờ thực tế/dự báo (actual).
class TimePoint {
  const TimePoint({
    required this.planned,
    required this.actual,
    required this.plannedText,
    required this.actualText,
    required this.delayMin,
    required this.realtime,
  });

  final DateTime? planned;
  final DateTime? actual;
  final String plannedText;
  final String actualText;
  final int delayMin;
  final bool realtime;

  bool get isDelayed => delayMin >= 1;
  bool get isEarly => delayMin < 0;

  factory TimePoint.fromJson(Map<String, dynamic>? j) {
    final m = j ?? const {};
    return TimePoint(
      planned: _date(m['planned']),
      actual: _date(m['actual']),
      plannedText: (m['plannedText'] ?? m['actualText'] ?? '--:--') as String,
      actualText: (m['actualText'] ?? m['plannedText'] ?? '--:--') as String,
      delayMin: (m['delayMin'] as num?)?.toInt() ?? 0,
      realtime: m['realtime'] == true,
    );
  }
}

class StopPoint {
  const StopPoint({
    required this.name,
    required this.time,
    this.stopId,
    this.parentId,
    this.lat,
    this.lon,
    this.track,
    this.plannedTrack,
    this.trackChanged = false,
    this.cancelled = false,
  });

  final String name;
  final TimePoint time;
  final String? stopId;
  final String? parentId;
  final double? lat;
  final double? lon;
  final String? track;
  final String? plannedTrack;
  final bool trackChanged;
  final bool cancelled;

  factory StopPoint.fromJson(Map<String, dynamic> j, {String timeKey = 'time'}) {
    final timeJson = (j[timeKey] ?? j['departure'] ?? j['arrival']) as Map<String, dynamic>?;
    return StopPoint(
      name: (j['name'] ?? '') as String,
      time: TimePoint.fromJson(timeJson),
      stopId: j['stopId'] as String?,
      parentId: j['parentId'] as String?,
      lat: (j['lat'] as num?)?.toDouble(),
      lon: (j['lon'] as num?)?.toDouble(),
      track: j['track'] as String?,
      plannedTrack: j['plannedTrack'] as String?,
      trackChanged: j['trackChanged'] == true,
      cancelled: j['cancelled'] == true,
    );
  }
}

enum LegKind { transit, walk }

class Leg {
  const Leg({
    required this.kind,
    required this.mode,
    required this.modeLabel,
    required this.durationMin,
    required this.from,
    required this.to,
    this.line,
    this.color,
    this.textColor,
    this.headsign,
    this.agency,
    this.realtime = false,
    this.cancelled = false,
    this.stops = const [],
    this.alerts = const [],
    this.distanceM,
  });

  final LegKind kind;
  final String mode;
  final String modeLabel;
  final int durationMin;
  final StopPoint from;
  final StopPoint to;
  final String? line;

  /// Màu tuyến dạng "#408335" (từ dữ liệu hãng vận tải), có thể không có.
  final String? color;
  final String? textColor;
  final String? headsign;
  final String? agency;
  final bool realtime;
  final bool cancelled;
  final List<StopPoint> stops;
  final List<String> alerts;
  final int? distanceM;

  bool get isWalk => kind == LegKind.walk;

  factory Leg.fromJson(Map<String, dynamic> j) => Leg(
    kind: j['kind'] == 'walk' ? LegKind.walk : LegKind.transit,
    mode: (j['mode'] ?? '') as String,
    modeLabel: (j['modeLabel'] ?? '') as String,
    durationMin: (j['durationMin'] as num?)?.toInt() ?? 0,
    from: StopPoint.fromJson(j['from'] as Map<String, dynamic>),
    to: StopPoint.fromJson(j['to'] as Map<String, dynamic>),
    line: j['line'] as String?,
    color: j['color'] as String?,
    textColor: j['textColor'] as String?,
    headsign: j['headsign'] as String?,
    agency: j['agency'] as String?,
    realtime: j['realtime'] == true,
    cancelled: j['cancelled'] == true,
    stops: [
      for (final s in (j['stops'] as List? ?? const []))
        StopPoint.fromJson(s as Map<String, dynamic>, timeKey: 'departure'),
    ],
    alerts: [for (final a in (j['alerts'] as List? ?? const [])) a.toString()],
    distanceM: (j['distanceM'] as num?)?.toInt(),
  );
}

/// Một lần đổi tàu (Umstieg) giữa hai chặng có phương tiện.
class Transfer {
  const Transfer({
    required this.station,
    required this.minutes,
    required this.plannedMinutes,
    required this.tight,
    required this.missed,
    this.stationId,
    this.lat,
    this.lon,
    this.arriveActual,
    this.departTrack,
    this.departTrackChanged = false,
    this.nextLine,
  });

  final String station;
  final int minutes;
  final int plannedMinutes;
  final bool tight;
  final bool missed;
  final String? stationId;
  final double? lat;
  final double? lon;
  final DateTime? arriveActual;
  final String? departTrack;
  final bool departTrackChanged;
  final String? nextLine;

  bool get needsAttention => tight || missed;

  factory Transfer.fromJson(Map<String, dynamic> j) => Transfer(
    station: (j['station'] ?? '') as String,
    minutes: (j['minutes'] as num?)?.toInt() ?? 0,
    plannedMinutes: (j['plannedMinutes'] as num?)?.toInt() ?? 0,
    tight: j['tight'] == true,
    missed: j['missed'] == true,
    stationId: j['stationId'] as String?,
    lat: (j['lat'] as num?)?.toDouble(),
    lon: (j['lon'] as num?)?.toDouble(),
    arriveActual: _date(j['arriveActual']),
    departTrack: j['departTrack'] as String?,
    departTrackChanged: j['departTrackChanged'] == true,
    nextLine: j['nextLine'] as String?,
  );
}

enum JourneyStatus { onTime, delayed, cancelled, missedTransfer }

class Journey {
  const Journey({
    required this.id,
    required this.departure,
    required this.arrival,
    required this.durationMin,
    required this.transfersCount,
    required this.status,
    required this.hasRealtime,
    required this.trackChanged,
    required this.tightTransfer,
    required this.transfers,
    required this.legs,
    required this.lines,
  });

  final String id;
  final TimePoint departure;
  final TimePoint arrival;
  final int durationMin;
  final int transfersCount;
  final JourneyStatus status;
  final bool hasRealtime;
  final bool trackChanged;
  final bool tightTransfer;
  final List<Transfer> transfers;
  final List<Leg> legs;
  final List<String> lines;

  Iterable<Leg> get transitLegs => legs.where((l) => !l.isWalk);
  Leg? get firstTransit => transitLegs.isEmpty ? null : transitLegs.first;

  /// Lần đổi tàu đầu tiên cần chú ý (gấp < 5 phút hoặc đã lỡ).
  Transfer? get criticalTransfer {
    for (final t in transfers) {
      if (t.needsAttention) return t;
    }
    return null;
  }

  bool get needsAlternative =>
      status == JourneyStatus.cancelled || status == JourneyStatus.missedTransfer || tightTransfer;

  factory Journey.fromJson(Map<String, dynamic> j) => Journey(
    id: (j['id'] ?? '') as String,
    departure: TimePoint.fromJson(j['departure'] as Map<String, dynamic>?),
    arrival: TimePoint.fromJson(j['arrival'] as Map<String, dynamic>?),
    durationMin: (j['durationMin'] as num?)?.toInt() ?? 0,
    transfersCount: (j['transfersCount'] as num?)?.toInt() ?? 0,
    status: switch (j['status']) {
      'cancelled' => JourneyStatus.cancelled,
      'missedTransfer' => JourneyStatus.missedTransfer,
      'delayed' => JourneyStatus.delayed,
      _ => JourneyStatus.onTime,
    },
    hasRealtime: j['hasRealtime'] == true,
    trackChanged: j['trackChanged'] == true,
    tightTransfer: j['tightTransfer'] == true,
    transfers: [for (final t in (j['transfers'] as List? ?? const [])) Transfer.fromJson(t as Map<String, dynamic>)],
    legs: [for (final l in (j['legs'] as List? ?? const [])) Leg.fromJson(l as Map<String, dynamic>)],
    lines: [for (final l in (j['lines'] as List? ?? const [])) l.toString()],
  );
}

class JourneyResult {
  const JourneyResult({
    required this.journeys,
    required this.sourceText,
    required this.disclaimer,
    required this.fetchedAt,
    this.laterCursor,
    this.earlierCursor,
  });

  final List<Journey> journeys;
  final String sourceText;
  final String disclaimer;
  final DateTime fetchedAt;
  final String? laterCursor;
  final String? earlierCursor;

  factory JourneyResult.fromJson(Map<String, dynamic> j) => JourneyResult(
    journeys: [for (final x in (j['journeys'] as List? ?? const [])) Journey.fromJson(x as Map<String, dynamic>)],
    sourceText: ((j['source'] as Map?)?['text'] ?? 'Dữ liệu: Transitous (transitous.org)') as String,
    disclaimer: (j['disclaimer'] ?? '') as String,
    fetchedAt: _date(j['fetchedAt']) ?? DateTime.now(),
    laterCursor: j['laterCursor'] as String?,
    earlierCursor: j['earlierCursor'] as String?,
  );
}
