import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { normalizePlan, normalizeItinerary, berlinTime } from '../src/normalize.js';
import { toGermanQuery } from '../src/aliases.js';

const stop = (name, extra = {}) => ({ name, stopId: `${name}-id`, lat: 1, lon: 2, ...extra });

// Lộ trình giả lập: ICE trễ 12 phút, đổi đường ray, chỉ còn 3 phút để đổi tàu.
function delayedItinerary({ secondCancelled = false } = {}) {
  return {
    id: 'x1',
    duration: 7200,
    startTime: '2026-12-08T13:12:00Z',
    endTime: '2026-12-08T15:10:00Z',
    transfers: 1,
    legs: [
      {
        mode: 'HIGHSPEED_RAIL',
        realTime: true,
        routeShortName: '11',
        displayName: 'ICE 1005 (1005)',
        headsign: 'München Hbf',
        scheduledStartTime: '2026-12-08T13:00:00Z',
        startTime: '2026-12-08T13:12:00Z',
        scheduledEndTime: '2026-12-08T14:00:00Z',
        endTime: '2026-12-08T14:12:00Z',
        duration: 3600,
        from: stop('Frankfurt (Main) Hbf', { track: '9', scheduledTrack: '7' }),
        to: stop('Nürnberg Hbf', { track: '5', scheduledTrack: '5' }),
        intermediateStops: [
          stop('Würzburg Hbf', {
            scheduledArrival: '2026-12-08T13:30:00Z',
            arrival: '2026-12-08T13:42:00Z',
            scheduledDeparture: '2026-12-08T13:32:00Z',
            departure: '2026-12-08T13:44:00Z',
            track: '4',
            scheduledTrack: '4',
          }),
        ],
      },
      {
        mode: 'WALK',
        duration: 120,
        distance: 150,
        startTime: '2026-12-08T14:12:00Z',
        endTime: '2026-12-08T14:14:00Z',
        from: stop('Nürnberg Hbf'),
        to: stop('Nürnberg Hbf'),
      },
      {
        mode: 'REGIONAL_RAIL',
        realTime: true,
        cancelled: secondCancelled,
        routeShortName: 'RE 1',
        scheduledStartTime: '2026-12-08T14:15:00Z',
        startTime: '2026-12-08T14:15:00Z',
        scheduledEndTime: '2026-12-08T15:10:00Z',
        endTime: '2026-12-08T15:10:00Z',
        duration: 3300,
        from: stop('Nürnberg Hbf', { track: '12', scheduledTrack: '12', parentId: 'nbg' }),
        to: stop('Regensburg Hbf'),
      },
    ],
  };
}

test('giờ hiển thị theo giờ Đức (Europe/Berlin)', () => {
  assert.equal(berlinTime('2026-12-08T13:00:00Z'), '14:00'); // mùa đông UTC+1
  assert.equal(berlinTime('2026-07-01T13:00:00Z'), '15:00'); // mùa hè UTC+2
});

test('tính trễ giờ, đổi đường ray và chuyển tàu gấp', () => {
  const j = normalizeItinerary(delayedItinerary());
  assert.equal(j.status, 'delayed');
  assert.equal(j.departure.plannedText, '14:00');
  assert.equal(j.departure.actualText, '14:12');
  assert.equal(j.departure.delayMin, 12);
  assert.equal(j.transfersCount, 1);
  assert.equal(j.trackChanged, true);
  assert.equal(j.legs[0].from.track, '9');
  assert.equal(j.legs[0].from.plannedTrack, '7');
  assert.equal(j.legs[0].line, 'ICE 1005');
  assert.equal(j.legs[0].stops[0].arrival.delayMin, 12);
  assert.equal(j.transfers.length, 1);
  assert.equal(j.transfers[0].minutes, 3);
  assert.equal(j.transfers[0].plannedMinutes, 15);
  assert.equal(j.transfers[0].tight, true);
  assert.equal(j.transfers[0].stationId, 'nbg');
  assert.equal(j.tightTransfer, true);
});

test('chuyến bị hủy được đánh dấu cancelled', () => {
  const j = normalizeItinerary(delayedItinerary({ secondCancelled: true }));
  assert.equal(j.status, 'cancelled');
  assert.equal(j.transfers[0].missed, true);
  assert.equal(j.transfers[0].tight, false);
});

test('dữ liệu thật từ Transitous được chuẩn hóa không lỗi', () => {
  const raw = JSON.parse(readFileSync(new URL('./fixtures/plan_real.json', import.meta.url), 'utf8'));
  const r = normalizePlan(raw);
  assert.ok(r.journeys.length > 0);
  assert.ok(r.laterCursor);
  for (const j of r.journeys) {
    assert.match(j.departure.actualText, /^\d\d:\d\d$/);
    assert.ok(j.durationMin > 0);
    assert.ok(['onTime', 'delayed', 'cancelled', 'missedTransfer'].includes(j.status));
  }
});

test('gợi ý tên ga tiếng Việt/không dấu sang tiếng Đức', () => {
  assert.equal(toGermanQuery('ga trung tâm Munich'), 'München Hbf');
  assert.equal(toGermanQuery('Koeln ga chính'), 'Köln Hbf');
  assert.equal(toGermanQuery('Nuremberg'), 'Nürnberg');
  assert.equal(toGermanQuery('sân bay Frankfurt'), 'Flughafen Frankfurt');
  assert.equal(toGermanQuery('  Berlin   Hbf '), 'Berlin Hbf');
});

