/// Chuẩn hóa dữ liệu thô của Transitous (MOTIS) thành dạng gọn, giống hệt đầu ra của
/// proxy/src/normalize.js, để dùng chung JourneyResult.fromJson.
library;

import 'berlin_time.dart';

const tightTransferMin = 5;

typedef Json = Map<String, dynamic>;

int _minutesBetween(String? a, String? b) {
  final da = a == null ? null : DateTime.tryParse(a);
  final db = b == null ? null : DateTime.tryParse(b);
  if (da == null || db == null) return 0;
  return (db.difference(da).inMilliseconds / 60000).round();
}

String? _str(Object? v) => v is String && v.isNotEmpty ? v : null;

/// Thời điểm: giờ theo lịch, giờ thực tế/dự báo, số phút trễ.
Json timePoint(String? planned, String? actual, bool realtime) {
  final p = planned ?? actual;
  final a = actual ?? planned;
  return {
    'planned': p,
    'actual': a,
    'plannedText': berlinTime(p),
    'actualText': berlinTime(a),
    'delayMin': p != null && a != null ? _minutesBetween(p, a) : 0,
    'realtime': realtime,
  };
}

String? _trackFromDescription(String? desc) {
  if (desc == null) return null;
  final m = RegExp(
    r'^(?:Gleis|Bstg\.?|Bahnsteig|Steig)\s+([0-9]+[a-zA-Z]?(?:\s+[a-zA-Z](?:-[a-zA-Z])?)?)$',
    caseSensitive: false,
  ).firstMatch(desc.trim());
  return m?.group(1)?.replaceAll(RegExp(r'\s+'), ' ');
}

Json _trackInfo(Json place) {
  final track = _str(place['track']);
  final planned = _str(place['scheduledTrack']);
  final fallback = (track == null && planned == null) ? _trackFromDescription(_str(place['description'])) : null;
  return {
    'track': track ?? planned ?? fallback,
    'plannedTrack': planned ?? track ?? fallback,
    'trackChanged': track != null && planned != null && track != planned,
  };
}

const _modeLabel = {
  'HIGHSPEED_RAIL': 'Tàu cao tốc',
  'LONG_DISTANCE': 'Tàu đường dài',
  'NIGHT_RAIL': 'Tàu đêm',
  'REGIONAL_FAST_RAIL': 'Tàu vùng nhanh',
  'REGIONAL_RAIL': 'Tàu vùng',
  'RAIL': 'Tàu hỏa',
  'SUBURBAN': 'Tàu S-Bahn',
  'SUBWAY': 'Tàu điện ngầm (U-Bahn)',
  'METRO': 'Tàu điện ngầm (U-Bahn)',
  'TRAM': 'Tàu điện (Tram)',
  'BUS': 'Xe buýt (Bus)',
  'COACH': 'Xe khách đường dài',
  'FERRY': 'Phà',
  'WALK': 'Đi bộ',
};

String modeLabel(String? mode) => _modeLabel[mode] ?? 'Phương tiện công cộng';

String _lineName(Json leg) {
  final short = (leg['routeShortName'] as String?)?.trim();
  final display = (leg['displayName'] as String?)?.trim();
  // ICE/IC thường chỉ có số trong routeShortName ("11"), displayName rõ hơn.
  if (display != null && display.isNotEmpty && (short == null || short.isEmpty || RegExp(r'^\d+$').hasMatch(short))) {
    final cleaned = display.replaceFirst(RegExp(r'\s*\(\d+\)$'), '');
    return cleaned.isEmpty ? display : cleaned;
  }
  if (short != null && short.isNotEmpty) return short;
  if (display != null && display.isNotEmpty) return display;
  return modeLabel(leg['mode'] as String?);
}

/// Màu tuyến từ GTFS ("408335" -> "#408335"); null nếu thiếu hoặc sai định dạng.
String? hexColor(Object? v) {
  final h = v is String ? v.trim().replaceFirst(RegExp(r'^#'), '') : '';
  return RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(h) ? '#${h.toUpperCase()}' : null;
}

