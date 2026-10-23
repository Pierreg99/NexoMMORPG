// Real WebGL shader/render tests. Software rendering is not physical-device acceptance.
// CHROME_PATH=/usr/bin/chromium node tools/validate/graphics-browser-smoke.mjs [--full-effects] [--screenshots]
import assert from 'node:assert/strict';
import { createServer } from 'node:http';
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { resolve, extname, sep } from 'node:path';
import { fileURLToPath } from 'node:url';
import puppeteer from 'puppeteer-core';

const root = fileURLToPath(new URL('../../', import.meta.url));
const report = { status: 'running', hardwareAcceptance: 'unverified', checks: [], errors: [], externalRequests: [] };
const types = { '.html': 'text/html', '.css': 'text/css', '.js': 'text/javascript', '.mjs': 'text/javascript', '.json': 'application/json', '.glb': 'model/gltf-binary', '.jpg': 'image/jpeg' };
const server = createServer((request, response) => {
  try {
    const path = resolve(root, '.' + decodeURIComponent(new URL(request.url, 'http://localhost').pathname));
    if (!path.startsWith(resolve(root) + sep)) { response.writeHead(403).end(); return; }
    response.writeHead(200, { 'Content-Type': types[extname(path)] || 'application/octet-stream' }); response.end(readFileSync(path));
  } catch { response.writeHead(404).end(); }
});
let browser;
const passed = message => { report.checks.push(message); console.log('PASS ' + message); };
try {
  mkdirSync(resolve(root, 'build'), { recursive: true });
  await new Promise((resolve, reject) => { server.once('error', reject); server.listen(0, '127.0.0.1', resolve); });
  const origin = 'http://127.0.0.1:' + server.address().port;
  const args = ['--enable-unsafe-swiftshader', '--no-first-run', '--no-default-browser-check'];
  if (process.env.NEXO_CHROME_NO_SANDBOX === '1') args.push('--no-sandbox');
  browser = await puppeteer.launch({ executablePath: process.env.CHROME_PATH || '/usr/bin/google-chrome', headless: true, args, protocolTimeout: 180000 });
  async function pageAt(path, viewport = { width: 960, height: 640 }) {
    const page = await browser.newPage(); await page.setViewport(viewport);
    page.on('pageerror', error => report.errors.push(String(error)));
    page.on('console', message => { if (message.type() === 'error') report.errors.push(message.text()); });
    await page.setRequestInterception(true);
    page.on('request', request => {
      if (request.url().startsWith(origin + '/') || request.url().startsWith('data:')) request.continue();
      else { report.externalRequests.push(request.url()); request.abort(); }
    });
    await page.goto(origin + path, { waitUntil: 'load', timeout: 120000 }); return page;
  }
  async function ready(page) {
    await page.waitForFunction(() => { const qa = window.__nexoPilotQa?.(); return qa?.loaded === 'ready' && qa.graphics.texturesReady; }, { timeout: 120000 });
    await page.evaluate(() => new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(resolve))));
    return page.evaluate(() => window.__nexoPilotQa());
  }
  async function capture(page, name) {
    if (!process.argv.includes('--screenshots')) return;
    await page.evaluate(() => window.__nexoPilotQa?.freezeFrame());
    if (await page.evaluate(() => Boolean(window.__nexoPilotQa))) await page.waitForFunction(() => window.__nexoPilotQa().renderPaused, { timeout: 120000 });
    await page.screenshot({ path: resolve(root, 'build/' + name) });
    await page.evaluate(() => window.__nexoPilotQa?.resume());
  }
  const page = await pageAt('/client/index.html?qa=1');
  const initial = await ready(page); report.renderer = initial.gpu.renderer;
  assert.ok(initial.hero.surfaceMaterials > 0); assert.ok(initial.dragon.surfaceMaterials > 0);
  assert.deepEqual(initial.graphics.textureFailures, []); assert.equal(initial.graphics.lake, true);
  passed('local runtime, all environment maps and both model surface shaders render without external requests');
  await page.click('#visualOptions summary');
  for (const preset of ['daylight', 'rain', 'bluehour', 'golden']) {
    await page.select('#atmosphere', preset);
    await page.waitForFunction(value => window.__nexoPilotQa().graphics.atmosphere === value, {}, preset);
    await page.evaluate(() => new Promise(resolve => requestAnimationFrame(resolve)));
  }
  await page.select('#renderQuality', 'performance');
  await page.click('#reduceMotion');
  const reducedMotion = await page.$eval('#reduceMotion', element => element.checked);
  await page.reload({ waitUntil: 'load' });
  let state = await ready(page);
  assert.equal(state.graphics.quality, 'performance'); assert.equal(state.graphics.reducedMotion, reducedMotion);
  assert.equal(state.graphics.postProcessing, false); assert.equal(state.graphics.shadowsEnabled, false);
  passed('lighting presets and reduced motion work; quality settings persist after reload');
  await page.click('#visualOptions summary'); await page.click('#photoMode');
  assert.equal(await page.$eval('body', element => element.classList.contains('photo-mode')), true);
  await capture(page, 'auralis-photo.png'); await page.keyboard.press('Escape');
  assert.equal(await page.$eval('body', element => element.classList.contains('photo-mode')), false);
  passed('photo mode hides the HUD and Escape restores it');
  for (const [selector, id] of [['#hero', 'nexo-explorer-01'], ['#hero', 'nexus-scout-mini-pilot'], ['#dragon', 'pyrax'], ['#hero', 'nexus-scout-full-pilot']]) {
    await page.select(selector, id); await ready(page);
    state = await page.evaluate(() => window.__nexoPilotQa());
    const actor = selector === '#hero' ? state.hero : state.dragon;
    assert.equal(actor.assetId, id); assert.ok(actor.surfaceMaterials > 0); assert.equal(actor.fallback, false);
  }
  passed('UV-free legacy GLBs and both skinned pilots retain enhanced materials and animation after switching');
  // A compact real scene verifies HDR target allocation and shader execution without
  // repeatedly drawing the dense landscape on a software renderer.
  report.pipeline = await page.evaluate(async () => {
    const THREE = await import('./vendor/three/build/three.module.js');
    const { createRenderPipeline } = await import('./graphics/renderPipeline.mjs');
    const renderer = new THREE.WebGLRenderer({ preserveDrawingBuffer: true }); renderer.setSize(128, 96); renderer.setPixelRatio(1);
    renderer.outputColorSpace=THREE.SRGBColorSpace; renderer.toneMapping=THREE.ACESFilmicToneMapping;
    const scene=new THREE.Scene(); scene.background=new THREE.Color(.13,.18,.16);
    const camera=new THREE.PerspectiveCamera(45,128/96,.1,30); camera.position.set(2,1.8,3); camera.lookAt(0,.6,0);
    scene.add(new THREE.HemisphereLight(0xffffff,0x29251d,2));
    const light=new THREE.DirectionalLight(0xffdfb2,3);light.position.set(2,4,1);scene.add(light);
    const shape=new THREE.Mesh(new THREE.SphereGeometry(.6,24,16),new THREE.MeshStandardMaterial({color:0x538a78,roughness:.4}));shape.position.y=.6;scene.add(shape);
    const floor=new THREE.Mesh(new THREE.PlaneGeometry(10,10),new THREE.MeshStandardMaterial({color:0x77715c}));floor.rotation.x=-Math.PI/2;scene.add(floor);
    const pipeline=createRenderPipeline(renderer,scene,camera,{forceEffects:true}); pipeline.resize(128,96);
    const records=[];
    for(const quality of ['cinematic','balanced','performance','cinematic','performance','balanced']){
      pipeline.setQuality(quality);pipeline.render(.016);
      const gl=renderer.getContext(),pixels=new Uint8Array(128*96*4);gl.readPixels(0,0,128,96,gl.RGBA,gl.UNSIGNED_BYTE,pixels);
      let minimum=255,maximum=0;for(let i=0;i<pixels.length;i+=4){minimum=Math.min(minimum,pixels[i]);maximum=Math.max(maximum,pixels[i]);}
      records.push({quality,...pipeline.diagnostics(),textures:renderer.info.memory.textures,contrast:maximum-minimum,error:gl.getError()});
    }
    pipeline.dispose();shape.geometry.dispose();shape.material.dispose();floor.geometry.dispose();floor.material.dispose();renderer.dispose();
    return records;
  });
  for(const record of report.pipeline){assert.equal(record.error,0);assert.ok(record.contrast>20,'empty or uniform framebuffer');}
  assert.equal(report.pipeline[0].ambientOcclusion,true);assert.equal(report.pipeline[1].ambientOcclusion,false);
  assert.ok(report.pipeline[1].textures<report.pipeline[0].textures,'balanced must release SSAO targets');
  assert.equal(report.pipeline[2].postProcessing,false);assert.ok(report.pipeline[2].textures<report.pipeline[1].textures);
  assert.equal(report.pipeline[2].textures,0,'performance must release the SSAO noise texture too');
  assert.equal(report.pipeline[4].textures,0,'repeated cinematic switches must not leak textures');
  assert.equal(report.pipeline[5].bloom,true);
  passed('HDR/SSAO/bloom render non-empty framebuffers; lower profiles release targets and effects can be recreated');
  await page.close();

  if (process.argv.includes('--full-effects')) {
    const full = await pageAt('/client/play-glb.html?qa=1&effects=full&quality=cinematic', { width: 640, height: 400 });
    state = await ready(full); report.fullEffects = state.graphics;
    assert.equal(state.graphics.simplifiedRenderer, false); assert.equal(state.graphics.postProcessing, true);
    assert.equal(state.graphics.ambientOcclusion, true); assert.equal(state.graphics.bloom, true); assert.equal(state.graphics.shadowsEnabled, true);
    await full.keyboard.press('h'); await capture(full, 'auralis-full-effects.png');
    await full.keyboard.press('Escape'); await full.click('#visualOptions summary');
    await full.evaluate(()=>{const input=document.getElementById('reduceMotion');input.checked=false;input.dispatchEvent(new Event('change'));});
    await full.select('#atmosphere', 'rain');
    await full.evaluate(() => new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(resolve))));
    assert.equal((await full.evaluate(() => window.__nexoPilotQa())).graphics.rain, true);
    await full.select('#renderQuality', 'performance');
    state = await full.evaluate(() => window.__nexoPilotQa());
    assert.equal(state.graphics.postProcessing, false); assert.equal(state.graphics.rain, false);
    await full.select('#renderQuality', 'balanced');
    state = await ready(full); assert.equal(state.graphics.bloom, true); assert.equal(state.graphics.ambientOcclusion, false);
    passed('full HDR, SSAO, bloom, shadows, lake and rain shaders execute; switching releases and recreates effects');
    await full.close();
  }

  const viewer = await pageAt('/client/models-viewer.html?model=neralyth');
  const catalog = [...JSON.parse(readFileSync(resolve(root, 'assets/models/catalog.json'))).assets, ...JSON.parse(readFileSync(resolve(root, 'data/character-pilot-models.json'))).assets];
  for (const { id } of catalog) {
    await viewer.select('#modelSelect', id);
    await viewer.waitForFunction(value => document.body.dataset.loaded === value, { timeout: 30000 }, id);
    await viewer.evaluate(() => new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(resolve))));
  }
  passed('all 42 catalog and pilot models load and render sequentially in the material studio');
  if (process.argv.includes('--screenshots')) await viewer.screenshot({ path: resolve(root, 'build/material-studio.png') });
  await viewer.close();
  assert.deepEqual(report.externalRequests, []); assert.deepEqual(report.errors, []);
  report.status = 'graphics-browser-pass';
} catch (error) { report.status = 'graphics-browser-fail'; report.error = String(error); process.exitCode = 1; }
finally {
  await browser?.close(); await new Promise(resolve => server.close(resolve));
  writeFileSync(resolve(root, 'build/graphics-browser-report.json'), JSON.stringify(report, null, 2) + '\n');
  console.log(JSON.stringify(report, null, 2));
}
