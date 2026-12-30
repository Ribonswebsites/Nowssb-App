// Streams the Flutter Android APK for /download/flutter.apk.
//
// The file lives on the nowssb-flutter-android GitHub release (~650 MB).
// fetch({ redirect: 'follow' }) drops the Range header on GitHub's
// cross-origin hop to the signed asset URL, so a dropped phone download
// would start again from 0 and never finish. Redirects are followed
// by hand so Range is sent to every hop. The body is passed through
// untouched — it is larger than the Worker's memory and the 512 MB
// CDN cache, so it must not be buffered or cached at the edge.

export const FLUTTER_APK_UPSTREAM =
  'https://github.com/Ribonswebsites/Nowssb-App/releases/download/nowssb-flutter-android/NowssB-Flutter-Android.apk';

export const FLUTTER_UPDATE_MANIFEST_UPSTREAM =
  'https://github.com/Ribonswebsites/Nowssb-App/releases/download/nowssb-flutter-android/NowssB-Flutter-update.json';

export async function fetchApkUpstream(url, request, { fetchFn = fetch } = {}) {
  const headers = new Headers();
  const range = request.headers.get('Range') || request.headers.get('range');
  if (range) headers.set('Range', range);
  headers.set('Accept-Encoding', 'identity');
  headers.set('User-Agent', 'NowssB-Android');

  const method = request.method === 'HEAD' ? 'HEAD' : 'GET';
  let current = url;
  for (let hop = 0; hop < 8; hop++) {
    const res = await fetchFn(current, { method, headers, redirect: 'manual' });
    if (res.status >= 300 && res.status < 400) {
      const loc = res.headers.get('Location');
      if (!loc) return res;
      current = new URL(loc, current).toString();
      continue;
    }
    return res;
  }
  return new Response('Too many redirects while fetching the Flutter APK', {
    status: 502,
    headers: { 'Cache-Control': 'no-store' },
  });
}

export function apkDownloadHeaders(upstream, { hasRange = false } = {}) {
  const headers = new Headers(upstream.headers);
  headers.set('Content-Type', 'application/vnd.android.package-archive');
  headers.set('Content-Disposition', 'attachment; filename="NowssB-Flutter-Android.apk"');
  headers.set('Accept-Ranges', 'bytes');
  headers.set('Cache-Control', hasRange ? 'no-store' : 'public, max-age=300, s-maxage=300');
  headers.delete('content-encoding');
  return headers;
}
