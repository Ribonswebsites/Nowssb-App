// Offline tests for the admin Dashboard earnings card's server action.
// Run: node --test tests/admin-earnings.test.mjs
import test from 'node:test';
import assert from 'node:assert/strict';
import { memStore } from './admin/memstore.mjs';
import * as A from '../functions/_lib/admin_core.js';
import { handleAdmin } from '../functions/_lib/admin_route.js';

const DAY = 86400000;
const IST = 330 * 60000;
// Wednesday 23 Dec 2026, 13:30 India time.
const NOW = Date.UTC(2026, 11, 23, 8, 0);
const ist = (y, m, d, h = 12) => Date.UTC(y, m, d, h) - IST;
const deps = (db) => ({ db, auth: null, push: null, r2: null, admin: { uid: 'boss', email: 'b@x.com' }, now: NOW });
const sale = (at, payINR, extra = {}) => ({ orderId: 'o', buyerUid: 'u', kind: 'word', payINR, status: 'cleared', test: false, at, ...extra });

test('earnings: empty project is all zero, 7 week days and 30 daily rows', async () => {
  const e = await A.earnings(deps(memStore({})), {});
  assert.equal(e.ok, true);
  assert.equal(e.currency, 'INR');
  assert.equal(e.today.inr, 0);
  assert.equal(e.week.inr, 0);
  assert.equal(e.week.days.length, 7);
  assert.deepEqual(e.week.days.map((d) => d.dow), ['M', 'T', 'W', 'T', 'F', 'S', 'S']);
  assert.equal(e.week.todayIndex, 2);
  assert.deepEqual(e.week.days.map((d) => d.future), [false, false, false, true, true, true, true]);
  assert.equal(e.week.start, '2026-12-21');
  assert.equal(e.daily.length, 30);
  assert.equal(e.daily[29].day, '2026-12-23');
  assert.equal(e.month.name, 'December');
  assert.equal(e.month.inr, 0);
  assert.equal(e.truncated, false);
});

test('earnings: cleared sales by India day; tests left out; refunds counted, not earned', async () => {
  const db = memStore({
    'sales/a': sale(ist(2026, 11, 23, 9), 199.5),
    'sales/b': sale(ist(2026, 11, 23, 0, 30) + 30 * 60000, 100, { kind: 'subscription' }),
    'sales/c': sale(ist(2026, 11, 21, 23), 50.25),
    'sales/d': sale(ist(2026, 11, 22, 10), 999, { status: 'reversed' }),
    'sales/e': sale(ist(2026, 11, 22, 10), 500, { test: true }),
    'sales/f': sale(ist(2026, 11, 16, 12), 300), // last week Wednesday (counted to date)
    'sales/g': sale(ist(2026, 11, 18, 12), 80), // last week Friday (after this point)
    'sales/h': sale(ist(2026, 10, 10, 12), 1000), // November
    'sales/i': sale(ist(2026, 10, 28, 12), 40), // November, after the 23rd
    'sales/z': sale(NOW + 3600e3, 777), // clock skew: future rows ignored
  });
  const e = await A.earnings(deps(db), { tzOffsetMin: 330 });
  assert.equal(e.today.inr, 299.5);
  assert.equal(e.today.orders, 2);
  assert.deepEqual(e.week.days.map((d) => d.inr), [50.25, 0, 299.5, 0, 0, 0, 0]);
  assert.equal(e.week.days[1].refunds, 1);
  assert.equal(e.week.inr, 349.75);
  assert.equal(e.week.orders, 3);
  assert.equal(e.week.refunds, 1);
  assert.equal(e.week.lastWeekInr, 380);
  assert.equal(e.week.lastWeekToDateInr, 300);
  assert.equal(e.month.inr, 349.75 + 300 + 80);
  assert.equal(e.month.orders, 5);
  assert.equal(e.month.refunds, 1);
  assert.equal(e.month.prevInr, 1040);
  assert.equal(e.month.prevToDateInr, 1000);
  assert.equal(e.testOrders, 1);
  assert.equal(e.byKind30d.subscription, 100);
  assert.equal(e.byKind30d.word, 199.5 + 50.25 + 300 + 80 + 40); // 30 days reach back to 24 Nov
  assert.equal(e.daily.find((d) => d.day === '2026-12-22').refunds, 1);
});

test('earnings: is read-only (writes nothing)', async () => {
  const db = memStore({ 'sales/a': sale(NOW - 3600e3, 10) });
  const before = JSON.stringify([...db.store.entries()]);
  await A.earnings(deps(db), {});
  assert.equal(JSON.stringify([...db.store.entries()]), before);
});

test('earnings route: admin-only like every console action', async () => {
  const db = memStore({ 'admins/boss': { at: 1 } });
  const req = () => new Request('https://nowssb.com/api/admin/earnings', { method: 'POST', body: '{}' });
  let r = await handleAdmin({ request: req(), env: {}, params: { action: 'earnings' } }, { db, claims: { sub: 'eve' } });
  assert.equal(r.status, 403);
  r = await handleAdmin({ request: req(), env: {}, params: { action: 'earnings' } }, { db, claims: { sub: 'boss', email: 'b@x.com' } });
  assert.equal(r.status, 200);
  const j = await r.json();
  assert.equal(j.ok, true);
  assert.equal(j.week.days.length, 7);
});
