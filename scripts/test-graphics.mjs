import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync, readdirSync, statSync } from 'node:fs';
import { createHash } from 'node:crypto';
import { resolve, dirname } from 'node:path';
import { GRAPHICS_PROFILES, graphicsProfile } from '../client/graphics/graphicsProfiles.mjs';
import { ATMOSPHERES, atmospherePreset } from '../client/graphics/atmospherePresets.mjs';
import { readGraphicsSettings } from '../client/graphics/graphicsSettings.mjs';

test('quality budgets decrease towards mobile; invalid preferences cannot select inherited properties', () => {
  const [high, medium, low] = ['cinematic', 'balanced', 'performance'].map(name => GRAPHICS_PROFILES[name]);
  for (const key of ['pixelRatio', 'shadowSize', 'grass', 'trees', 'detail', 'particles']) {
    assert.ok(high[key] > medium[key] && medium[key] > low[key], key);
  }
  assert.equal(low.shadows, false); assert.equal(low.ao, false); assert.equal(low.bloom, false);
  for (const invalid of ['constructor', '__proto__', 'unknown', null, undefined]) {
    assert.equal(graphicsProfile(invalid), 'balanced'); assert.equal(atmospherePreset(invalid), 'golden');
  }
  for (const preset of Object.values(ATMOSPHERES)) {
    for (const key of ['elevation', 'azimuth', 'skyElevation', 'intensity', 'ambient', 'density', 'exposure', 'wetness']) assert.ok(Number.isFinite(preset[key]), key);
    assert.ok(preset.wetness >= 0 && preset.wetness <= 1);
  }
});

test('corrupt and partial graphics preferences retain safe device defaults independently of gameplay saves', () => {
  const defaults = { quality: 'performance', atmosphere: 'daylight', reducedMotion: true };
  for (const raw of [null, '{bad', 'null', '[]', '{}']) assert.deepEqual(readGraphicsSettings(raw, defaults), defaults);
  assert.deepEqual(readGraphicsSettings('{"quality":"cinematic","reducedMotion":false}', defaults), { ...defaults, quality: 'cinematic', reducedMotion: false });
  assert.deepEqual(readGraphicsSettings('{"quality":"__proto__","atmosphere":"constructor","reducedMotion":"false"}', defaults), { quality: 'balanced', atmosphere: 'golden', reducedMotion: true });
});

function verifyManifest(directory) {
  const manifest = JSON.parse(readFileSync(resolve(directory, 'manifest.json')));
  for (const [name, expected] of Object.entries(manifest.files)) {
    assert.equal(createHash('sha256').update(readFileSync(resolve(directory, name))).digest('hex'), expected, name);
  }
  return manifest;
}
test('eleven photographic texture originals match the licensed integrity manifest', () => {
  const directory = 'assets/textures/auralis', manifest = verifyManifest(directory);
  assert.equal(manifest.license, 'CC0-1.0'); assert.equal(Object.keys(manifest.files).length, 11);
  for (const name of readdirSync(directory).filter(name => name.endsWith('.jpg'))) {
    assert.ok(manifest.files[name], name); const data = readFileSync(resolve(directory, name));
    assert.equal(data.readUInt16BE(0), 0xffd8, name); assert.ok(data.length > 10000, name);
  }
});

test('pinned local Three.js dependencies have intact MIT sources and resolve without a CDN', () => {
  const directory = 'client/vendor/three', manifest = verifyManifest(directory);
  assert.equal(manifest.version, '0.169.0'); assert.equal(manifest.license, 'MIT');
  assert.match(readFileSync(resolve(directory, 'LICENSE'), 'utf8'), /MIT License/);
  for (const name of Object.keys(manifest.files).filter(name => name.endsWith('.js'))) {
    const source = readFileSync(resolve(directory, name), 'utf8');
    for (const [, specifier] of source.matchAll(/(?:from\s*|import\s*)['"]([^'"]+)['"]/g)) {
      if (specifier.startsWith('.')) assert.ok(statSync(resolve(directory, dirname(name), specifier)).isFile(), name + ' -> ' + specifier);
    }
  }
  for (const path of ['client/play-glb.html', 'client/models-viewer.html']) {
    const html = readFileSync(path, 'utf8'), imports = JSON.parse(html.match(/<script type="importmap">([\s\S]*?)<\/script>/)[1]).imports;
    assert.equal(imports.three, './vendor/three/build/three.module.js');
    assert.equal(imports['three/addons/'], './vendor/three/examples/jsm/');
  }
});
