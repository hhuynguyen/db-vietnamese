// Tạo dữ liệu mẫu đã chuẩn hóa cho test Flutter (chạy: npm run fixture)
import { readFileSync, writeFileSync } from 'node:fs';
import { normalizePlan } from '../src/normalize.js';
import { SOURCE, DISCLAIMER } from '../src/server.js';

const raw = JSON.parse(readFileSync(new URL('../test/fixtures/plan_real.json', import.meta.url), 'utf8'));
const st = (name, x = {}) => ({ name, stopId: name, parentId: name, lat: 50, lon: 9, ...x });
const leg = (mode, line, from, to, sDep, dep, sArr, arr, x = {}) => ({
  mode, routeShortName: line, displayName: line, realTime: true, headsign: x.headsign ?? to.name,
  scheduledStartTime: sDep, startTime: dep, scheduledEndTime: sArr, endTime: arr,
  duration: (Date.parse(arr) - Date.parse(dep)) / 1000, from, to, intermediateStops: x.stops ?? [], cancelled: x.cancelled ?? false,
  alerts: x.alerts ?? [],
});
const delayed = {
  id: 'demo-delayed', duration: 9000, startTime: '2026-12-08T13:12:00Z', endTime: '2026-12-08T15:40:00Z',
  legs: [
    leg('HIGHSPEED_RAIL', 'ICE 1005', st('Frankfurt (Main) Flughafen Fernbahnhof', { track: '7', scheduledTrack: '4' }),
      st('Nürnberg Hbf', { track: '5', scheduledTrack: '5' }), '2026-12-08T13:00:00Z', '2026-12-08T13:12:00Z',
      '2026-12-08T14:00:00Z', '2026-12-08T14:12:00Z',
      { alerts: [{ headerText: 'Bauarbeiten zwischen Würzburg Hbf und Nürnberg Hbf. Es kann zu Verspätungen kommen.' }], stops: [st('Würzburg Hbf', { scheduledArrival: '2026-12-08T13:30:00Z', arrival: '2026-12-08T13:42:00Z', scheduledDeparture: '2026-12-08T13:32:00Z', departure: '2026-12-08T13:44:00Z' })] }),
    { mode: 'WALK', duration: 120, distance: 140, startTime: '2026-12-08T14:12:00Z', endTime: '2026-12-08T14:14:00Z', from: st('Nürnberg Hbf'), to: st('Nürnberg Hbf') },
    leg('REGIONAL_RAIL', 'RE 50', st('Nürnberg Hbf', { track: '12', scheduledTrack: '12' }),
      st('Garmisch-Partenkirchen'), '2026-12-08T14:15:00Z', '2026-12-08T14:15:00Z', '2026-12-08T15:40:00Z', '2026-12-08T15:40:00Z'),
  ],
};
const cancelled = {
  id: 'demo-cancelled', duration: 3600, startTime: '2026-12-08T14:30:00Z', endTime: '2026-12-08T15:30:00Z',
  legs: [leg('REGIONAL_RAIL', 'RB 16', st('Nürnberg Hbf', { track: '20', scheduledTrack: '20' }), st('Regensburg Hbf'),
    '2026-12-08T14:30:00Z', '2026-12-08T14:30:00Z', '2026-12-08T15:30:00Z', '2026-12-08T15:30:00Z', { cancelled: true })],
};
const plan = normalizePlan({ ...raw, itineraries: [delayed, cancelled, ...raw.itineraries.slice(0, 2)] });
writeFileSync(new URL('../../app/test/fixtures/journeys.json', import.meta.url), JSON.stringify({ ...plan, source: SOURCE, disclaimer: DISCLAIMER, fetchedAt: '2026-12-08T13:00:00Z' }, null, 1));
console.log('ok', plan.journeys.map((j) => j.status));
