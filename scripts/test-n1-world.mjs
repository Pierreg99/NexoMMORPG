import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

import {
  buildRegionGraph,
  createWorldState,
  updatePlayerPose,
  findNearbyPortal,
  travelThroughPortal,
  discoverNearbyShrines,
  unlockShrine,
  fastTravelToShrine,
  setWaypoint,
  clearWaypoint,
  projectMinimapMarkers,
  serializeWorldState,
  restoreWorldState
} from '../client/logic/world-expansion.mjs';

import {
  WEATHER_PRESETS,
  WEATHER_IDS,
  isValidWeather,
  getDayPhase,
  formatTimeOfDay,
  computeAtmosphereLighting,
  createAtmosphereState,
  stepAtmosphere,
  setTimeOfDay,
  setWeather,
  setAtmospherePaused
} from '../client/logic/atmosphere-cycle.mjs';

const root = fileURLToPath(new URL('../', import.meta.url));
const regionsData = JSON.parse(readFileSync(resolve(root, 'data/world-regions.json'), 'utf8'));

test('buildRegionGraph loads all 8 real regions with bidirectional portals, shrines, and POI markers', () => {
  const graph = buildRegionGraph(regionsData);
  assert.equal(graph.regions.length, 8);
  assert.equal(graph.regionById.size, 8);

  for (const region of graph.regions) {
    assert.ok(region.shrines.length >= 1, region.id + ' must have at least 1 shrine');
    assert.ok(region.portals.length >= 1, region.id + ' must have at least 1 portal');

    const kinds = new Set(region.markers.map(m => m.kind));
    for (const required of ['portal', 'shrine', 'npc', 'boss', 'resource']) {
      assert.ok(kinds.has(required), region.id + ' missing marker kind ' + required);
    }

    // Verify every portal has a valid bidirectional return portal
    for (const portal of region.portals) {
      const reverseId = 'portal:' + portal.toRegionId + '-to-' + portal.fromRegionId;
      assert.ok(graph.portalById.has(reverseId), 'Missing reverse portal ' + reverseId);
      assert.ok(Number.isFinite(portal.targetSpawn.x) && Number.isFinite(portal.targetSpawn.z));
    }
  }
});

test('createWorldState initializes active region, start shrine, and rejects unknown startRegionId', () => {
  const state = createWorldState(regionsData, { startRegionId: 'auralis' });
  assert.equal(state.activeRegionId, 'auralis');
  assert.deepEqual(state.discoveredRegions, ['auralis']);
  assert.equal(state.unlockedShrines.length, 1);
  assert.equal(state.waypoint, null);

  assert.throws(
    () => createWorldState(regionsData, { startRegionId: 'nonexistent-region' }),
    RangeError
  );
});

test('portal proximity detection and cross-region travel update discovery and reject invalid portals fail-closed', () => {
  let state = createWorldState(regionsData, { startRegionId: 'auralis' });
  const auralis = state.graph.regionById.get('auralis');
  const targetPortal = auralis.portals.find(p => p.toRegionId === 'frostspire');
  assert.ok(targetPortal, 'Expected portal from auralis to frostspire');

  // Far from portal
  assert.equal(findNearbyPortal(state, 3.0), null);

  // Move right next to portal
  state = updatePlayerPose(state, { x: targetPortal.x - 1.0, z: targetPortal.z });
  const near = findNearbyPortal(state, 3.0);
  assert.ok(near);
  assert.equal(near.id, targetPortal.id);
  assert.ok(near.distance <= 1.01);

  // Reject wrong-region and unknown portals fail-closed
  const wrongRegionPortal = state.graph.regionById.get('frostspire').portals[0];
  const badWrong = travelThroughPortal(state, wrongRegionPortal.id);
  assert.equal(badWrong.ok, false);
  assert.equal(badWrong.reason, 'portal-not-in-active-region');
  assert.equal(badWrong.state.activeRegionId, 'auralis');

  const badUnknown = travelThroughPortal(state, 'portal:fake');
  assert.equal(badUnknown.ok, false);
  assert.equal(badUnknown.reason, 'unknown-portal');

  // Valid cross-region travel
  const traveled = travelThroughPortal(state, targetPortal.id);
  assert.equal(traveled.ok, true);
  assert.equal(traveled.fromRegionId, 'auralis');
  assert.equal(traveled.toRegionId, 'frostspire');
  assert.equal(traveled.newlyDiscovered, true);
  assert.equal(traveled.state.activeRegionId, 'frostspire');
  assert.deepEqual(traveled.state.position, targetPortal.targetSpawn);
  assert.ok(traveled.state.discoveredRegions.includes('frostspire'));
});

