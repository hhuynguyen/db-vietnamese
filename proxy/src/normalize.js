// Chuẩn hóa dữ liệu thô của Transitous (MOTIS) thành dạng gọn cho người U60.
// Mọi giờ được trả về cả dạng ISO (UTC) lẫn chuỗi "HH:mm" theo giờ Đức (Europe/Berlin).

export const TIGHT_TRANSFER_MIN = 5;

const TZ = 'Europe/Berlin';
const hhmm = new Intl.DateTimeFormat('de-DE', {
  timeZone: TZ,
  hour: '2-digit',
  minute: '2-digit',
  hour12: false,
});
const dayFmt = new Intl.DateTimeFormat('en-CA', { timeZone: TZ, year: 'numeric', month: '2-digit', day: '2-digit' });

export function berlinTime(iso) {
  if (!iso) return null;
  return hhmm.format(new Date(iso));
}

export function berlinDate(iso) {
  if (!iso) return null;
  return dayFmt.format(new Date(iso));
}

function minutesBetween(a, b) {
  return Math.round((new Date(b).getTime() - new Date(a).getTime()) / 60000);
}

/** Thời điểm: giờ dự kiến theo lịch, giờ thực tế/dự báo, số phút trễ. */
export function timePoint(planned, actual, hasRealtime) {
  const p = planned ?? actual ?? null;
  const a = actual ?? planned ?? null;
  const delay = p && a ? minutesBetween(p, a) : 0;
  return {
    planned: p,
    actual: a,
    plannedText: berlinTime(p),
    actualText: berlinTime(a),
    delayMin: delay,
    realtime: Boolean(hasRealtime),
  };
}

function trackFromDescription(desc) {
  if (typeof desc !== 'string') return null;
  const m = /^(?:Gleis|Bstg\.?|Bahnsteig|Steig)\s+([0-9]+[a-zA-Z]?(?:\s+[a-zA-Z](?:-[a-zA-Z])?)?)$/i.exec(
    desc.trim(),
  );
  return m ? m[1].replace(/\s+/g, ' ') : null;
}

function trackInfo(place) {
  const track = place?.track || null;
  const planned = place?.scheduledTrack || null;
  const fallback = !track && !planned ? trackFromDescription(place?.description) : null;
  return {
    track: track ?? planned ?? fallback,
    plannedTrack: planned ?? track ?? fallback,
    trackChanged: Boolean(track && planned && track !== planned),
  };
}

const MODE_LABEL = {
  HIGHSPEED_RAIL: 'Tàu cao tốc',
  LONG_DISTANCE: 'Tàu đường dài',
  NIGHT_RAIL: 'Tàu đêm',
  REGIONAL_FAST_RAIL: 'Tàu vùng nhanh',
  REGIONAL_RAIL: 'Tàu vùng',
  RAIL: 'Tàu hỏa',
  SUBURBAN: 'Tàu S-Bahn',
  SUBWAY: 'Tàu điện ngầm (U-Bahn)',
  METRO: 'Tàu điện ngầm (U-Bahn)',
  TRAM: 'Tàu điện (Tram)',
  BUS: 'Xe buýt (Bus)',
  COACH: 'Xe khách đường dài',
  FERRY: 'Phà',
  WALK: 'Đi bộ',
};

export function modeLabel(mode) {
  return MODE_LABEL[mode] ?? 'Phương tiện công cộng';
}

function lineName(leg) {
  const short = leg.routeShortName?.trim();
  const display = leg.displayName?.trim();
  // ICE/IC thường chỉ có số trong routeShortName ("11"), displayName rõ hơn.
  if (display && (!short || /^\d+$/.test(short))) return display.replace(/\s*\(\d+\)$/, '') || display;
  return short || display || modeLabel(leg.mode);
}

