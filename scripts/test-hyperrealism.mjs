import { test } from 'node:test';
import assert from 'node:assert/strict';
import { existsSync, readFileSync, statSync } from 'node:fs';
import { resolve } from 'node:path';
import {
  COLOR_GRADE_PRESETS,
  HYPERREAL_QUALITY_TIERS,
  HYPERREAL_SCHEMA_VERSION,
  HYPERREAL_STORAGE_KEY,
  PBR_MATERIAL_CLASSES,
  QUALITY_TIER_ORDER,
  WEATHER_OPTICS,
  computeAutoExposure,
  computePbrSurfaceProfile,
  computeRayleighMieSky,
  createDefaultHyperrealismSettings,
  deserializeHyperrealismSettings,
  resolveColorGradePreset,
  resolveHyperrealTier,
  serializeHyperrealismSettings,
  validateHyperrealismSettings
} from '../client/logic/hyperrealism.mjs';
import { GRAPHICS_PROFILES, graphicsProfile } from '../client/graphics/graphicsProfiles.mjs';

test('hyperreal 4th Ultra tier integrates cleanly while preserving all existing graphics profiles', () => {
  assert.deepEqual(QUALITY_TIER_ORDER, ['hyperreal', 'cinematic', 'balanced', 'performance']);
  for (const id of QUALITY_TIER_ORDER) {
    assert.ok(Object.hasOwn(GRAPHICS_PROFILES, id), 'Missing GRAPHICS_PROFILES.' + id);
    assert.ok(Object.hasOwn(HYPERREAL_QUALITY_TIERS, id), 'Missing HYPERREAL_QUALITY_TIERS.' + id);
    assert.equal(graphicsProfile(id), id);
  }
  const [ultra, high, med, low] = QUALITY_TIER_ORDER.map(id => GRAPHICS_PROFILES[id]);
  for (const key of ['pixelRatio', 'shadowSize', 'grass', 'trees', 'detail', 'particles']) {
    assert.ok(ultra[key] > high[key] && high[key] > med[key] && med[key] > low[key], key + ' must strictly descend');
  }
  const ultraTier = HYPERREAL_QUALITY_TIERS.hyperreal;
  assert.equal(ultraTier.toneMapping, 'ACESFilmic');
  assert.equal(ultraTier.shadowMapSize, 4096);
  assert.equal(ultraTier.maxAnisotropy, 16);
  assert.equal(ultraTier.exposureAdaptation, true);
  assert.equal(resolveHyperrealTier('__proto__').id, 'balanced');
  assert.equal(resolveColorGradePreset('constructor').id, 'auralis_filmic');
});

test('computeRayleighMieSky returns physically valid calibrated optics across dawn, day, dusk, night & weather', () => {
  const hexRe = /^#[0-9a-f]{6}$/;
  const elevations = [-0.45, -0.05, 0.06, 0.42, 1.25];
  const weathers = Object.keys(WEATHER_OPTICS);

  for (const elev of elevations) {
    for (const weather of weathers) {
      const sky = computeRayleighMieSky(elev, 4, weather);
      for (const hexKey of ['zenithColor', 'horizonColor', 'sunHaloColor', 'groundColor']) {
        assert.match(sky[hexKey], hexRe, hexKey + ' invalid for elev=' + elev + ' weather=' + weather);
      }
      for (const numKey of [
        'airmass', 'rayleighWeight', 'mieWeight', 'mieDirectionalG',
        'sunDiscIntensity', 'starVisibility', 'auroraVisibility', 'cloudCover', 'aerialExtinction'
      ]) {
        assert.ok(Number.isFinite(sky[numKey]), numKey + ' not finite');
      }
      for (const rgbKey of ['zenithRgb', 'horizonRgb', 'sunHaloRgb', 'groundRgb']) {
        assert.equal(sky[rgbKey].length, 3);
        for (const c of sky[rgbKey]) assert.ok(Number.isFinite(c) && c >= 0 && c <= 1);
      }
    }
  }

  const noonClear = computeRayleighMieSky(1.1, 3, 'clear');
  const nightClear = computeRayleighMieSky(-0.4, 3, 'clear');
  assert.ok(noonClear.sunDiscIntensity > 0.7, 'Noon clear should have strong sun disc');
  assert.equal(noonClear.starVisibility, 0, 'Noon clear should not show stars');
  assert.ok(nightClear.starVisibility > 0.5, 'Night clear should show stars');
  assert.ok(nightClear.auroraVisibility > 0.3, 'Night clear should allow aurora');

  // Extreme/NaN inputs remain finite and clamped
  const weird = computeRayleighMieSky(Number.NaN, Number.POSITIVE_INFINITY, '__proto__');
  assert.match(weird.zenithColor, hexRe);
  assert.ok(Number.isFinite(weird.aerialExtinction));
});

test('computeAutoExposure converges smoothly, clamps bounds, and stays NaN/zero-safe', () => {
  const opts = { minExposure: 0.7, maxExposure: 1.5, keyValue: 0.42 };
  // Bright scene lowers exposure smoothly
  let exp = 1.3;
  for (let i = 0; i < 30; i++) exp = computeAutoExposure(0.9, exp, 0.1, opts);
  assert.ok(exp < 0.85 && exp >= opts.minExposure, 'Bright scene should adapt exposure down, got ' + exp);

  // Dark scene raises exposure smoothly
  exp = 0.8;
  for (let i = 0; i < 60; i++) exp = computeAutoExposure(0.12, exp, 0.1, opts);
  assert.ok(exp > 1.35 && exp <= opts.maxExposure, 'Dark scene should adapt exposure up, got ' + exp);

  // NaN / zero / negative inputs never produce NaN or out-of-range values
  for (const [lum, cur, dt] of [
    [NaN, NaN, NaN],
    [0, 1.0, 0.016],
    [-5, -2, -1],
    [Infinity, 100, 10]
  ]) {
    const out = computeAutoExposure(lum, cur, dt, opts);
    assert.ok(Number.isFinite(out) && out >= opts.minExposure && out <= opts.maxExposure, 'Unsafe output: ' + out);
  }
});

