/// Mô hình lộ trình đã được proxy chuẩn hóa (xem proxy/src/normalize.js).
library;

import '../../data/transitous/berlin_time.dart';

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

  static final _eva80Pattern = RegExp(r'(?:^|[^0-9])(80\d{5})(?:[^0-9]|$)');
  static final _eva7Pattern = RegExp(r'(?:^|[^0-9])(\d{7})(?:[^0-9]|$)');

  /// Mã EVA 7 chữ số của ga (ưu tiên đầu 80xxxxx), fallback về parentId / stopId.
  String? get evaNumber {
    for (final raw in [parentId, stopId]) {
      if (raw == null || raw.trim().isEmpty) continue;
      final m80 = _eva80Pattern.firstMatch(raw);
      if (m80 != null) return m80.group(1);
    }
    for (final raw in [parentId, stopId]) {
      if (raw == null || raw.trim().isEmpty) continue;
      final m7 = _eva7Pattern.firstMatch(raw);
      if (m7 != null) return m7.group(1);
    }
    for (final raw in [parentId, stopId]) {
      if (raw != null && raw.trim().isNotEmpty) return raw.trim();
    }
    return null;
  }

  StopPoint copyWithTrack({String? track, String? plannedTrack, bool? trackChanged}) => StopPoint(
    name: name,
    time: time,
    stopId: stopId,
    parentId: parentId,
    lat: lat,
    lon: lon,
    track: track ?? this.track,
    plannedTrack: plannedTrack ?? this.plannedTrack,
    trackChanged: trackChanged ?? this.trackChanged,
    cancelled: cancelled,
  );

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

/// Mức độ đông dự kiến của chặng / chuyến tàu (Auslastung).
enum OccupancyLevel {
  low,
  medium,
  high,
  veryHigh;

  static OccupancyLevel? fromJson(Object? raw) {
    if (raw is! String) return null;
    switch (raw.trim().toLowerCase()) {
      case 'low':
      case 'empty':
      case 'many_seats_available':
      case 'few_passengers':
        return OccupancyLevel.low;
      case 'medium':
      case 'moderate':
      case 'few_seats_available':
        return OccupancyLevel.medium;
      case 'high':
      case 'crowded':
      case 'standing_room_only':
      case 'crushed_standing_room_only':
        return OccupancyLevel.high;
      case 'veryhigh':
      case 'very_high':
      case 'full':
      case 'not_accepting_passengers':
        return OccupancyLevel.veryHigh;
      default:
        return null;
    }
  }
}

/// Trạng thái chạy thực tế của toàn bộ chuyến đi so với thời điểm hiện tại.
enum JourneyRunPhase { upcoming, inProgress, completed }

/// Ước lượng mức độ đông dự kiến cho một chặng (ưu tiên dữ liệu API nếu có).
OccupancyLevel estimateLegOccupancy(Leg leg) {
  if (leg.occupancy != null) return leg.occupancy!;
  final dep = leg.from.time.actual ?? leg.from.time.planned;
  if (dep == null) return OccupancyLevel.medium;
  final b = toBerlin(dep);
  final h = b.hour;
  final wd = b.weekday; // 1=Mon .. 7=Sun
  if (h >= 21 || h < 6) return OccupancyLevel.low;
  if (leg.isFastTrain) {
    if ((wd == DateTime.friday && h >= 14 && h <= 19) || (wd == DateTime.sunday && h >= 15 && h <= 20)) {
      return OccupancyLevel.veryHigh;
    }
    if ((wd == DateTime.monday && h >= 7 && h <= 10) ||
        ((wd == DateTime.thursday || wd == DateTime.friday) && h >= 12 && h <= 14)) {
      return OccupancyLevel.high;
    }
  }
  if (wd <= DateTime.friday && ((h >= 7 && h <= 8) || (h >= 16 && h <= 18))) {
    return OccupancyLevel.high;
  }
  if ((h >= 9 && h <= 15) || (h >= 19 && h <= 20) || wd >= DateTime.saturday) {
    return OccupancyLevel.medium;
  }
  return OccupancyLevel.low;
}

/// Mức độ đông dự kiến cao nhất trong các chặng phương tiện của chuyến đi.
OccupancyLevel? estimateJourneyOccupancy(Journey journey) {
  OccupancyLevel? worst;
  for (final leg in journey.transitLegs) {
    final est = estimateLegOccupancy(leg);
    if (worst == null || est.index > worst.index) worst = est;
  }
  return worst;
}

