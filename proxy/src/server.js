// Backend proxy cho app BahnVN — không cần thư viện ngoài (Node.js 20+).
// Các endpoint:
//   GET /health
//   GET /api/stations?q=<tên ga>
//   GET /api/journeys?from=<id>&to=<id>[&fromLat&fromLon&toLat&toLon][&time=ISO][&arriveBy=1][&cursor=...]
//       [&modes=fast,regional,local]  (fast = ICE/IC/EC, regional = RE/RB/S-Bahn, local = U-Bahn/Tram/Bus)
//       [&fromName&toName]  tên hiển thị cho điểm theo tọa độ, ví dụ "Vị trí hiện tại" (không gửi đi Transitous)
import http from 'node:http';
import { geocode, plan, UpstreamError, APP_URL, userAgent } from './transitous.js';
import { normalizePlan, normalizeStation } from './normalize.js';
import { toGermanQuery } from './aliases.js';

export const SOURCE = {
  name: 'Transitous',
  url: 'https://transitous.org/sources/',
  text:
    'Nguồn dữ liệu lịch trình: Transitous (https://transitous.org/sources/). ' +
    'Dữ liệu bản đồ & đường đi bộ © OpenStreetMap contributors.',
};

export const DISCLAIMER =
  'Thông tin chuyến tàu được cập nhật từ dữ liệu mở, vui lòng đối chiếu bảng điện tử tại ga thực tế.';

/** Thông báo chung khi máy chủ chậm/bận hoặc lỗi mạng. */
export const BUSY_MESSAGE =
  'Máy chủ dữ liệu đang bận hoặc phản hồi chậm. Bác/Cô/Chú vui lòng thử lại sau giây lát.';

const MESSAGES = {
  timeout: BUSY_MESSAGE,
  network: BUSY_MESSAGE,
  upstream: BUSY_MESSAGE,
  rateLimited: BUSY_MESSAGE,
  badRequest: 'Không tìm được lộ trình với hai ga này. Vui lòng chọn lại ga đi hoặc ga đến.',
};

function send(res, status, body) {
  const json = JSON.stringify(body);
  res.writeHead(status, {
    'Content-Type': 'application/json; charset=utf-8',
    'Access-Control-Allow-Origin': '*',
    'Cache-Control': 'no-store',
  });
  res.end(json);
}

function fail(res, status, code, message) {
  send(res, status, { error: { code, message } });
}

// Giới hạn đơn giản theo IP để bảo vệ dịch vụ Transitous (30 yêu cầu/phút).
const hits = new Map();
function rateLimited(ip) {
  const now = Date.now();
  const arr = (hits.get(ip) ?? []).filter((t) => now - t < 60_000);
  arr.push(now);
  hits.set(ip, arr);
  return arr.length > 30;
}

function place(id, lat, lon) {
  if (id) return id;
  if (lat && lon && !Number.isNaN(Number(lat)) && !Number.isNaN(Number(lon))) return `${Number(lat)},${Number(lon)}`;
  return null;
}

async function handleStations(url, res, deps) {
  const q = toGermanQuery(url.searchParams.get('q'));
  if (q.length < 2) return send(res, 200, { query: q, stations: [] });
  const raw = await deps.geocode(q);
  const seen = new Set();
  const stations = (raw ?? [])
    .filter((s) => s.type === 'STOP')
    .map(normalizeStation)
    .filter((s) => (s.country ? s.country === 'DE' : true))
    .filter((s) => (seen.has(s.name) ? false : seen.add(s.name)))
    .slice(0, 8);
  send(res, 200, { query: q, stations });
}

async function handleJourneys(url, res, deps) {
  const p = url.searchParams;
  const fromIdPlace = place(p.get('from'), null, null);
  const toIdPlace = place(p.get('to'), null, null);
  const fromCoord = place(null, p.get('fromLat'), p.get('fromLon'));
  const toCoord = place(null, p.get('toLat'), p.get('toLon'));
  const fromPlace = fromIdPlace ?? fromCoord;
  const toPlace = toIdPlace ?? toCoord;
  if (!fromPlace || !toPlace) return fail(res, 400, 'missingStation', 'Vui lòng chọn cả ga đi và ga đến.');
  if (fromPlace === toPlace) return fail(res, 400, 'sameStation', 'Ga đi và ga đến đang trùng nhau.');

  const time = p.get('time') || undefined;
  if (time && Number.isNaN(Date.parse(time))) return fail(res, 400, 'badTime', 'Thời gian không hợp lệ.');
  const modes = (p.get('modes') ?? '')
    .split(',')
    .map((m) => m.trim())
    .filter((m) => ['fast', 'regional', 'local'].includes(m));
  const args = {
    fromPlace,
    toPlace,
    time,
    arriveBy: p.get('arriveBy') === '1',
    cursor: p.get('cursor') || undefined,
    modes,
    excludeFlixBus: p.get('noFlixBus') === '1',
  };

  let raw;
  try {
    raw = await deps.plan(args);
  } catch (e) {
    // Mã ga có thể đổi theo năm dữ liệu: thử lại bằng tọa độ nếu có.
    if (e instanceof UpstreamError && e.kind === 'badRequest' && (fromCoord || toCoord)) {
      raw = await deps.plan({ ...args, fromPlace: fromCoord ?? fromPlace, toPlace: toCoord ?? toPlace, cursor: undefined });
    } else throw e;
  }
  const result = normalizePlan(raw, { fromName: p.get('fromName'), toName: p.get('toName') });
  send(res, 200, { ...result, source: SOURCE, disclaimer: DISCLAIMER, fetchedAt: new Date().toISOString() });
}

export function createServer(deps = { geocode, plan }) {
  return http.createServer(async (req, res) => {
    const url = new URL(req.url, 'http://localhost');
    const ip = req.socket.remoteAddress ?? 'unknown';
    try {
      if (req.method === 'OPTIONS') return send(res, 204, {});
      if (req.method !== 'GET') return fail(res, 405, 'method', 'Phương thức không được hỗ trợ.');
      if (url.pathname === '/health') return send(res, 200, { ok: true, source: SOURCE });
      if (url.pathname.startsWith('/api/') && rateLimited(ip)) {
        return fail(res, 429, 'rateLimited', MESSAGES.rateLimited);
      }
      if (url.pathname === '/api/stations') return await handleStations(url, res, deps);
      if (url.pathname === '/api/journeys') return await handleJourneys(url, res, deps);
      return fail(res, 404, 'notFound', 'Không tìm thấy địa chỉ này.');
    } catch (e) {
      const kind = e instanceof UpstreamError ? e.kind : 'upstream';
      const status = { timeout: 504, network: 502, upstream: 502, rateLimited: 429, badRequest: 400 }[kind] ?? 500;
      if (!(e instanceof UpstreamError)) console.error(e);
      return fail(res, status, kind, MESSAGES[kind] ?? MESSAGES.upstream);
    }
  });
}

if (process.argv[1]?.endsWith('server.js')) {
  const port = Number(process.env.PORT ?? 8787);
  const host = process.env.HOST ?? '0.0.0.0';
  createServer().listen(port, host, () => {
    console.log(`Proxy BahnVN đang chạy tại http://${host}:${port}`);
    console.log(`User-Agent gửi tới Transitous: ${userAgent()}`);
    if (APP_URL.includes('[YOUR_GITHUB_USERNAME]')) {
      console.warn(
        'CẢNH BÁO: hãy đặt TRANSITOUS_APP_URL=https://github.com/<tai-khoan>/<kho> trước khi dùng thật ' +
          '(chính sách Transitous yêu cầu định danh ứng dụng).',
      );
    }
  });
}