test('computePbrSurfaceProfile covers all 12 material classes and every referenced texture exists on disk', () => {
  assert.equal(PBR_MATERIAL_CLASSES.length, 12);
  let verifiedTextures = 0;
  for (const cls of PBR_MATERIAL_CLASSES) {
    const ultra = computePbrSurfaceProfile(cls, 'hyperreal');
    const perf = computePbrSurfaceProfile(cls, 'performance');
    assert.equal(ultra.materialClass, cls);
    assert.equal(ultra.anisotropy, 16);
    assert.equal(perf.anisotropy, 1);
    assert.ok(ultra.envMapIntensity > perf.envMapIntensity, cls + ' envMapIntensity should scale with tier');
    for (const key of ['roughness', 'metalness', 'clearcoat', 'sheen', 'ior', 'normalScale']) {
      assert.ok(Number.isFinite(ultra[key]), cls + '.' + key);
    }
    for (const [slot, texPath] of Object.entries(ultra.textures)) {
      if (!texPath) continue;
      const abs = resolve(texPath);
      assert.ok(existsSync(abs), 'Missing texture file for ' + cls + '.' + slot + ': ' + texPath);
      assert.ok(statSync(abs).size > 1000, 'Texture file unexpectedly small: ' + texPath);
      verifiedTextures++;
    }
  }
  assert.ok(verifiedTextures >= 20, 'Expected at least 20 verified physical/auralis texture references, got ' + verifiedTextures);
});

test('validateHyperrealismSettings and nexo.hyperrealism.v1 persistence clamp fail-closed and roundtrip', () => {
  assert.equal(HYPERREAL_STORAGE_KEY, 'nexo.hyperrealism.v1');
  assert.equal(HYPERREAL_SCHEMA_VERSION, 1);

  const defaults = createDefaultHyperrealismSettings('hyperreal');
  const serialized = serializeHyperrealismSettings({
    ...defaults,
    colorGrade: 'golden_hour',
    exposure: 1.22,
    bloomStrength: 0.34,
    godRaysIntensity: 0.8
  });
  const loaded = deserializeHyperrealismSettings(serialized);
  assert.equal(loaded.ok, true);
  assert.equal(loaded.settings.quality, 'hyperreal');
  assert.equal(loaded.settings.colorGrade, 'golden_hour');
  assert.equal(loaded.settings.exposure, 1.22);
  assert.equal(loaded.settings.bloomStrength, 0.34);

  // Out-of-range & prototype-pollution inputs fail-closed cleanly
  const clamped = validateHyperrealismSettings({
    quality: '__proto__',
    colorGrade: 'constructor',
    exposure: 999,
    bloomStrength: -5,
    godRaysIntensity: 42,
    autoExposure: 'yes'
  }, 'balanced');
  assert.equal(clamped.quality, 'balanced');
  assert.equal(clamped.colorGrade, 'auralis_filmic');
  assert.equal(clamped.exposure, 1.75);
  assert.equal(clamped.bloomStrength, 0);
  assert.equal(clamped.godRaysIntensity, 1.2);

  for (const bad of ['', '{broken', '[]', JSON.stringify({ schemaVersion: 99 }), 'x'.repeat(20000)]) {
    const res = deserializeHyperrealismSettings(bad);
    assert.equal(res.ok, false);
    assert.equal(res.settings.schemaVersion, 1);
  }
});

test('static safety & wiring audit: zero innerHTML/emojis in hyperrealism modules, play-glb & models-viewer wired', () => {
  const emojiRe = /\p{Extended_Pictographic}/u;
  for (const rel of [
    'client/logic/hyperrealism.mjs',
    'client/graphics/hyperreal-sky-water.mjs',
    'client/graphics/hyperreal-pbr.mjs',
    'client/presentation/hyperreal-hud.mjs'
  ]) {
    const src = readFileSync(rel, 'utf8');
    assert.ok(!/\binnerHTML\b|\bouterHTML\b|\beval\s*\(/.test(src), 'Unsafe DOM/eval in ' + rel);
    assert.ok(!emojiRe.test(src), 'Emoji found in ' + rel);
    assert.ok(!/\bTODO\b|\bFIXME\b/.test(src), 'TODO/FIXME found in ' + rel);
  }

  const playHtml = readFileSync('client/play-glb.html', 'utf8');
  assert.match(playHtml, /hyperreal-hud\.css/);
  assert.match(playHtml, /value="hyperreal"/);
  assert.match(playHtml, /createHyperrealSkyWater/);
  assert.match(playHtml, /createHyperrealEnvironmentIbl/);
  assert.match(playHtml, /createHyperrealHud/);

  const viewerHtml = readFileSync('client/models-viewer.html', 'utf8');
  assert.match(viewerHtml, /value="hyperreal"/);
  assert.match(viewerHtml, /hyperrealStudio/);
  assert.match(viewerHtml, /createHyperrealEnvironmentIbl/);
  assert.match(viewerHtml, /enhanceSceneMaterialsForHyperrealism/);

  const buildScript = readFileSync('scripts/build-web.mjs', 'utf8');
  assert.match(buildScript, /hyperreal-hud\.css/);
  assert.equal(Object.keys(COLOR_GRADE_PRESETS).length, 4);
});