/// Xác định chuyến đi sắp chạy, đang chạy hay đã kết thúc theo thời điểm [now].
JourneyRunPhase journeyRunPhase(Journey j, DateTime now) {
  if (j.status == JourneyStatus.cancelled) return JourneyRunPhase.upcoming;
  final dep = (j.departure.actual ?? j.departure.planned)?.toUtc();
  final arr = (j.arrival.actual ?? j.arrival.planned)?.toUtc();
  if (dep == null || arr == null || !arr.isAfter(dep)) return JourneyRunPhase.upcoming;
  final t = now.toUtc();
  if (!t.isBefore(arr)) return JourneyRunPhase.completed;
  if (!t.isBefore(dep)) return JourneyRunPhase.inProgress;
  return JourneyRunPhase.upcoming;
}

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
    this.occupancy,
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
  final OccupancyLevel? occupancy;

  bool get isWalk => kind == LegKind.walk;
  String? get fromStationEva => from.evaNumber;
  String get lineName => (line ?? '').trim();

  Leg copyWith({StopPoint? from}) => Leg(
    kind: kind,
    mode: mode,
    modeLabel: modeLabel,
    durationMin: durationMin,
    from: from ?? this.from,
    to: to,
    line: line,
    color: color,
    textColor: textColor,
    headsign: headsign,
    agency: agency,
    realtime: realtime,
    cancelled: cancelled,
    stops: stops,
    alerts: alerts,
    distanceM: distanceM,
    occupancy: occupancy,
  );

  static final _fastLinePattern = RegExp(r'^(ICE|IC|EC|ECE|TGV|RJ|RJX|NJ|FLX|EST)\b', caseSensitive: false);
  static final _flixTrainPattern = RegExp(r'^FLX\b|flixtrain', caseSensitive: false);
  static final _sevPrefixPattern = RegExp(r'^SEV\b', caseSensitive: false);
  static final _railLinePattern = RegExp(r'^(RE|RB|S|ICE|IC|EC|ECE|IRE|MEX|FEX|U)\s*\d+', caseSensitive: false);

  bool get isFastTrain {
    if (isWalk) return false;
    if (mode == 'HIGHSPEED_RAIL' || mode == 'LONG_DISTANCE' || mode == 'NIGHT_RAIL') return true;
    final l = (line ?? '').trim();
    return l.isNotEmpty && _fastLinePattern.hasMatch(l);
  }

  /// Xe buýt thay thế tàu (Schienenersatzverkehr): chạy bằng mode BUS/COACH nhưng mang số hiệu tuyến tàu (vd RE1).
  bool get isSev {
    if (isWalk) return false;
    if (mode != 'BUS' && mode != 'COACH') return false;
    final l = (line ?? '').trim();
    if (l.isEmpty) return false;
    return _sevPrefixPattern.hasMatch(l) || _railLinePattern.hasMatch(l);
  }

  String get displayLine {
    final l = (line ?? '').trim();
    if (isSev) return _sevPrefixPattern.hasMatch(l) ? l : 'SEV $l';
    return l.isNotEmpty ? l : modeLabel;
  }

  String get displayModeLabel => isSev ? 'Xe buýt thay thế tàu (SEV)' : modeLabel;

  String? get trackFallbackLabel {
    if (isSev) return 'Bến xe SEV';
    if (mode == 'BUS' || mode == 'COACH') return 'Bến xe buýt';
    return null;
  }

  bool get isFlixBus {
    if (isWalk) return false;
    if (mode == 'COACH') return true;
    final a = (agency ?? '').toLowerCase();
    final l = (line ?? '').toLowerCase();
    return a.contains('flixbus') || l.contains('flixbus') || (mode == 'BUS' && a.contains('flix'));
  }

  bool get isFlixTrain {
    if (isWalk) return false;
    final a = (agency ?? '').toLowerCase();
    final l = (line ?? '').trim();
    if (a.contains('flixtrain')) return true;
    if (mode != 'BUS' && mode != 'COACH' && a.contains('flix')) return true;
    return l.isNotEmpty && _flixTrainPattern.hasMatch(l);
  }

  bool get isFlix => isFlixBus || isFlixTrain;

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
    occupancy: OccupancyLevel.fromJson(j['occupancy']),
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
  bool get usesFastTrain => transitLegs.any((l) => l.isFastTrain);
  bool get usesFlixBus => transitLegs.any((l) => l.isFlixBus);
  bool get usesFlix => transitLegs.any((l) => l.isFlix);

  Journey copyWith({List<Leg>? legs, bool? trackChanged}) => Journey(
    id: id,
    departure: departure,
    arrival: arrival,
    durationMin: durationMin,
    transfersCount: transfersCount,
    status: status,
    hasRealtime: hasRealtime,
    trackChanged: trackChanged ?? this.trackChanged,
    tightTransfer: tightTransfer,
    transfers: transfers,
    legs: legs ?? this.legs,
    lines: lines,
  );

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
