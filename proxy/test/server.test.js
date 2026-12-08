import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { createServer } from '../src/server.js';
import { UpstreamError } from '../src/transitous.js';

const realPlan = JSON.parse(readFileSync(new URL('./fixtures/plan_real.json', import.meta.url), 'utf8'));

async function withServer(deps, fn) {
  const server = createServer(deps).listen(0);
  await new Promise((r) => server.once('listening', r));
  const base = `http://127.0.0.1:${server.address().port}`;
  try {
    await fn(base);
  } finally {
    server.close();
  }
}

test('GET /api/journeys trả lộ trình đã chuẩn hóa kèm nguồn và miễn trừ', async () => {
  await withServer({ geocode: async () => [], plan: async () => realPlan }, async (base) => {
    const res = await fetch(`${base}/api/journeys?from=a&to=b`);
    assert.equal(res.status, 200);
    const body = await res.json();
    assert.ok(body.journeys.length > 0);
    assert.match(body.source.text, /Transitous/);
    assert.match(body.disclaimer, /đối chiếu bảng điện tử/);
  });
});

test('thiếu ga trả lỗi tiếng Việt', async () => {
  await withServer({ geocode: async () => [], plan: async () => realPlan }, async (base) => {
    const res = await fetch(`${base}/api/journeys?from=a`);
    assert.equal(res.status, 400);
    assert.match((await res.json()).error.message, /chọn cả ga đi và ga đến/);
  });
});

test('mạng yếu/timeout trả thông báo dễ hiểu', async () => {
  const plan = async () => {
    throw new UpstreamError('timeout', 't');
  };
  await withServer({ geocode: async () => [], plan }, async (base) => {
    const res = await fetch(`${base}/api/journeys?from=a&to=b`);
    assert.equal(res.status, 504);
    assert.match((await res.json()).error.message, /Máy chủ dữ liệu đang bận hoặc phản hồi chậm/);
  });
});

test('mã ga cũ bị từ chối thì thử lại bằng tọa độ', async () => {
  const calls = [];
  const plan = async (args) => {
    calls.push(args.fromPlace);
    if (args.fromPlace === 'old-id') throw new UpstreamError('badRequest', 'x', 400);
    return realPlan;
  };
  await withServer({ geocode: async () => [], plan }, async (base) => {
    const res = await fetch(`${base}/api/journeys?from=old-id&fromLat=48.1&fromLon=11.5&to=b`);
    assert.equal(res.status, 200);
    assert.deepEqual(calls, ['old-id', '48.1,11.5']);
  });
});

test('vị trí hiện tại: gửi tọa độ cho Transitous, tên chỉ dùng để hiển thị', async () => {
  const calls = [];
  const plan = async (args) => {
    calls.push(args);
    return { ...realPlan, from: { name: 'START', lat: 51.48, lon: 7.22 } };
  };
  await withServer({ geocode: async () => [], plan }, async (base) => {
    const name = encodeURIComponent('Vị trí hiện tại');
    const res = await fetch(`${base}/api/journeys?fromLat=51.4818&fromLon=7.2162&fromName=${name}&to=b`);
    assert.equal(res.status, 200);
    assert.equal(calls[0].fromPlace, '51.4818,7.2162');
    assert.ok(!JSON.stringify(calls[0]).includes('Vị trí'));
    assert.equal((await res.json()).from, 'Vị trí hiện tại');
  });
});

test('GET /api/stations lọc ga, bỏ trùng tên, chuyển tên tiếng Việt', async () => {
  let asked;
  const geocode = async (q) => {
    asked = q;
    return [
      { type: 'STOP', id: '1', name: 'München Hbf', lat: 1, lon: 2, country: 'DE', areas: [{ name: 'München', default: true }] },
      { type: 'STOP', id: '2', name: 'München Hbf', lat: 1, lon: 2, country: 'DE', areas: [] },
      { type: 'ADDRESS', id: '3', name: 'Hauptstraße', lat: 1, lon: 2 },
    ];
  };
  await withServer({ geocode, plan: async () => realPlan }, async (base) => {
    const body = await (await fetch(`${base}/api/stations?q=${encodeURIComponent('ga trung tâm Munich')}`)).json();
    assert.equal(asked, 'München Hbf');
    assert.equal(body.stations.length, 1);
    assert.equal(body.stations[0].city, 'München');
  });
});