test('màu tuyến: chuẩn hóa mã hex, bỏ giá trị sai', async () => {
  const { hexColor } = await import('../src/normalize.js');
  assert.equal(hexColor('408335'), '#408335');
  assert.equal(hexColor('#ff0000'), '#FF0000');
  assert.equal(hexColor(''), null);
  assert.equal(hexColor('xyz'), null);
  assert.equal(hexColor(undefined), null);
});

test('điểm theo tọa độ: "START"/"END" đổi thành tên dễ hiểu', () => {
  const coord = (name) => ({ name, lat: 51.48, lon: 7.22 });
  const raw = {
    from: coord('START'),
    to: stop('Köln Hbf'),
    itineraries: [
      {
        ...delayedItinerary(),
        legs: [
          {
            mode: 'WALK',
            duration: 300,
            distance: 350,
            startTime: '2026-12-08T12:55:00Z',
            endTime: '2026-12-08T13:00:00Z',
            from: coord('START'),
            to: stop('Frankfurt (Main) Hbf'),
          },
          ...delayedItinerary().legs,
        ],
      },
    ],
  };
  const r = normalizePlan(raw, { fromName: 'Vị trí hiện tại' });
  assert.equal(r.from, 'Vị trí hiện tại');
  assert.equal(r.journeys[0].legs[0].from.name, 'Vị trí hiện tại');
  assert.equal(r.journeys[0].legs[0].to.name, 'Frankfurt (Main) Hbf');
  // Không có tên gửi kèm: dùng tên mặc định, không bao giờ hiện "START"/"END".
  const plain = normalizePlan({ ...raw, to: coord('END') });
  assert.equal(plain.from, 'Điểm xuất phát');
  assert.equal(plain.to, 'Điểm đến');
  // Ga thật tên "START" (có stopId) giữ nguyên.
  assert.equal(normalizePlan({ from: stop('START'), itineraries: [] }).from, 'START');
});

test('lấy đường ray từ description khi track và scheduledTrack trống', () => {
  const mk = (extra) =>
    normalizeItinerary({
      startTime: '2026-12-08T13:00:00Z',
      endTime: '2026-12-08T13:30:00Z',
      duration: 1800,
      legs: [
        {
          mode: 'REGIONAL_RAIL',
          routeShortName: 'RE 3',
          duration: 1800,
          from: stop('Bochum Hbf', extra),
          to: stop('Düsseldorf Hbf'),
        },
      ],
    }).legs[0].from.track;

  assert.equal(mk({ description: 'Gleis 4' }), '4');
  assert.equal(mk({ description: 'Bstg. 12a' }), '12a');
  assert.equal(mk({ description: 'Gleis 6 D-G' }), '6 D-G');
  assert.equal(mk({ description: 'Gleis 11  A-C' }), '11 A-C');
  assert.equal(mk({ description: 'Gleis 9-10' }), null);
  assert.equal(mk({ track: '7', description: 'Gleis 4' }), '7');
});

test('normalizePlan bỏ các hành trình FlixBus và FlixTrain', () => {
  const out = normalizePlan({
    itineraries: [
      {
        startTime: '2026-12-08T10:00:00Z',
        endTime: '2026-12-08T12:00:00Z',
        duration: 7200,
        legs: [
          {
            mode: 'LONG_DISTANCE',
            routeShortName: 'FLX 20',
            agencyName: 'FlixTrain',
            duration: 7200,
            from: stop('Berlin Hbf'),
            to: stop('Köln Hbf'),
          },
        ],
      },
      {
        startTime: '2026-12-08T10:00:00Z',
        endTime: '2026-12-08T13:00:00Z',
        duration: 10800,
        legs: [
          {
            mode: 'COACH',
            routeShortName: '042',
            agencyName: 'FlixBus',
            duration: 10800,
            from: stop('Berlin ZOB'),
            to: stop('Köln'),
          },
        ],
      },
      delayedItinerary(),
    ],
  });
  assert.equal(out.journeys.length, 1);
  assert.deepEqual(out.journeys[0].lines, ['ICE 1005', 'RE 1']);
});

test('bổ sung tên thành phố khi trạm chỉ ghi "Hauptbahnhof"', async () => {
  const { qualifyGenericStationName, normalizeStation } = await import('../src/normalize.js');
  assert.equal(
    qualifyGenericStationName('Hauptbahnhof', { stopId: 'de-DELFI_de:08111:6118:0:1' }),
    'Stuttgart Hauptbahnhof',
  );
  assert.equal(
    qualifyGenericStationName('Karlsruhe Hauptbahnhof', { stopId: 'de-DELFI_de:08212:100' }),
    'Karlsruhe Hauptbahnhof',
  );
  assert.equal(
    normalizeStation({
      id: 'de-DELFI_de:08111:6118',
      name: 'Hauptbahnhof',
      areas: [{ name: 'Stuttgart', default: true }],
      lat: 48.78,
      lon: 9.18,
      country: 'DE',
    }).name,
    'Stuttgart Hauptbahnhof',
  );
});
