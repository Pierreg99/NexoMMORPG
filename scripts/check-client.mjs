import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { Script } from 'node:vm';
const html = readFileSync('client/index.html', 'utf8');
const scripts = [...html.matchAll(/<script(?:\s[^>]*)?>([\s\S]*?)<\/script>/g)];
assert.equal(scripts.length, 1);
new Script(scripts[0][1], {filename: 'client/index.html:inline.js'});
for (const feature of [/getContext\('webgl2'/, /requestAnimationFrame\(animate\)/, /data-key="KeyW"/, /id="skins"/, /aria-pressed/, /function avatar\(/, /function landmark\(/]) assert.match(html, feature);
const catalog = JSON.parse(readFileSync('data/character-skins.json', 'utf8'));
assert.equal(catalog.cosmeticOnly, true);
assert.equal(catalog.skins.length, 4);
const ids = new Set();
for (const skin of catalog.skins) {
  assert.ok(!ids.has(skin.id)); ids.add(skin.id);
  assert.ok(scripts[0][1].includes("id:'" + skin.id + "'"), 'Missing runtime skin ' + skin.id);
  for (const color of Object.values(skin.colors)) assert.match(color, /^#[0-9a-fA-F]{6}$/);
}
const board = readFileSync('assets/characters/skin-concepts.svg', 'utf8');
assert.match(board, /^<svg\s/);
for (const skin of catalog.skins) assert.ok(board.includes(skin.name.toUpperCase()));
console.log('Static JS syntax, skin catalog and concept board: OK (not a GPU/browser test)');