const _agsCity = {
  '08111': 'Stuttgart',
  '09162': 'München',
  '06412': 'Frankfurt (Main)',
  '05315': 'Köln',
  '11000': 'Berlin',
  '02000': 'Hamburg',
  '05111': 'Düsseldorf',
  '05113': 'Essen',
  '05913': 'Dortmund',
  '05911': 'Bochum',
  '05112': 'Duisburg',
  '05124': 'Wuppertal',
  '05314': 'Bonn',
  '05334': 'Aachen',
  '05515': 'Münster',
  '05711': 'Bielefeld',
  '08212': 'Karlsruhe',
  '08222': 'Mannheim',
  '08221': 'Heidelberg',
  '08311': 'Freiburg',
  '08421': 'Ulm',
  '07315': 'Mainz',
  '07111': 'Koblenz',
  '07211': 'Trier',
  '10041': 'Saarbrücken',
  '06414': 'Wiesbaden',
  '06411': 'Darmstadt',
  '06611': 'Kassel',
  '09564': 'Nürnberg',
  '09761': 'Augsburg',
  '09663': 'Würzburg',
  '09362': 'Regensburg',
  '03241': 'Hannover',
  '03404': 'Osnabrück',
  '03101': 'Braunschweig',
  '04011': 'Bremen',
  '14713': 'Leipzig',
  '14612': 'Dresden',
  '14511': 'Chemnitz',
  '16051': 'Erfurt',
  '15003': 'Magdeburg',
  '15002': 'Halle (Saale)',
  '01002': 'Kiel',
  '01003': 'Lübeck',
  '13003': 'Rostock',
  '12054': 'Potsdam',
};

final _genericStationName = RegExp(
  r'^(hauptbahnhof|hbf|bahnhof|zob|busbahnhof)(\s*\([^)]*\))?$',
  caseSensitive: false,
);
final _agsCode = RegExp(r'de:(\d{5}):');

String? _cityFromIds(String? parentId, String? stopId) {
  for (final raw in [parentId, stopId]) {
    if (raw == null || raw.isEmpty) continue;
    final m = _agsCode.firstMatch(raw);
    if (m != null) {
      final city = _agsCity[m.group(1)];
      if (city != null) return city;
    }
  }
  return null;
}

/// Bổ sung tên thành phố nếu GTFS/DELFI chỉ trả "Hauptbahnhof" (vd "Hauptbahnhof" + mã 08111 -> "Stuttgart Hauptbahnhof").
String? qualifyGenericStationName(String? name, {String? stopId, String? parentId, String? city}) {
  if (name == null) return null;
  final trimmed = name.trim();
  if (!_genericStationName.hasMatch(trimmed)) return name;
  final resolvedCity = (city != null && city.trim().isNotEmpty)
      ? city.trim()
      : _cityFromIds(parentId, stopId);
  if (resolvedCity == null || resolvedCity.isEmpty) return name;
  return '$resolvedCity $trimmed';
}

/// Tên mặc định cho điểm theo tọa độ (MOTIS đặt tên "START"/"END").
const defaultPlaceLabels = {'START': 'Điểm xuất phát', 'END': 'Điểm đến'};

String? placeName(Json? p, Map<String, String> labels) {
  final name = p?['name'] as String?;
  if (p?['stopId'] == null && (name == 'START' || name == 'END')) {
    return labels[name] ?? defaultPlaceLabels[name];
  }
  return qualifyGenericStationName(
    name,
    stopId: _str(p?['stopId']),
    parentId: _str(p?['parentId']),
  );
}

Map<String, String> placeLabels({String? fromName, String? toName}) {
  String? clean(String? v) => v != null && v.trim().isNotEmpty && v.trim().length <= 80 ? v.trim() : null;
  return {'START': clean(fromName) ?? defaultPlaceLabels['START']!, 'END': clean(toName) ?? defaultPlaceLabels['END']!};
}

Json _stop(Json s) {
  final arr = _str(s['arrival']) ?? _str(s['scheduledArrival']);
  final dep = _str(s['departure']) ?? _str(s['scheduledDeparture']);
  return {
    'name': qualifyGenericStationName(_str(s['name']), stopId: _str(s['stopId']), parentId: _str(s['parentId'])),
    'stopId': s['stopId'],
    'arrival': arr == null ? null : timePoint(_str(s['scheduledArrival']), _str(s['arrival']), true),
    'departure': dep == null ? null : timePoint(_str(s['scheduledDeparture']), _str(s['departure']), true),
    ..._trackInfo(s),
    'cancelled': s['cancelled'] == true,
  };
}

