/**
 * Assemble the static website output for Cloudflare Pages.
 *
 * The repository keeps the original video files for GitHub/archive access, but
 * Cloudflare Pages rejects files larger than 25 MiB. The two oversized web
 * videos are served from the public R2 media domain and are intentionally
 * omitted from this deployment output.
 */
import { cp, mkdir, readdir, rm } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const out = path.join(root, '.pages-dist');
const omitted = new Set([]);
const skippedDirectories = new Set([
  '.git',
  '.github',
  '.pages-dist',
  '.wrangler',
  'flutter_app',
  'node_modules',
]);

await rm(out, { recursive: true, force: true });
await mkdir(out, { recursive: true });

async function copyTree(relative) {
  const top = relative.split(path.sep)[0];
  if (skippedDirectories.has(top) || omitted.has(relative)) return 0;

  const source = path.join(root, relative);
  const target = path.join(out, relative);
  const entries = await readdir(source, { withFileTypes: true }).catch(() => null);
  if (!entries) {
    await cp(source, target, { force: true });
    return 1;
  }

  await mkdir(target, { recursive: true });
  let count = 0;
  for (const entry of entries) {
    count += await copyTree(path.join(relative, entry.name));
  }
  return count;
}

const entries = await readdir(root, { withFileTypes: true });
let copied = 0;
for (const entry of entries) copied += await copyTree(entry.name);

// Also publish teacher-recorded word audio (.m4a/.wav) to /assets/words/
// so the app has a zero-downtime Pages fallback alongside Cloudflare R2.
const wordsSrc = path.join(root, 'flutter_app', 'assets', 'words');
const wordsDst = path.join(out, 'assets', 'words');
let wordsCopied = 0;
async function copyWordsTree(src, dst) {
  const list = await readdir(src, { withFileTypes: true }).catch(() => null);
  if (!list) return;
  await mkdir(dst, { recursive: true });
  for (const e of list) {
    const s = path.join(src, e.name);
    const d = path.join(dst, e.name);
    if (e.isDirectory()) {
      await copyWordsTree(s, d);
    } else if (/\.(m4a|wav|mp3)$/i.test(e.name)) {
      await cp(s, d, { force: true });
      wordsCopied++;
    }
  }
}
await copyWordsTree(wordsSrc, wordsDst);
copied += wordsCopied;

console.log(`Cloudflare Pages output ready: ${copied} files copied to ${path.relative(root, out)} (${wordsCopied} word audio files)`);
console.log(`Omitted oversized R2-served videos: ${omitted.size}`);