test('shrine discovery and fast travel reject locked shrines fail-closed and succeed once unlocked', () => {
  let state = createWorldState(regionsData, { startRegionId: 'auralis' });
  const frostShrine = state.graph.regionById.get('frostspire').shrines[0];
  assert.ok(frostShrine);

  // Reject locked shrine fail-closed
  const denied = fastTravelToShrine(state, frostShrine.id);
  assert.equal(denied.ok, false);
  assert.equal(denied.reason, 'shrine-locked');
  assert.equal(denied.state.activeRegionId, 'auralis');

  // Reject unknown shrine fail-closed
  const unknown = fastTravelToShrine(state, 'shrine:does-not-exist');
  assert.equal(unknown.ok, false);
  assert.equal(unknown.reason, 'unknown-shrine');

  // Travel to frostspire and walk near its shrine to discover it
  const toFrost = state.graph.regionById.get('auralis').portals.find(p => p.toRegionId === 'frostspire');
  state = travelThroughPortal(state, toFrost.id).state;
  state = updatePlayerPose(state, { x: frostShrine.x + 1.5, z: frostShrine.z });
  const discovered = discoverNearbyShrines(state, 4.0);
  assert.equal(discovered.newlyUnlocked.length, 1);
  assert.equal(discovered.newlyUnlocked[0].id, frostShrine.id);
  state = discovered.state;

  // Fast travel back to Auralis primary shrine, then back to newly unlocked Frostspire shrine
  const auralisShrine = state.graph.regionById.get('auralis').shrines[0];
  const backHome = fastTravelToShrine(state, auralisShrine.id);
  assert.equal(backHome.ok, true);
  assert.equal(backHome.state.activeRegionId, 'auralis');

  const toFrostAgain = fastTravelToShrine(backHome.state, frostShrine.id);
  assert.equal(toFrostAgain.ok, true);
  assert.equal(toFrostAgain.state.activeRegionId, 'frostspire');
  assert.deepEqual(toFrostAgain.state.position, { x: frostShrine.x, z: frostShrine.z });

  // Explicit unlockShrine helper idempotency
  const reUnlock = unlockShrine(toFrostAgain.state, frostShrine.id);
  assert.equal(reUnlock.ok, true);
  assert.equal(reUnlock.newlyUnlocked, false);
});

test('waypoint set/clear and projectMinimapMarkers clamping and bearing math', () => {
  let state = createWorldState(regionsData, { startRegionId: 'auralis', startPosition: { x: 0, z: 0 } });

  // Reject invalid waypoint region or non-finite coords
  assert.throws(() => setWaypoint(state, { regionId: 'invalid', x: 0, z: 0 }), RangeError);
  assert.throws(() => setWaypoint(state, { regionId: 'auralis', x: Number.NaN, z: 0 }), RangeError);

  // Set waypoint due North (-Z) beyond minimap range to verify clamping & bearing = 0
  state = setWaypoint(state, { regionId: 'auralis', x: 0, z: -40, label: 'Nord-Gipfel' });
  let markers = projectMinimapMarkers(state, { range: 20, size: 160 });
  const wpNorth = markers.find(m => m.kind === 'waypoint');
  assert.ok(wpNorth);
  assert.equal(wpNorth.clamped, true);
  assert.equal(wpNorth.u, 0);
  assert.equal(wpNorth.v, -1);
  assert.equal(wpNorth.distance, 40);
  assert.equal(wpNorth.bearing, 0);

  // Set waypoint due East (+X) inside range to verify unclamped & bearing = +PI/2
  state = setWaypoint(state, { regionId: 'auralis', x: 10, z: 0, label: 'Ost-Spitze' });
  markers = projectMinimapMarkers(state, { range: 20, size: 160 });
  const wpEast = markers.find(m => m.kind === 'waypoint');
  assert.ok(wpEast);
  assert.equal(wpEast.clamped, false);
  assert.equal(wpEast.u, 0.5);
  assert.equal(wpEast.v, 0);
  assert.ok(Math.abs(wpEast.bearing - Math.PI / 2) < 1e-3);

  // Clear waypoint removes it from projected markers
  state = clearWaypoint(state);
  assert.equal(state.waypoint, null);
  markers = projectMinimapMarkers(state, { range: 20, size: 160 });
  assert.equal(markers.find(m => m.kind === 'waypoint'), undefined);
});

