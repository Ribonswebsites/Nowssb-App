import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { existsSync, readFileSync, readdirSync } from 'node:fs';
import { test } from 'node:test';

const root = new URL('..', import.meta.url).pathname;
const hash = (relative) => createHash('sha256').update(readFileSync(`${root}/${relative}`)).digest('hex');

test('the official logo is the favicon, launcher source, and in-app cutout', () => {
  for (const relative of [
    'assets/icons/nowssb-logo.png',
    'assets/icons/nowssb-logo-light.png',
    'assets/icons/favicon.png',
    'assets/icons/app-icon-192.png',
    'assets/icons/app-icon-512.png',
    'flutter_app/assets/icons/nowssb-logo.png',
    'flutter_app/android-config/adaptive-res/mipmap-xxxhdpi/ic_launcher.png',
    'flutter_app/android-config/adaptive-res/mipmap-xxxhdpi/ic_launcher_foreground.png',
    'flutter_app/android-config/ic_stat_nowssb.png',
    'flutter_app/ios-config/AppIcon.appiconset/Icon-1024.png',
    'flutter_app/web/favicon.png',
  ]) {
    assert.equal(existsSync(`${root}/${relative}`), true, relative);
  }
  const android = readFileSync(`${root}/tools/flutter-android.mjs`, 'utf8');
  assert.match(android, /adaptive-res/);
  assert.match(android, /notification-pictures/);
  assert.match(android, /notif_pic_/);
  assert.doesNotMatch(android, /setLargeIcon/);
});

test('each notification kind has a distinct compressed 16:9 picture', () => {
  const dir = `${root}/flutter_app/assets/icons/notif/pictures`;
  const files = readdirSync(dir).filter((name) => name.endsWith('.jpg')).sort();
  assert.deepEqual(files, [
    'app_update.jpg',
    'inbox.jpg',
    'new_content.jpg',
    'requests.jpg',
    'rewards.jpg',
    'routine.jpg',
    'streak.jpg',
    'subscription.jpg',
    'weekly.jpg',
    'word_of_day.jpg',
  ]);
  assert.equal(existsSync(`${dir}/daily_spin.jpg`), false);
  assert.equal(existsSync(`${dir}/offers.jpg`), false);
  assert.equal(existsSync(`${dir}/reader.jpg`), false);
  const hashes = new Set();
  for (const name of files) {
    const bytes = readFileSync(`${dir}/${name}`);
    assert.ok(bytes.length < 220000, `${name} is ${bytes.length} bytes`);
    assert.deepEqual(jpegSize(bytes), { width: 1280, height: 720 }, name);
    hashes.add(createHash('sha256').update(bytes).digest('hex'));
    const committed = hash(`flutter_app/android-config/notification-pictures/${name}`);
    assert.equal(committed, createHash('sha256').update(bytes).digest('hex'), name);
  }
  assert.equal(hashes.size, files.length);
});

function jpegSize(bytes) {
  let i = 2;
  while (i < bytes.length) {
    if (bytes[i] !== 0xff) break;
    const marker = bytes[i + 1];
    const size = bytes.readUInt16BE(i + 2);
    if (marker >= 0xc0 && marker <= 0xc3) {
      return { height: bytes.readUInt16BE(i + 5), width: bytes.readUInt16BE(i + 7) };
    }
    i += 2 + size;
  }
  throw new Error('not a JPEG');
}
