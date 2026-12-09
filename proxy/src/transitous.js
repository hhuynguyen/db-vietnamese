// Client gọn nhẹ cho Transitous API – tuân thủ chính sách sử dụng (FOSS, phi thương mại):
//  * chỉ gọi máy chủ công khai https://api.transitous.org/api/ (không endpoint nội bộ/staging);
//  * mọi lượt gọi đều gửi User-Agent định danh ứng dụng + link mã nguồn;
//  * nhẹ tài nguyên: cùng tham số trong 60 giây trả bộ nhớ đệm, gộp các yêu cầu trùng đang chạy,
//    timeout và chỉ thử lại 1 lần.

/** Địa chỉ cố định, không cho cấu hình để tránh vô tình gọi endpoint khác. */
export const BASE_URL = 'https://api.transitous.org/api';

/** Link kho mã nguồn công khai – đặt TRANSITOUS_APP_URL=https://github.com/<tai-khoan>/<kho>. */
export const APP_URL = process.env.TRANSITOUS_APP_URL?.trim() || 'https://github.com/hhuynguyen/db-vietnamese';
export const APP_VERSION = '1.0.0';

export function userAgent() {
  return `BahnVN/${APP_VERSION} (${APP_URL})`;
}

/** Thời gian giữ kết quả: cùng tham số trong 60 giây không gọi lại Transitous. */
export const CACHE_TTL_MS = 60_000;

export class UpstreamError extends Error {
  constructor(kind, message, status) {
    super(message);
    this.kind = kind; // 'timeout' | 'network' | 'upstream' | 'badRequest' | 'rateLimited'
    this.status = status ?? null;
  }
}

export class TtlCache {
  constructor(max = 500, now = () => Date.now()) {
    this.max = max;
    this.now = now;
    this.map = new Map();
  }
  get(key) {
    const hit = this.map.get(key);
    if (!hit) return undefined;
    if (hit.exp <= this.now()) {
      this.map.delete(key);
      return undefined;
    }
    return hit.value;
  }
  set(key, value, ttlMs) {
    if (this.map.size >= this.max) this.map.delete(this.map.keys().next().value);
    this.map.set(key, { value, exp: this.now() + ttlMs });
  }
  clear() {
    this.map.clear();
  }
}

export const cache = new TtlCache();
const inFlight = new Map();

async function fetchOnce(url, timeoutMs, fetchImpl) {
  const ctrl = new AbortController();
  const timer = setTimeout(() => ctrl.abort(), timeoutMs);
  try {
    const res = await fetchImpl(url, {
      headers: { 'User-Agent': userAgent(), Accept: 'application/json' },
      signal: ctrl.signal,
    });
    if (res.status === 429) throw new UpstreamError('rateLimited', 'Transitous rate limited', 429);
    if (res.status >= 500) throw new UpstreamError('upstream', `Transitous ${res.status}`, res.status);
    if (res.status >= 400) throw new UpstreamError('badRequest', `Transitous ${res.status}`, res.status);
    return await res.json();
  } catch (e) {
    if (e instanceof UpstreamError) throw e;
    if (e.name === 'AbortError') throw new UpstreamError('timeout', 'Transitous timeout');
    throw new UpstreamError('network', e.message);
  } finally {
    clearTimeout(timer);
  }
}

export function buildUrl(path, params) {
  const qs = new URLSearchParams(
    Object.entries(params)
      .filter(([, v]) => v !== undefined && v !== null && v !== '')
      .sort(([a], [b]) => a.localeCompare(b)), // thứ tự cố định để khóa cache ổn định
  );
  return `${BASE_URL}${path}?${qs}`;
}

export async function getJson(path, params, { ttlMs = CACHE_TTL_MS, timeoutMs = 12000, fetchImpl = fetch } = {}) {
  const url = buildUrl(path, params);
  const hit = cache.get(url);
  if (hit) return hit;
  // Hai người dùng hỏi cùng tuyến cùng lúc: chỉ một yêu cầu tới Transitous.
  if (inFlight.has(url)) return inFlight.get(url);

  const run = (async () => {
    let data;
    try {
      data = await fetchOnce(url, timeoutMs, fetchImpl);
    } catch (e) {
      if (e.kind === 'badRequest' || e.kind === 'rateLimited') throw e;
      await new Promise((r) => setTimeout(r, 800));
      data = await fetchOnce(url, timeoutMs, fetchImpl);
    }
    cache.set(url, data, ttlMs);
    return data;
  })();
  inFlight.set(url, run);
  try {
    return await run;
  } finally {
    inFlight.delete(url);
  }
}

export function geocode(text, opts) {
  // Tên ga gần như không đổi: giữ lâu hơn mức tối thiểu 60 giây để càng ít gọi càng tốt.
  return getJson('/v1/geocode', { text, language: 'de', type: 'STOP' }, { ttlMs: 6 * 3600_000, ...opts });
}

/** Nhóm loại phương tiện dễ hiểu -> mã transitModes của Transitous (MOTIS). */
export const MODE_GROUPS = {
  fast: ['HIGHSPEED_RAIL', 'LONG_DISTANCE', 'NIGHT_RAIL'],
  regional: ['REGIONAL_FAST_RAIL', 'REGIONAL_RAIL', 'SUBURBAN'],
  local: ['SUBWAY', 'METRO', 'TRAM', 'BUS', 'COACH', 'FERRY'],
};

export function transitModesFor(groups, { excludeFlixBus = false } = {}) {
  const allOrEmpty = !groups || groups.length === 0 || groups.length >= Object.keys(MODE_GROUPS).length;
  if (!excludeFlixBus && allOrEmpty) return undefined;
  const effective = allOrEmpty ? Object.keys(MODE_GROUPS) : groups;
  const list = effective.flatMap((g) => MODE_GROUPS[g] ?? []).filter((m) => !excludeFlixBus || m !== 'COACH');
  return [...new Set(list)].join(',');
}

/**
 * place: id ga (stopId) hoặc "lat,lon".
 * cursor: nextPageCursor/previousPageCursor từ lần gọi trước (chuyến sau/chuyến trước).
 * modes: mảng nhóm 'fast' | 'regional' | 'local'.
 */
export function plan({ fromPlace, toPlace, time, arriveBy, cursor, modes, excludeFlixBus = false, numItineraries = 5 }, opts) {
  return getJson(
    '/v5/plan',
    {
      fromPlace,
      toPlace,
      time,
      arriveBy: arriveBy ? 'true' : undefined,
      pageCursor: cursor,
      numItineraries,
      transitModes: transitModesFor(modes, { excludeFlixBus }),
      joinInterlinedLegs: 'true',
    },
    { ttlMs: CACHE_TTL_MS, ...opts },
  );
}