/** Màu tuyến từ GTFS ("408335" -> "#408335"); null nếu thiếu hoặc sai định dạng. */
export function hexColor(v) {
  const h = typeof v === 'string' ? v.trim().replace(/^#/, '') : '';
  return /^[0-9a-fA-F]{6}$/.test(h) ? `#${h.toUpperCase()}` : null;
}

const AGS_CITY = {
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

const GENERIC_STATION_NAME = /^(hauptbahnhof|hbf|bahnhof|zob|busbahnhof)(\s*\([^)]*\))?$/i;

function cityFromIds(parentId, stopId) {
  for (const raw of [parentId, stopId]) {
    if (!raw || typeof raw !== 'string') continue;
    const m = /de:(\d{5}):/.exec(raw);
    if (m && AGS_CITY[m[1]]) return AGS_CITY[m[1]];
  }
  return null;
}

export function qualifyGenericStationName(name, { stopId, parentId, city } = {}) {
  if (typeof name !== 'string') return name;
  const trimmed = name.trim();
  if (!GENERIC_STATION_NAME.test(trimmed)) return name;
  const resolvedCity = typeof city === 'string' && city.trim() ? city.trim() : cityFromIds(parentId, stopId);
  if (!resolvedCity) return name;
  return `${resolvedCity} ${trimmed}`;
}

function stop(s) {
  return {
    name: qualifyGenericStationName(s.name, { stopId: s.stopId, parentId: s.parentId }),
    stopId: s.stopId ?? null,
    arrival: s.arrival || s.scheduledArrival ? timePoint(s.scheduledArrival, s.arrival, true) : null,
    departure: s.departure || s.scheduledDeparture ? timePoint(s.scheduledDeparture, s.departure, true) : null,
    ...trackInfo(s),
    cancelled: Boolean(s.cancelled),
  };
}

/** Tên mặc định cho điểm theo tọa độ (MOTIS đặt tên "START"/"END"). */
export const DEFAULT_PLACE_LABELS = { START: 'Điểm xuất phát', END: 'Điểm đến' };

/** Đổi "START"/"END" của điểm tọa độ (không có stopId) thành tên dễ hiểu, ví dụ "Vị trí hiện tại". */
export function placeName(p, labels = DEFAULT_PLACE_LABELS) {
  const name = p?.name;
  if (!p?.stopId && (name === 'START' || name === 'END')) {
    return labels[name] || DEFAULT_PLACE_LABELS[name];
  }
  return qualifyGenericStationName(name, { stopId: p?.stopId, parentId: p?.parentId });
}

/** Nhãn cho điểm đầu/cuối theo tọa độ; tên quá dài hoặc rỗng thì dùng mặc định. */
export function placeLabels({ fromName, toName } = {}) {
  const clean = (v) => (typeof v === 'string' && v.trim() && v.trim().length <= 80 ? v.trim() : null);
  return {
    START: clean(fromName) ?? DEFAULT_PLACE_LABELS.START,
    END: clean(toName) ?? DEFAULT_PLACE_LABELS.END,
  };
}

export function normalizeLeg(leg, labels = DEFAULT_PLACE_LABELS) {
  const isWalk = leg.mode === 'WALK';
  const from = leg.from ?? {};
  const to = leg.to ?? {};
  const base = {
    kind: isWalk ? 'walk' : 'transit',
    mode: leg.mode,
    modeLabel: modeLabel(leg.mode),
    durationMin: Math.round((leg.duration ?? 0) / 60),
    from: {
      name: placeName(from, labels),
      stopId: from.stopId ?? null,
      parentId: from.parentId ?? null,
      lat: from.lat,
      lon: from.lon,
      time: timePoint(leg.scheduledStartTime ?? from.scheduledDeparture, leg.startTime ?? from.departure, leg.realTime),
      ...trackInfo(from),
    },
    to: {
      name: placeName(to, labels),
      stopId: to.stopId ?? null,
      parentId: to.parentId ?? null,
      lat: to.lat,
      lon: to.lon,
      time: timePoint(leg.scheduledEndTime ?? to.scheduledArrival, leg.endTime ?? to.arrival, leg.realTime),
      ...trackInfo(to),
    },
  };
  if (isWalk) return { ...base, distanceM: Math.round(leg.distance ?? 0) };
  return {
    ...base,
    line: lineName(leg),
    color: hexColor(leg.routeColor),
    textColor: hexColor(leg.routeTextColor),
    headsign: leg.headsign ?? null,
    agency: leg.agencyName || null,
    realtime: Boolean(leg.realTime),
    cancelled: Boolean(leg.cancelled || from.cancelled || to.cancelled),
    stops: (leg.intermediateStops ?? []).map(stop),
    alerts: (leg.alerts ?? [])
      .map((a) => a.headerText || a.descriptionText)
      .filter(Boolean)
      .slice(0, 3),
  };
}

/** Thời gian đổi tàu giữa các chặng có phương tiện (bỏ qua chặng đi bộ ở giữa). */
export function computeTransfers(legs) {
  const transit = legs.filter((l) => l.kind === 'transit');
  const out = [];
  for (let i = 0; i < transit.length - 1; i++) {
    const arrive = transit[i];
    const depart = transit[i + 1];
    const minutes = minutesBetween(arrive.to.time.actual, depart.from.time.actual);
    const plannedMinutes = minutesBetween(arrive.to.time.planned, depart.from.time.planned);
    const missed = minutes < 0 || depart.cancelled || arrive.cancelled;
    out.push({
      station: depart.from.name,
      stationId: depart.from.parentId ?? depart.from.stopId,
      lat: depart.from.lat,
      lon: depart.from.lon,
      arriveActual: arrive.to.time.actual,
      arriveTrack: arrive.to.track,
      departTrack: depart.from.track,
      departTrackChanged: depart.from.trackChanged,
      nextLine: depart.line,
      minutes,
      plannedMinutes,
      tight: !missed && minutes < TIGHT_TRANSFER_MIN,
      missed,
    });
  }
  return out;
}

export function normalizeItinerary(it, labels = DEFAULT_PLACE_LABELS) {
  const legs = (it.legs ?? []).map((l) => normalizeLeg(l, labels));
  const transit = legs.filter((l) => l.kind === 'transit');
  const first = transit[0] ?? legs[0];
  const last = transit[transit.length - 1] ?? legs[legs.length - 1];
  const departure = first ? first.from.time : timePoint(it.startTime, it.startTime, false);
  const arrival = last ? last.to.time : timePoint(it.endTime, it.endTime, false);
  const transfers = computeTransfers(legs);
  const cancelled = transit.some((l) => l.cancelled);
  const trackChanged = transit.some((l) => l.from.trackChanged || l.to.trackChanged);
  const maxDelay = Math.max(0, departure.delayMin, arrival.delayMin);
  let status = 'onTime';
  if (cancelled) status = 'cancelled';
  else if (transfers.some((t) => t.missed)) status = 'missedTransfer';
  else if (maxDelay >= 1) status = 'delayed';

  return {
    id: it.id ?? `${it.startTime}-${it.endTime}`,
    departure,
    arrival,
    // Tổng thời gian tính từ khi lên phương tiện đầu tiên đến khi xuống phương tiện cuối.
    durationMin: minutesBetween(departure.actual, arrival.actual),
    totalDurationMin: Math.round((it.duration ?? 0) / 60),
    transfersCount: Math.max(0, transit.length - 1),
    status,
    hasRealtime: transit.some((l) => l.realtime),
    trackChanged,
    tightTransfer: transfers.some((t) => t.tight),
    transfers,
    legs,
    lines: transit.map((l) => l.line),
    startTime: it.startTime,
    endTime: it.endTime,
  };
}

function isFlixLeg(leg) {
  if (leg.kind === 'walk') return false;
  if (leg.mode === 'COACH') return true;
  const agency = (leg.agency || '').toLowerCase();
  const line = (leg.line || '').trim();
  return agency.includes('flix') || /^FLX\b|flix/i.test(line);
}

/** names: { fromName, toName } – tên hiển thị khi ga đi/ga đến là tọa độ (ví dụ vị trí hiện tại). */
export function normalizePlan(raw, names = {}) {
  const labels = placeLabels(names);
  const journeys = (raw.itineraries ?? [])
    .map((it) => normalizeItinerary(it, labels))
    .filter((j) => !j.legs.some(isFlixLeg));
  return {
    from: raw.from ? placeName(raw.from, labels) ?? null : null,
    to: raw.to ? placeName(raw.to, labels) ?? null : null,
    journeys,
    laterCursor: raw.nextPageCursor ?? null,
    earlierCursor: raw.previousPageCursor ?? null,
  };
}

export function normalizeStation(s) {
  const city = (s.areas ?? []).find((a) => a.default)?.name ?? null;
  return {
    id: s.id,
    name: qualifyGenericStationName(s.name, { stopId: s.id, parentId: s.parentId, city }),
    city,
    lat: s.lat,
    lon: s.lon,
    country: s.country ?? null,
  };
}