Json _place(Json p, Map<String, String> labels, Json time) => {
  'name': placeName(p, labels),
  'stopId': p['stopId'],
  'parentId': p['parentId'],
  'lat': p['lat'],
  'lon': p['lon'],
  'time': time,
  ..._trackInfo(p),
};

Json normalizeLeg(Json leg, [Map<String, String> labels = defaultPlaceLabels]) {
  final isWalk = leg['mode'] == 'WALK';
  final from = (leg['from'] as Json?) ?? const {};
  final to = (leg['to'] as Json?) ?? const {};
  final realTime = leg['realTime'] == true;
  final base = <String, dynamic>{
    'kind': isWalk ? 'walk' : 'transit',
    'mode': leg['mode'],
    'modeLabel': modeLabel(leg['mode'] as String?),
    'durationMin': (((leg['duration'] as num?) ?? 0) / 60).round(),
    'from': _place(
      from,
      labels,
      timePoint(
        _str(leg['scheduledStartTime']) ?? _str(from['scheduledDeparture']),
        _str(leg['startTime']) ?? _str(from['departure']),
        realTime,
      ),
    ),
    'to': _place(
      to,
      labels,
      timePoint(
        _str(leg['scheduledEndTime']) ?? _str(to['scheduledArrival']),
        _str(leg['endTime']) ?? _str(to['arrival']),
        realTime,
      ),
    ),
  };
  if (isWalk) return {...base, 'distanceM': (((leg['distance'] as num?) ?? 0)).round()};
  final alerts = [
    for (final a in (leg['alerts'] as List? ?? const []))
      if (a is Json && (_str(a['headerText']) ?? _str(a['descriptionText'])) != null)
        _str(a['headerText']) ?? _str(a['descriptionText']),
  ].take(3).toList();
  return {
    ...base,
    'line': _lineName(leg),
    'color': hexColor(leg['routeColor']),
    'textColor': hexColor(leg['routeTextColor']),
    'headsign': leg['headsign'],
    'agency': _str(leg['agencyName']),
    'realtime': realTime,
    'cancelled': leg['cancelled'] == true || from['cancelled'] == true || to['cancelled'] == true,
    'stops': [for (final s in (leg['intermediateStops'] as List? ?? const [])) _stop(s as Json)],
    'alerts': alerts,
    'occupancy': leg['occupancy'] ?? leg['occupancyStatus'] ?? leg['loadFactor'] ?? leg['crowding'],
  };
}

Json _time(Json leg, String end) => (leg[end] as Json)['time'] as Json;

/// Thời gian đổi tàu giữa các chặng có phương tiện (bỏ qua chặng đi bộ ở giữa).
List<Json> computeTransfers(List<Json> legs) {
  final transit = legs.where((l) => l['kind'] == 'transit').toList();
  final out = <Json>[];
  for (var i = 0; i < transit.length - 1; i++) {
    final arrive = transit[i];
    final depart = transit[i + 1];
    final dFrom = depart['from'] as Json;
    final aTo = arrive['to'] as Json;
    final minutes = _minutesBetween(
      _time(arrive, 'to')['actual'] as String?,
      _time(depart, 'from')['actual'] as String?,
    );
    final planned = _minutesBetween(
      _time(arrive, 'to')['planned'] as String?,
      _time(depart, 'from')['planned'] as String?,
    );
    final missed = minutes < 0 || depart['cancelled'] == true || arrive['cancelled'] == true;
    out.add({
      'station': dFrom['name'],
      'stationId': dFrom['parentId'] ?? dFrom['stopId'],
      'lat': dFrom['lat'],
      'lon': dFrom['lon'],
      'arriveActual': _time(arrive, 'to')['actual'],
      'arriveTrack': aTo['track'],
      'departTrack': dFrom['track'],
      'departTrackChanged': dFrom['trackChanged'],
      'nextLine': depart['line'],
      'minutes': minutes,
      'plannedMinutes': planned,
      'tight': !missed && minutes < tightTransferMin,
      'missed': missed,
    });
  }
  return out;
}

