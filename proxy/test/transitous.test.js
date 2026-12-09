import { test, beforeEach } from 'node:test';
import assert from 'node:assert/strict';
import { getJson, plan, cache, userAgent, BASE_URL, transitModesFor, CACHE_TTL_MS } from '../src/transitous.js';

function fakeFetch(body = { ok: true }) {
  const calls = [];
  const impl = async (url, init) => {
    calls.push({ url, headers: init.headers });
    return { status: 200, json: async () => body };
  };
  return { impl, calls };
}

beforeEach(() => cache.clear());

test('chỉ gọi máy chủ công khai api.transitous.org', () => {
  assert.equal(BASE_URL, 'https://api.transitous.org/api');
});

test('User-Agent đúng định dạng BahnVN/1.0.0 (link mã nguồn)', () => {
  assert.match(userAgent(), /^BahnVN\/1\.0\.0 \(https:\/\/github\.com\/.+\/.+\)$/);
});

test('mọi lượt gọi gửi User-Agent và chỉ tới BASE_URL', async () => {
  const f = fakeFetch();
  await getJson('/v1/geocode', { text: 'Köln' }, { fetchImpl: f.impl });
  assert.equal(f.calls.length, 1);
  assert.ok(f.calls[0].url.startsWith('https://api.transitous.org/api/v1/geocode?'));
  assert.equal(f.calls[0].headers['User-Agent'], userAgent());
});

test('cùng tham số trong 60 giây: trả bộ nhớ đệm, không gọi lại', async () => {
  assert.equal(CACHE_TTL_MS, 60_000);
  const f = fakeFetch({ itineraries: [] });
  const args = { fromPlace: 'a', toPlace: 'b', modes: ['fast'] };
  await plan(args, { fetchImpl: f.impl });
  await plan({ ...args }, { fetchImpl: f.impl });
  assert.equal(f.calls.length, 1);
  await plan({ ...args, toPlace: 'c' }, { fetchImpl: f.impl });
  assert.equal(f.calls.length, 2);
});

test('hết 60 giây thì gọi lại', async () => {
  const f = fakeFetch();
  await getJson('/x', { a: 1 }, { fetchImpl: f.impl, ttlMs: 1 });
  await new Promise((r) => setTimeout(r, 5));
  await getJson('/x', { a: 1 }, { fetchImpl: f.impl, ttlMs: 1 });
  assert.equal(f.calls.length, 2);
});

test('hai yêu cầu trùng cùng lúc chỉ tạo một lượt gọi', async () => {
  const f = fakeFetch();
  await Promise.all([getJson('/y', { q: 1 }, { fetchImpl: f.impl }), getJson('/y', { q: 1 }, { fetchImpl: f.impl })]);
  assert.equal(f.calls.length, 1);
});

test('nhóm loại tàu -> transitModes (luôn bỏ COACH)', () => {
  const allModes = transitModesFor([]).split(',');
  assert.ok(!allModes.includes('COACH'));
  assert.ok(allModes.includes('BUS'));
  assert.ok(!transitModesFor(['fast', 'regional', 'local']).split(',').includes('COACH'));
  assert.equal(transitModesFor(['fast']), 'HIGHSPEED_RAIL,LONG_DISTANCE,NIGHT_RAIL');
  assert.match(transitModesFor(['regional', 'local']), /REGIONAL_RAIL.*BUS/);
  const noFast = transitModesFor(['regional', 'local']).split(',');
  assert.ok(!noFast.includes('RAIL'));
  assert.ok(!noFast.includes('HIGHSPEED_RAIL'));
  assert.ok(!noFast.includes('LONG_DISTANCE'));
});
