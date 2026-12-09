// Cloudflare Worker (bahn-gleis-proxy): tra cứu đường ray & đổi ray (Gleis / Gleiswechsel)
// qua DB OpenBoards v1 (POST /departures), tự động tra mã EVA từ tên ga bằng DB IRIS Timetable Station API.

const CORS_HEADERS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, OPTIONS',
  'Access-Control-Allow-Headers': '*',
};

const KNOWN_EVA = {
  'münchen hbf': '8000261',
  'münchen hauptbahnhof': '8000261',
  'frankfurt (main) hbf': '8000105',
  'frankfurt hbf': '8000105',
  'köln hbf': '8000207',
  'köln hauptbahnhof': '8000207',
  'berlin hbf': '8011160',
  'berlin hauptbahnhof': '8011160',
  'bochum hbf': '8000041',
  'dortmund hbf': '8000080',
  'düsseldorf hbf': '8000085',
  'duisburg hbf': '8000086',
  'essen hbf': '8000098',
  'hamburg hbf': '8002549',
  'hannover hbf': '8000152',
  'stuttgart hbf': '8000096',
  'nürnberg hbf': '8000284',
  'augsburg hbf': '8000013',
  'münster hbf': '8000263',
  'münster (westf) hbf': '8000263',
  'münster hauptbahnhof': '8000263',
  'osnabrück hbf': '8000294',
  'osnabrück hauptbahnhof': '8000294',
  'gießen': '8000124',
  'gießen bahnhof': '8000124',
  'friedberg (hessen)': '8000111',
  'friedberg (hessen) bahnhof': '8000111',
  'hanau hbf': '8000150',
  'hanau hauptbahnhof': '8000150',
};

function json(body, status = 200, extraHeaders = {}) {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      'Content-Type': 'application/json; charset=utf-8',
      ...CORS_HEADERS,
      ...extraHeaders,
    },
  });
}

function stationCandidates(station) {
  const s = String(station || '').trim();
  if (!s) return [];
  const out = [s];
  const hbf = s.replace(/\s+Hauptbahnhof\b/gi, ' Hbf').trim();
  if (hbf !== s) out.push(hbf);
  const noParens = hbf.replace(/\s*\([^)]*\)\s*/g, ' ').replace(/\s+/g, ' ').trim();
  if (noParens && !out.includes(noParens)) out.push(noParens);
  return out;
}

async function resolveEva(rawEva, station, ctx) {
  if (/^\d{7}$/.test(rawEva)) return rawEva;
  const known = KNOWN_EVA[station.toLowerCase()];
  if (known) return known;
  if (!station) return null;

  const cache = caches.default;
  const evaCacheKey = new Request(`https://eva-cache.internal/${encodeURIComponent(station.toLowerCase())}`);
  const cached = await cache.match(evaCacheKey);
  if (cached) {
    const val = await cached.text();
    if (/^\d{7}$/.test(val)) return val;
  }

  for (const q of stationCandidates(station)) {
    try {
      const irisUrl = `https://iris.noncd.db.de/iris-tts/timetable/station/${encodeURIComponent(q)}`;
      const res = await fetch(irisUrl, { headers: { Accept: 'application/xml' } });
      if (!res.ok) continue;
      const xml = await res.text();
      const m = /<station\b[^>]*\beva="(\d{7})"/i.exec(xml);
      if (m) {
        const resolved = m[1];
        if (ctx?.waitUntil) {
          ctx.waitUntil(
            cache.put(
              evaCacheKey,
              new Response(resolved, { headers: { 'Cache-Control': 'public, max-age=86400' } }),
            ),
          );
        }
        return resolved;
      }
    } catch {
      // Thử biến thể tên ga tiếp theo
    }
  }
  return null;
}