test('world state serialization and safe restoration ignore corrupt payloads', () => {
  let state = createWorldState(regionsData, { startRegionId: 'auralis' });
  const emberShrine = state.graph.regionById.get('emberforge').shrines[0];
  state = unlockShrine(state, emberShrine.id).state;
  state = setWaypoint(state, { regionId: 'emberforge', x: 4, z: -6, label: 'Ash Gate' });

  const raw = serializeWorldState(state);
  const restored = restoreWorldState(raw, regionsData, { startRegionId: 'auralis' });
  assert.ok(restored.discoveredRegions.includes('emberforge'));
  assert.ok(restored.unlockedShrines.includes(emberShrine.id));
  assert.deepEqual(restored.waypoint, { regionId: 'emberforge', x: 4, z: -6, label: 'Ash Gate' });

  const fromCorrupt = restoreWorldState('{not-valid-json', regionsData, { startRegionId: 'auralis' });
  assert.equal(fromCorrupt.activeRegionId, 'auralis');
  assert.equal(fromCorrupt.waypoint, null);
});

test('24h day/night phases, smooth lighting interpolation, stepping, and fail-closed weather validation', () => {
  assert.equal(getDayPhase(6.0), 'dawn');
  assert.equal(getDayPhase(12.0), 'day');
  assert.equal(getDayPhase(18.5), 'dusk');
  assert.equal(getDayPhase(23.0), 'night');
  assert.equal(getDayPhase(2.5), 'night');
  assert.equal(formatTimeOfDay(5.5), '05:30');
  assert.equal(formatTimeOfDay(23.75), '23:45');

  let atmo = createAtmosphereState({ timeOfDayHours: 10.0, weather: 'clear', timeScale: 1.0 });
  assert.equal(atmo.phase, 'day');
  assert.equal(atmo.formattedTime, '10:00');
  assert.equal(atmo.lighting.starOpacity, 0);
  assert.match(atmo.lighting.sunColorHex, /^#[0-9a-f]{6}$/);
  assert.match(atmo.lighting.fogColorHex, /^#[0-9a-f]{6}$/);
  assert.match(atmo.lighting.skyTopHex, /^#[0-9a-f]{6}$/);

  // Step forward 180 seconds at timeScale 1.0 -> +3 hours -> 13:00
  atmo = stepAtmosphere(atmo, 180);
  assert.equal(atmo.formattedTime, '13:00');
  assert.equal(atmo.phase, 'day');

  // Pause freezes time
  atmo = setAtmospherePaused(atmo, true);
  const frozen = stepAtmosphere(atmo, 600);
  assert.equal(frozen.formattedTime, '13:00');

  // Set night time -> stars become visible and sun intensity drops
  atmo = setTimeOfDay(atmo, 23.0);
  assert.equal(atmo.phase, 'night');
  assert.ok(atmo.lighting.starOpacity > 0.7);
  assert.ok(atmo.lighting.sunIntensity < 0.6);

  // All 5 weather presets validate and modify lighting cleanly
  assert.deepEqual([...WEATHER_IDS].sort(), ['aurora', 'clear', 'mist', 'rain', 'storm']);
  const clearFog = computeAtmosphereLighting(12.0, 'clear').fogDensity;
  for (const weather of WEATHER_IDS) {
    assert.equal(isValidWeather(weather), true);
    const updated = setWeather(atmo, weather);
    assert.equal(updated.weather, weather);
    assert.equal(updated.lighting.particleHint, WEATHER_PRESETS[weather].particleHint);
  }
  assert.ok(computeAtmosphereLighting(12.0, 'storm').fogDensity > clearFog * 2);

  // Fail-closed rejection for unknown weather presets
  for (const invalid of ['blizzard', '', '__proto__', 'constructor', null, undefined, 42]) {
    assert.equal(isValidWeather(invalid), false);
    assert.throws(() => setWeather(atmo, invalid), RangeError);
    assert.throws(() => createAtmosphereState({ weather: invalid }), RangeError);
  }
});

test('play-glb.html and world-hud.mjs wire N1 controls safely without innerHTML', () => {
  const playHtml = readFileSync(resolve(root, 'client/play-glb.html'), 'utf8');
  for (const token of [
    './styles/world-hud.css',
    './logic/world-expansion.mjs',
    './logic/atmosphere-cycle.mjs',
    './graphics/atmosphere-sync.mjs',
    './presentation/world-hud.mjs',
    '../data/world-regions.json',
    'KeyM',
    'initN1World',
    'handlePortalTravel',
    'handleFastTravel'
  ]) {
    assert.ok(playHtml.includes(token), 'play-glb.html missing ' + token);
  }

  const hudSrc = readFileSync(resolve(root, 'client/presentation/world-hud.mjs'), 'utf8');
  assert.equal(/innerHTML|outerHTML|insertAdjacentHTML/.test(hudSrc), false, 'world-hud.mjs must not use innerHTML');
  assert.ok(hudSrc.includes('n1MinimapCanvas'));
  assert.ok(hudSrc.includes('n1WorldMapOverlay'));
  assert.ok(hudSrc.includes('n1AtmospherePill'));
  assert.ok(hudSrc.includes('n1PortalPrompt'));
});
