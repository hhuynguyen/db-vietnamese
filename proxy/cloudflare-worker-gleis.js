// Cloudflare Worker (bahn-gleis-proxy): tra cứu đường ray & đổi ray (Gleis / Gleiswechsel)
// qua DB OpenBoards v1 (POST /departures), tự động tra mã EVA từ tên ga bằng bảng KNOWN_EVA + DB IRIS Timetable API.

const CORS_HEADERS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, OPTIONS',
  'Access-Control-Allow-Headers': '*',
};

const KNOWN_EVA = {
  'münchen hbf': '8000261',
  'münchen ost': '8000262',
  'münchen-pasing': '8004158',
  'frankfurt (main) hbf': '8000105',
  'frankfurt hbf': '8000105',
  'frankfurt (main) süd': '8002041',
  'frankfurt (m) flughafen fernbf': '8070003',
  'frankfurt flughafen fernbahnhof': '8070003',
  'köln hbf': '8000207',
  'köln messe/deutz': '8003368',
  'köln messe/deutz gl. 11-12': '8003368',
  'köln/bonn flughafen': '8003330',
  'siegburg/bonn': '8005556',
  'berlin hbf': '8011160',
  'berlin ostbahnhof': '8010255',
  'berlin südkreuz': '8011113',
  'berlin gesundbrunnen': '8011102',
  'berlin spandau': '8010404',
  'bochum hbf': '8000041',
  'dortmund hbf': '8000080',
  'düsseldorf hbf': '8000085',
  'düsseldorf flughafen': '8000082',
  'duisburg hbf': '8000086',
  'essen hbf': '8000098',
  'hamburg hbf': '8002549',
  'hamburg-altona': '8002553',
  'hamburg dammtor': '8002548',
  'hamburg-harburg': '8000147',
  'hannover hbf': '8000152',
  'stuttgart hbf': '8000096',
  'karlsruhe hbf': '8000191',
  'mannheim hbf': '8000244',
  'heidelberg hbf': '8000156',
  'freiburg (breisgau) hbf': '8000107',
  'ulm hbf': '8000170',
  'mainz hbf': '8000240',
  'koblenz hbf': '8000206',
  'trier hbf': '8000134',
  'saarbrücken hbf': '8000323',
  'bonn hbf': '8000044',
  'aachen hbf': '8000001',
  'wuppertal hbf': '8000266',
  'bielefeld hbf': '8000036',
  'bremen hbf': '8000050',
  'leipzig hbf': '8010205',
  'dresden hbf': '8010085',
  'erfurt hbf': '8010101',
  'darmstadt hbf': '8000068',
  'wiesbaden hbf': '8000250',
  'kassel-wilhelmshöhe': '8003200',
  'nürnberg hbf': '8000284',
  'würzburg hbf': '8000260',
  'regensburg hbf': '8000309',
  'augsburg hbf': '8000013',
  'münster hbf': '8000263',
  'münster (westf) hbf': '8000263',
  'osnabrück hbf': '8000294',
  'paderborn hbf': '8000297',
  'hamm (westf) hbf': '8000149',
  'hagen hbf': '8000142',
  'gelsenkirchen hbf': '8000118',
  'oberhausen hbf': '8000286',
  'mönchengladbach hbf': '8000253',
  'krefeld hbf': '8000211',
  'solingen hbf': '8000087',
  'gießen': '8000124',
  'friedberg (hessen)': '8000111',
  'hanau hbf': '8000150',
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

function normalizeStationKey(s) {
  return String(s || '')
    .trim()
    .toLowerCase()
    .replace(/,/g, ' ')
    .replace(/\s*\(tief\)\s*/gi, ' ')
    .replace(/\bhauptbahnhof\b/gi, 'hbf')
    .replace(/\s+(bf|bahnhof)$/gi, '')
    .replace(/\s+/g, ' ')
    .trim();
}

function stationCandidates(station) {
  const s = String(station || '').trim();
  if (!s) return [];
  const out = [];
  const push = (v) => {
    const t = v.replace(/\s+/g, ' ').trim();
    if (t && !out.includes(t)) out.push(t);
  };
  const noCommas = s.replace(/,/g, ' ');
  const hbf = noCommas.replace(/\bHauptbahnhof\b/gi, 'Hbf');
  const noTief = hbf.replace(/\s*\(tief\)\s*/gi, ' ');
  const strippedBf = noTief.replace(/\s+(?:Bf|Bahnhof)$/gi, '');
  const noParens = strippedBf.replace(/\s*\([^)]*\)\s*/g, ' ');

  push(s);
  push(noCommas);
  push(hbf);
  push(noTief);
  push(strippedBf);
  push(noParens);
  return out;
}

async function resolveEva(rawEva, station, ctx) {
  if (/^\d{7}$/.test(rawEva)) return rawEva;
  if (!station) return null;

  const key = normalizeStationKey(station);
  if (KNOWN_EVA[key]) return KNOWN_EVA[key];
  const rawLower = station.trim().toLowerCase();
  if (KNOWN_EVA[rawLower]) return KNOWN_EVA[rawLower];
  const asciiAe = key.replace(/ä/g, 'ae').replace(/ö/g, 'oe').replace(/ü/g, 'ue').replace(/ß/g, 'ss');
  if (KNOWN_EVA[asciiAe]) return KNOWN_EVA[asciiAe];

  const cache = caches.default;
  const evaCacheKey = new Request(`https://eva-cache.internal/${encodeURIComponent(key)}`);
  const cached = await cache.match(evaCacheKey);
  if (cached) {
    const val = await cached.text();
    if (/^\d{7}$/.test(val)) return val;
  }

  for (const q of stationCandidates(station)) {
    // IRIS API trả 404 nếu URL path có ký tự '/' kể cả khi encode %2F.
    if (q.includes('/')) continue;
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