export default {
  async fetch(request, env, ctx) {
    if (request.method === 'OPTIONS') {
      return new Response(null, { status: 204, headers: CORS_HEADERS });
    }
    if (request.method !== 'GET') {
      return new Response('Method Not Allowed', { status: 405, headers: CORS_HEADERS });
    }

    const url = new URL(request.url);
    if (url.pathname !== '/api/gleis') {
      return new Response('Not Found', { status: 404, headers: CORS_HEADERS });
    }

    const rawEva = url.searchParams.get('eva')?.trim() || '';
    const train = url.searchParams.get('train')?.trim() || '';
    const station = url.searchParams.get('station')?.trim() || '';
    const timeParam = url.searchParams.get('time')?.trim() || '';
    const debug = url.searchParams.get('debug') === '1';

    if ((!rawEva && !station) || !train) {
      return json({ error: 'Missing eva/station or train param' }, 400);
    }

    const cacheKey = new Request(url.toString(), request);
    const cache = caches.default;
    if (!debug) {
      const cached = await cache.match(cacheKey);
      if (cached) return cached;
    }

    const clientId = env.DB_CLIENT_ID;
    const apiKey = env.DB_API_KEY;
    if (!clientId || !apiKey) {
      return json({ error: 'DB Credentials not configured' }, 500);
    }

    try {
      const eva = await resolveEva(rawEva, station, ctx);
      if (!eva) {
        return json({
          eva: rawEva,
          train,
          planned_gleis: null,
          actual_gleis: null,
          is_changed: false,
          delay_minutes: 0,
          ...(debug ? { reason: 'no_7_digit_eva', station } : {}),
        });
      }

      const targetMs =
        timeParam && !Number.isNaN(Date.parse(timeParam)) ? Date.parse(timeParam) : Date.now();
      const timeStart = new Date(targetMs - 10 * 60_000).toISOString();

      const dbRes = await fetch(
        'https://apis.deutschebahn.com/db-api-marketplace/apis/open-boards/v1/departures',
        {
          method: 'POST',
          headers: {
            'DB-Client-Id': clientId,
            'DB-Api-Key': apiKey,
            'Content-Type': 'application/json',
            Accept: 'application/json',
          },
          body: JSON.stringify({
            stopPlaceOrStation: { evaNumbers: [eva] },
            timeWindow: { timeStart },
            maxViaStops: 0,
            maxEntriesPerTransportType: 20,
            languages: ['deu'],
          }),
        },
      );

      if (!dbRes.ok) {
        return json({
          eva,
          train,
          planned_gleis: null,
          actual_gleis: null,
          is_changed: false,
          delay_minutes: 0,
          ...(debug ? { db_status: dbRes.status, db_body: (await dbRes.text()).slice(0, 500) } : {}),
        });
      }

      const data = await dbRes.json();
      const departures = data.departures || [];
      const cleanTrain = train.replace(/\s+/g, '').toUpperCase();

      const match = departures.find((item) => {
        const t = item.transport || {};
        const cat = (t.category || '').toString().trim();
        const lineName = (typeof t.line === 'string' ? t.line : t.line?.name || '').toString().trim();
        const desc = (t.journeyDescription || '').toString().trim();
        const num = (t.journeyNumber ?? t.number ?? '').toString().trim();
        const candidates = [
          lineName,
          desc,
          cat && num ? `${cat}${num}` : '',
          cat && lineName ? `${cat}${lineName}` : '',
        ]
          .map((s) => s.replace(/\s+/g, '').toUpperCase())
          .filter(Boolean);
        return candidates.some((c) => c === cleanTrain);
      });

      const plannedGleis = match?.platformSchedule?.name ? String(match.platformSchedule.name) : null;
      const actualGleis = match?.platform?.name ? String(match.platform.name) : plannedGleis;
      const isChanged = Boolean(plannedGleis && actualGleis && plannedGleis !== actualGleis);

      let delayMinutes = 0;
      if (match?.time && match?.timeSchedule) {
        const diff = Math.round((Date.parse(match.time) - Date.parse(match.timeSchedule)) / 60000);
        if (!Number.isNaN(diff)) delayMinutes = diff;
      }

      const responseData = {
        eva,
        train,
        planned_gleis: plannedGleis ?? actualGleis,
        actual_gleis: actualGleis,
        is_changed: isChanged,
        delay_minutes: delayMinutes,
        ...(debug ? { total_departures: departures.length, matched: Boolean(match), station } : {}),
      };

      const response = json(responseData, 200, { 'Cache-Control': 'public, max-age=60' });
      if (!debug && ctx?.waitUntil) {
        ctx.waitUntil(cache.put(cacheKey, response.clone()));
      }
      return response;
    } catch (err) {
      return json({ error: err.message }, 500);
    }
  },
};
