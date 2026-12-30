import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { test } from 'node:test';

import { FLUTTER_APK_UPSTREAM, FLUTTER_UPDATE_MANIFEST_UPSTREAM, apkDownloadHeaders, fetchApkUpstream } from '../functions/_lib/flutter_apk.js';

const root = new URL('..', import.meta.url).pathname;
const read = (relative) => readFileSync(`${root}/${relative}`, 'utf8');

test('the APK proxy follows GitHub redirects by hand and keeps Range on every hop', async () => {
  const hops = [];
  const body = new Uint8Array([1, 2, 3, 4]);
  const fetchFn = async (url, init) => {
    hops.push({ url, method: init.method, range: init.headers.get('Range'), redirect: init.redirect });
    if (url.endsWith('/releases/download/nowssb-flutter-android/NowssB-Flutter-Android.apk')) {
      return new Response(null, {
        status: 302,
        headers: { Location: 'https://release-assets.githubusercontent.com/apk?sig=1' },
      });
    }
    return new Response(body, {
      status: 206,
      headers: {
        'Content-Type': 'application/octet-stream',
        'Content-Range': 'bytes 100-103/677549873',
        'Content-Length': '4',
        'Content-Encoding': 'gzip',
      },
    });
  };

  const request = new Request('https://nowssb.com/download/flutter.apk', {
    headers: { Range: 'bytes=100-' },
  });
  const res = await fetchApkUpstream(FLUTTER_APK_UPSTREAM, request, { fetchFn });

  assert.equal(hops.length, 2);
  assert.equal(hops[0].redirect, 'manual');
  assert.equal(hops[1].redirect, 'manual');
  assert.equal(hops[0].range, 'bytes=100-');
  assert.equal(hops[1].range, 'bytes=100-');
  assert.equal(hops[1].url, 'https://release-assets.githubusercontent.com/apk?sig=1');
  assert.equal(res.status, 206);

  const headers = apkDownloadHeaders(res, { hasRange: true });
  assert.equal(headers.get('Content-Type'), 'application/vnd.android.package-archive');
  assert.match(headers.get('Content-Disposition') ?? '', /NowssB-Flutter-Android\.apk/);
  assert.equal(headers.get('Accept-Ranges'), 'bytes');
  assert.equal(headers.get('Cache-Control'), 'no-store');
  assert.equal(headers.get('Content-Range'), 'bytes 100-103/677549873');
  assert.equal(headers.get('content-encoding'), null);
});

test('the site middleware uses the hand-followed APK fetch, not redirect: follow', () => {
  const middleware = read('functions/_middleware.js');
  assert.match(middleware, /fetchApkUpstream/);
  assert.match(middleware, /apkDownloadHeaders/);
  assert.doesNotMatch(middleware, /redirect: 'follow'/);
});

test('the update manifest is proxied from the same GitHub release, without a browser redirect', async () => {
  assert.match(FLUTTER_UPDATE_MANIFEST_UPSTREAM, /NowssB-Flutter-update\.json$/);
  const hops = [];
  const fetchFn = async (url, init) => {
    hops.push({ url, redirect: init.redirect });
    if (url.endsWith('/NowssB-Flutter-update.json')) {
      return new Response(null, {
        status: 302,
        headers: { Location: 'https://release-assets.githubusercontent.com/update.json?sig=1' },
      });
    }
    return new Response('{"build":1817}', {
      status: 200,
      headers: { 'Content-Type': 'application/octet-stream' },
    });
  };
  const request = new Request('https://nowssb.com/download/flutter-update.json');
  const res = await fetchApkUpstream(FLUTTER_UPDATE_MANIFEST_UPSTREAM, request, { fetchFn });
  assert.equal(hops.length, 2);
  assert.equal(hops[0].redirect, 'manual');
  assert.equal(await res.text(), '{"build":1817}');
  const middleware = read('functions/_middleware.js');
  assert.match(middleware, /\/download\/flutter-update\.json/);
  assert.match(middleware, /FLUTTER_UPDATE_MANIFEST_UPSTREAM/);
});
