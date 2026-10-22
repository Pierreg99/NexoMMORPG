// Headless smoke test: serves the repo, opens client/models-viewer.html?model=<id> for every model
// in assets/models/catalog.json and fails on load errors or console errors. Optional screenshots.
// Usage: node tools/validate/viewer-smoke.mjs [--shots <dir>] [--clip Walk --t 0.3]
// Needs Chrome/Chromium (CHROME_PATH env, default /usr/bin/google-chrome) and network access to cdn.jsdelivr.net (three.js).
import { createServer } from 'node:http';
import { readFileSync, existsSync, mkdirSync } from 'node:fs';
import { join, resolve, extname, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import puppeteer from 'puppeteer-core';

const args = process.argv.slice(2);
const opt = (k, d) => (args.includes(k) ? args[args.indexOf(k) + 1] : d);
const repo = resolve(join(dirname(fileURLToPath(import.meta.url)), '..', '..'));
const assets = JSON.parse(readFileSync(join(repo, 'assets/models/catalog.json'), 'utf8')).assets;
const types = { '.html': 'text/html', '.js': 'text/javascript', '.mjs': 'text/javascript', '.json': 'application/json', '.glb': 'model/gltf-binary', '.svg': 'image/svg+xml' };
const server = createServer((req, res) => {
  const p = join(repo, decodeURIComponent(new URL(req.url, 'http://x').pathname));
  if (!p.startsWith(repo) || !existsSync(p)) { res.writeHead(404); return res.end(); }
  res.writeHead(200, { 'content-type': types[extname(p)] || 'application/octet-stream' });
  res.end(readFileSync(p));
}).listen(0);
const port = server.address().port;
const shots = opt('--shots');
if (shots) mkdirSync(shots, { recursive: true });
const browser = await puppeteer.launch({
  executablePath: process.env.CHROME_PATH || '/usr/bin/google-chrome',
  headless: true,
  args: ['--no-sandbox', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'],
});
let failed = 0;
for (const { id } of assets) {
  const page = await browser.newPage();
  await page.setViewport({ width: 900, height: 650 });
  const errors = [];
  page.on('console', (m) => { if (m.type() === 'error') errors.push(m.text()); });
  page.on('pageerror', (e) => errors.push(String(e)));
  const q = new URLSearchParams({ model: id });
  if (opt('--clip')) q.set('clip', opt('--clip'));
  if (opt('--t')) q.set('t', opt('--t'));
  if (opt('--cam')) q.set('cam', opt('--cam'));
  await page.goto(`http://127.0.0.1:${port}/client/models-viewer.html?${q}`, { waitUntil: 'load', timeout: 60000 });
  let state = 'timeout';
  try { await page.waitForFunction(() => document.body.dataset.loaded, { timeout: 60000 }); state = await page.evaluate(() => document.body.dataset.loaded); } catch {}
  const status = await page.evaluate(() => document.getElementById('status').textContent);
  await new Promise((r) => setTimeout(r, 500));
  if (shots) await page.screenshot({ path: join(shots, `${id}.png`) });
  const ok = state === id && errors.length === 0;
  if (!ok) failed++;
  console.log(`${ok ? 'OK  ' : 'FAIL'} ${id.padEnd(17)} ${status}${errors.length ? '  errors: ' + errors.join(' | ') : ''}`);
  await page.close();
}
await browser.close();
server.close();
console.log(failed ? `${failed} viewer load(s) failed` : 'Viewer loaded every model without console errors');
process.exit(failed ? 1 : 0);