Json normalizeItinerary(Json it, [Map<String, String> labels = defaultPlaceLabels]) {
  final legs = [for (final l in (it['legs'] as List? ?? const [])) normalizeLeg(l as Json, labels)];
  final transit = legs.where((l) => l['kind'] == 'transit').toList();
  final first = transit.isNotEmpty ? transit.first : (legs.isNotEmpty ? legs.first : null);
  final last = transit.isNotEmpty ? transit.last : (legs.isNotEmpty ? legs.last : null);
  final start = _str(it['startTime']);
  final end = _str(it['endTime']);
  final departure = first != null ? _time(first, 'from') : timePoint(start, start, false);
  final arrival = last != null ? _time(last, 'to') : timePoint(end, end, false);
  final transfers = computeTransfers(legs);
  final cancelled = transit.any((l) => l['cancelled'] == true);
  final trackChanged = transit.any(
    (l) => (l['from'] as Json)['trackChanged'] == true || (l['to'] as Json)['trackChanged'] == true,
  );
  final maxDelay = [0, departure['delayMin'] as int, arrival['delayMin'] as int].reduce((a, b) => a > b ? a : b);
  var status = 'onTime';
  if (cancelled) {
    status = 'cancelled';
  } else if (transfers.any((t) => t['missed'] == true)) {
    status = 'missedTransfer';
  } else if (maxDelay >= 1) {
    status = 'delayed';
  }
  return {
    'id': it['id'] ?? '$start-$end',
    'departure': departure,
    'arrival': arrival,
    // Tổng thời gian tính từ khi lên phương tiện đầu tiên đến khi xuống phương tiện cuối.
    'durationMin': _minutesBetween(departure['actual'] as String?, arrival['actual'] as String?),
    'totalDurationMin': (((it['duration'] as num?) ?? 0) / 60).round(),
    'transfersCount': transit.isEmpty ? 0 : transit.length - 1,
    'status': status,
    'hasRealtime': transit.any((l) => l['realtime'] == true),
    'trackChanged': trackChanged,
    'tightTransfer': transfers.any((t) => t['tight'] == true),
    'transfers': transfers,
    'legs': legs,
    'lines': [for (final l in transit) l['line']],
    'startTime': start,
    'endTime': end,
  };
}

bool _isFlixLeg(Json leg) {
  if (leg['kind'] == 'walk') return false;
  if (leg['mode'] == 'COACH') return true;
  final agency = (leg['agency'] as String? ?? '').toLowerCase();
  final line = (leg['line'] as String? ?? '').trim();
  return agency.contains('flix') || RegExp(r'^FLX\b|flix', caseSensitive: false).hasMatch(line);
}

/// [fromName]/[toName]: tên hiển thị khi ga đi/ga đến là tọa độ (ví dụ vị trí hiện tại).
Json normalizePlan(Json raw, {String? fromName, String? toName}) {
  final labels = placeLabels(fromName: fromName, toName: toName);
  final journeys = [
    for (final it in (raw['itineraries'] as List? ?? const [])) normalizeItinerary(it as Json, labels),
  ].where((j) => !(j['legs'] as List<Json>).any(_isFlixLeg)).toList();
  return {
    'from': raw['from'] == null ? null : placeName(raw['from'] as Json, labels),
    'to': raw['to'] == null ? null : placeName(raw['to'] as Json, labels),
    'journeys': journeys,
    'laterCursor': raw['nextPageCursor'],
    'earlierCursor': raw['previousPageCursor'],
  };
}

Json normalizeStation(Json s) {
  String? city;
  for (final a in (s['areas'] as List? ?? const [])) {
    if (a is Json && a['default'] == true) {
      city = a['name'] as String?;
      break;
    }
  }
  final name = qualifyGenericStationName(
    _str(s['name']),
    stopId: _str(s['id']),
    parentId: _str(s['parentId']),
    city: city,
  );
  return {'id': s['id'], 'name': name, 'city': city, 'lat': s['lat'], 'lon': s['lon'], 'country': s['country']};
}
