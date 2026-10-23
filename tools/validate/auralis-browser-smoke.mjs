// Browser regression for the local quest. Software WebGL is diagnostic, not device acceptance.
// CHROME_PATH=/path/to/chrome node tools/validate/auralis-browser-smoke.mjs
// Set NEXO_CHROME_NO_SANDBOX=1 only in an isolated container that requires it.
import assert from 'node:assert/strict';
import { createServer } from 'node:http';
import { readFileSync, mkdirSync, writeFileSync } from 'node:fs';
import { resolve, extname, sep } from 'node:path';
import { fileURLToPath } from 'node:url';
import puppeteer from 'puppeteer-core';

const root = resolve(fileURLToPath(new URL('../../', import.meta.url)));
const mobileOnly = process.argv.includes('--mobile-only');
const output = resolve(root, mobileOnly ? 'build/auralis-browser-mobile-report.json' : 'build/auralis-browser-report.json');
const headless = !process.argv.includes('--headed');
const report = { status: 'running', scope: mobileOnly ? 'mobile-only' : 'full', headless, hardwareAcceptance: 'unverified', checks: [], errors: [] };
const types = { '.html': 'text/html', '.css': 'text/css', '.jpg': 'image/jpeg', '.js': 'text/javascript', '.mjs': 'text/javascript', '.json': 'application/json', '.glb': 'model/gltf-binary' };
const server = createServer((request, response) => {
  try {
    const path = resolve(root, '.' + decodeURIComponent(new URL(request.url, 'http://localhost').pathname));
    if (path !== root && !path.startsWith(root + sep)) { response.writeHead(403).end(); return; }
    if (path.endsWith('/favicon.ico')) { response.writeHead(204).end(); return; }
    const data = readFileSync(path);
    response.writeHead(200, { 'Content-Type': types[extname(path)] || 'application/octet-stream', 'Cache-Control': 'no-store' });
    response.end(data);
  } catch { response.writeHead(404).end(); }
});
const passed = message => { report.checks.push(message); console.log('PASS ' + message); };
const wait = milliseconds => new Promise(resolve => setTimeout(resolve, milliseconds));
let browser;
try {
  mkdirSync(resolve(root, 'build'), { recursive: true });
  await new Promise((resolve, reject) => { server.once('error', reject); server.listen(0, '127.0.0.1', resolve); });
  const args = ['--no-first-run', '--no-default-browser-check'];
  if (headless) args.push('--enable-unsafe-swiftshader');
  if (process.env.NEXO_CHROME_NO_SANDBOX === '1') args.push('--no-sandbox');
  const proxyValue = process.env.HTTPS_PROXY || process.env.HTTP_PROXY;
  const proxy = proxyValue ? new URL(proxyValue) : null;
  if (proxy) args.push('--proxy-server=' + proxy.origin, '--proxy-bypass-list=localhost;127.0.0.1');
  browser = await puppeteer.launch({ executablePath: process.env.CHROME_PATH || '/usr/bin/google-chrome', headless, args });
  const url = 'http://127.0.0.1:' + server.address().port + '/client/play-glb.html?qa=1&quality=performance';
  async function newPage(viewport = { width: 1280, height: 800 }) {
    const context = await browser.createBrowserContext();
    const page = await context.newPage();
    await page.setViewport(viewport);
    if (proxy?.username) await page.authenticate({ username: decodeURIComponent(proxy.username), password: decodeURIComponent(proxy.password) });
    page.on('pageerror', error => report.errors.push(String(error)));
    page.on('console', message => { if (message.type() === 'error') report.errors.push(message.text()); });
    return page;
  }
  const snapshot = page => page.evaluate(() => window.__nexoPilotQa());
  async function screenshot(page, filename) {
    if (!process.argv.includes('--screenshots')) return;
    await page.evaluate(() => window.__nexoPilotQa.freezeFrame());
    await page.waitForFunction(() => window.__nexoPilotQa().renderPaused, { timeout: 15000 });
    await page.screenshot({ path: resolve(root, 'build/' + filename) });
    await page.evaluate(() => window.__nexoPilotQa.resume());
  }
  async function ready(page) {
    await page.waitForFunction(() => { const qa = window.__nexoPilotQa?.(); return qa?.loaded === 'ready' && qa.graphics?.texturesReady; }, { timeout: 60000 });
    const qa = await snapshot(page);
    assert.equal(qa.webgl2, true);
    assert.equal(qa.hero.fallback, false);
    assert.equal(qa.dragon.fallback, false);
    assert.deepEqual(qa.graphics.textureFailures, []);
    return qa;
  }
  async function moveTo(page, destination) {
    const held = new Set();
    async function release() { for (const key of held) await page.keyboard.up(key); held.clear(); }
    try {
      for (let step = 0; step < 240; step++) {
        const position = (await snapshot(page)).gameplay.position;
        const dx = destination.x - position.x, dz = destination.z - position.z;
        if (Math.hypot(dx, dz) <= 0.7) {
          await release();
          const stopped = (await snapshot(page)).gameplay.position;
          if (Math.hypot(destination.x - stopped.x, destination.z - stopped.z) <= 1.1) return;
          continue;
        }
        const wanted = new Set(['Shift']);
        if (Math.abs(dx) > 0.4) wanted.add(dx > 0 ? 'd' : 'a');
        if (Math.abs(dz) > 0.4) wanted.add(dz > 0 ? 's' : 'w');
        for (const key of held) if (!wanted.has(key)) { await page.keyboard.up(key); held.delete(key); }
        for (const key of wanted) if (!held.has(key)) { await page.keyboard.down(key); held.add(key); }
        await wait(100);
      }
      throw new Error('Could not reach ' + JSON.stringify(destination));
    } finally { await release(); }
  }
  if (!mobileOnly) {
  const page = await newPage();
  await page.goto(url, { waitUntil: 'load', timeout: 60000 });
  const initial = await ready(page);
  report.renderer = initial.gpu.renderer;
  report.models = { hero: initial.hero, dragon: initial.dragon };
  for (const quality of ['cinematic', 'balanced', 'performance']) {
    await page.select('#renderQuality', quality);
    assert.equal((await snapshot(page)).graphics.quality, quality);
    if (quality === 'cinematic') {
      await screenshot(page, 'auralis-cinematic.png');
    }
  }
  // Input/save regressions need actual frames, not a high-resolution software benchmark.
  await page.setViewport({ width: 480, height: 320 });
  await page.evaluate(() => document.activeElement?.blur());
  passed('local PBR textures and all three graphics profiles load');
  await screenshot(page, 'auralis-start.png');
  await moveTo(page, { x: 3, z: -9 });
  await page.keyboard.press('e');
  assert.equal((await snapshot(page)).gameplay.quest.accepted, true);
  passed('quest accepted through keyboard interaction');
  for (const [index, position] of [{ x: -5, z: -1 }, { x: 5, z: -4 }, { x: -5, z: -11 }].entries()) {
    await moveTo(page, position);
    await page.keyboard.press('e');
    assert.equal((await snapshot(page)).gameplay.inventory.nexusShards, index + 1);
    if (index === 0) {
      const saved = (await snapshot(page)).gameplay;
      await page.reload({ waitUntil: 'load' });
      await ready(page);
      assert.deepEqual((await snapshot(page)).gameplay, saved);
      passed('mid-quest save and position restored after reload');
    }
  }
  await moveTo(page, { x: 3, z: -9 });
  await page.keyboard.press('e');
  let completed = (await snapshot(page)).gameplay;
  assert.equal(completed.quest.completed, true);
  assert.equal(completed.inventory.nexusEssence, 25);
  await page.keyboard.press('e');
  assert.deepEqual((await snapshot(page)).gameplay, completed);
  await page.reload({ waitUntil: 'load' });
  await ready(page);
  assert.deepEqual((await snapshot(page)).gameplay, completed);
  passed('all pickups, quest reward, duplicate interaction and completed save');
  await screenshot(page, 'auralis-complete.png');
  page.once('dialog', dialog => dialog.accept());
  await page.click('#resetProgress');
  assert.equal((await snapshot(page)).gameplay.quest.accepted, false);
  await page.keyboard.down('w');
  await page.waitForFunction(() => window.__nexoPilotQa().gameplay.position.z < 4.9, { timeout: 60000 });
  await page.keyboard.up('w');
  assert.ok((await snapshot(page)).gameplay.position.z < 5, 'reset button focus must not swallow movement');
  passed('reset clears progress and keyboard controls still work');
  await page.browserContext().close();

  }

  const mobile = await newPage({ width: 390, height: 844, isMobile: true, hasTouch: true });
  await mobile.goto(url, { waitUntil: 'load' }); await ready(mobile);
  const boxes = await mobile.evaluate(() => ['quest', 'touch', 'menu'].map(id => {
    const { x, y, width, height } = document.getElementById(id).getBoundingClientRect();
    return { id, x, y, width, height };
  }));
  await screenshot(mobile, 'auralis-mobile.png');
  const overlaps = (a, b) => a.x < b.x + b.width && a.x + a.width > b.x && a.y < b.y + b.height && a.y + a.height > b.y;
  assert.equal(overlaps(boxes[0], boxes[1]), false, 'touch controls overlap quest panel');
  assert.equal(overlaps(boxes[0], boxes[2]), false, 'avatar menu overlaps quest panel');
  const button = await mobile.$('[data-key="KeyW"]');
  const box = await button.boundingBox();
  await mobile.touchscreen.touchStart(box.x + box.width / 2, box.y + box.height / 2);
  await mobile.waitForFunction(() => window.__nexoPilotQa().gameplay.position.z < 4.9, { timeout: 60000 });
  await mobile.touchscreen.touchEnd();
  assert.ok((await snapshot(mobile)).gameplay.position.z < 5);
  passed('mobile viewport panels do not overlap and touch movement works');
  for (const viewport of [{ width: 320, height: 568 }, { width: 844, height: 390 }]) {
    await mobile.setViewport({ ...viewport, isMobile: true, hasTouch: true });
    await mobile.waitForFunction(expected => innerWidth === expected.width && innerHeight === expected.height, {}, viewport);
    await mobile.evaluate(() => new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(resolve))));
    const layout = await mobile.evaluate(() => ['quest', 'touch', 'menu'].map(id => {
      const element = document.getElementById(id);
      const { x, y, width, height } = element.getBoundingClientRect();
      return { id, x, y, width, height, display: getComputedStyle(element).display };
    }));
    assert.equal(layout[1].display, 'grid', 'touch controls must remain visible in landscape');
    assert.equal(overlaps(layout[0], layout[1]), false);
    assert.equal(overlaps(layout[0], layout[2]), false);
    for (const box of layout) {
      assert.ok(box.x >= -0.5 && box.y >= -0.5 && box.x + box.width <= viewport.width + 0.5 && box.y + box.height <= viewport.height + 0.5, JSON.stringify({ viewport, box }));
    }
  }
  passed('narrow portrait and landscape touch layouts remain usable');
  const corrupt = await mobile.evaluateOnNewDocument(() => localStorage.setItem('nexo-auralis-solo-v1', '{bad'));
  await mobile.reload({ waitUntil: 'load' }); await ready(mobile);
  assert.equal((await snapshot(mobile)).gameplay.quest.accepted, false);
  assert.match(await mobile.$eval('#saveStatus', element => element.textContent), /ungültig/);
  await mobile.removeScriptToEvaluateOnNewDocument(corrupt.identifier);
  passed('corrupt saved JSON starts a fresh quest');
  await mobile.browserContext().close();

  const blocked = await newPage({ width: 480, height: 320 });
  await blocked.evaluateOnNewDocument(() => {
    Storage.prototype.setItem = () => { throw new DOMException('Storage disabled', 'SecurityError'); };
  });
  await blocked.goto(url, { waitUntil: 'load' }); await ready(blocked);
  await blocked.keyboard.down('w');
  await blocked.waitForFunction(() => window.__nexoPilotQa().gameplay.position.z < 4.9, { timeout: 60000 });
  await blocked.keyboard.up('w');
  await blocked.waitForFunction(() => /fehlgeschlagen|nicht verfügbar/.test(document.getElementById('saveStatus').textContent), { timeout: 60000 });
  assert.ok((await snapshot(blocked)).gameplay.position.z < 5);
  passed('unavailable storage reports failure while gameplay continues');
  assert.deepEqual(report.errors, []);
  report.status = 'browser-regression-pass';
} catch (error) {
  report.status = 'browser-regression-fail';
  report.error = String(error);
  process.exitCode = 1;
} finally {
  if (browser) await browser.close();
  await new Promise(resolve => server.close(resolve));
  mkdirSync(resolve(root, 'build'), { recursive: true });
  writeFileSync(output, JSON.stringify(report, null, 2) + '\n');
  console.log(JSON.stringify(report, null, 2));
}
