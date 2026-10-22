import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { runInNewContext } from 'node:vm';
import { test } from 'node:test';

const source = readFileSync('client/index.html', 'utf8').match(/<script>([\s\S]*?)<\/script>/)[1];
function boot({ available = true } = {}) {
  const handlers = new Map();
  function element() {
    return { children: [], style: {}, dataset: {}, attributes: {}, clientWidth: 800, clientHeight: 600,
      appendChild(child) { this.children.push(child); },
      setAttribute(key, value) { this.attributes[key] = value; },
      addEventListener(type, fn) { handlers.set(this.tag + ':' + type, fn); },
      setPointerCapture() {} };
  }
  const ids = Object.fromEntries(['world', 'error', 'fps', 'skins'].map(id => [id, Object.assign(element(), { tag: id })]));
  const gl = new Proxy({}, { get(_, key) {
    if (key === 'getShaderParameter' || key === 'getProgramParameter') return () => true;
    if (key.startsWith('create')) return () => ({});
    if (key === 'getAttribLocation') return () => 0;
    return () => {};
  } });
  ids.world.getContext = () => available ? gl : null;
  let nextFrame;
  const document = { body: { contains: () => true }, getElementById: id => ids[id],
    createElement: () => Object.assign(element(), { tag: 'button' + ids.skins.children.length }),
    createTextNode: text => ({ text }), querySelectorAll: () => [],
    addEventListener: (type, fn) => handlers.set('document:' + type, fn) };
  const window = { devicePixelRatio: 1, addEventListener: (type, fn) => handlers.set('window:' + type, fn) };
  runInNewContext(source, { document, window, requestAnimationFrame: fn => { nextFrame = fn; } });
  return { ids, handlers, frame(now) { assert.ok(nextFrame); nextFrame(now); } };
}

test('WebGL unavailable shows an actionable error without starting the scene', () => {
  const { ids } = boot({ available: false });
  assert.equal(ids.error.style.display, 'block');
  assert.match(ids.error.textContent, /WebGL 2/);
  assert.equal(ids.skins.children.length, 0);
});

test('scene renders frames, resizes and switches exclusive cosmetic skins', () => {
  const { ids, handlers, frame } = boot();
  assert.equal(ids.skins.children.length, 4);
  frame(16);
  assert.equal(ids.world.width, 800);
  assert.equal(ids.world.height, 600);
  ids.world.clientWidth = 360;
  ids.world.clientHeight = 780;
  handlers.get('button2:click')();
  assert.deepEqual(ids.skins.children.map(b => b.attributes['aria-pressed']), ['false', 'false', 'true', 'false']);
  handlers.get('document:keydown')({ code: 'KeyW', preventDefault() {} });
  for (let now = 32; now < 1100; now += 16) frame(now);
  handlers.get('window:blur')();
  frame(1200);
  assert.equal(ids.world.width, 360);
  assert.equal(ids.world.height, 780);
  assert.match(ids.fps.textContent, /FPS/);
});
