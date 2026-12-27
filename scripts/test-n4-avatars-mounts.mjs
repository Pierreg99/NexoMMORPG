import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import {
  AVATAR_MOUNT_SCHEMA_VERSION,
  validateGlbPath,
  buildAvatarCatalog,
  createAvatarMountState,
  createLocalWorldFeed,
  selectAvatar,
  selectSkin,
  summonMount,
  dismount,
  toggleMount,
  setMountFlight,
  summonCompanion,
  dismissCompanion,
  getMovementModifiers,
  pushFloatingText,
  stepWorldFeed,
  serializeAvatarMountState,
  restoreAvatarMountState
} from '../client/logic/avatar-mounts.mjs';
import * as logicBarrel from '../client/logic/index.mjs';

const skinsData = JSON.parse(readFileSync('data/character-skins.json', 'utf8'));
const pilotModelsData = JSON.parse(readFileSync('data/character-pilot-models.json', 'utf8'));
const dragonsData = JSON.parse(readFileSync('data/dragons.json', 'utf8'));
const catalogData = JSON.parse(readFileSync('assets/models/catalog.json', 'utf8'));

test('buildAvatarCatalog loads real pilot models, catalog avatars, skins, mounts and companions', () => {
  const catalog = buildAvatarCatalog({ pilotModelsData, catalogData, skinsData, dragonsData });

  assert.ok(catalog.avatars.length >= 4, 'Expected pilot + catalog avatars');
  assert.ok(catalog.byId.avatars.has('nexus-scout-full-pilot'));
  assert.ok(catalog.byId.avatars.has('nexus-scout-mini-pilot'));
  assert.ok(catalog.byId.avatars.has('nexo-explorer-01'));

  assert.equal(catalog.skins.length, skinsData.skins.length);
  for (const skin of catalog.skins) {
    assert.equal(skin.cosmeticOnly, true);
    assert.match(skin.colors.base, /^#[0-9a-f]{6}$/);
    assert.match(skin.colors.glow, /^#[0-9a-f]{6}$/);
  }

  assert.equal(catalog.mounts.length, dragonsData.creatures.length);
  assert.equal(catalog.mounts[0].mountCandidate, true, 'mountCandidate dragons should be prioritized');
  for (const m of catalog.mounts) {
    assert.ok(m.groundSpeedMult > 1.2 && m.flightSpeedMult > m.groundSpeedMult);
    assert.ok(m.flightAltitude >= 2.5);
    assert.ok(m.glbPath === null || m.glbPath.endsWith('.glb'));
    assert.equal(m.fallbackRig.kind, 'procedural-wing-glider');
  }

  assert.ok(catalog.byId.companions.has('auralis-wisp'));
  assert.ok(catalog.byId.companions.has('mini-neralyth'));
});

test('validateGlbPath and catalog builder fail closed on unsafe paths or bad IDs', () => {
  assert.equal(validateGlbPath('assets/models/neralyth.glb'), 'assets/models/neralyth.glb');
  assert.equal(validateGlbPath('assets/characters/pilot/nexus-scout-full-v1.glb'), 'assets/characters/pilot/nexus-scout-full-v1.glb');
  assert.equal(validateGlbPath('../secret.glb'), null);
  assert.equal(validateGlbPath('https://evil.example/a.glb'), null);
  assert.equal(validateGlbPath('/etc/passwd'), null);
  assert.equal(validateGlbPath('assets/models/script.js'), null);
  assert.equal(validateGlbPath('assets/models/../../x.glb'), null);

  const hostile = buildAvatarCatalog({
    pilotModelsData: {
      assets: [
        { id: 'bad-path', category: 'avatar', file: '../evil.glb' },
        { id: 'BAD_ID!', category: 'avatar', file: 'assets/models/ok.glb' },
        { id: 'valid-pilot', category: 'avatar', file: 'assets/characters/pilot/valid-pilot.glb' }
      ]
    },
    skinsData: {
      skins: [
        { id: 'bad-skin', name: 'Bad', colors: { base: 'red', secondary: '#000000', trim: '#000000', glow: '#000000' } },
        { id: 'good-skin', name: 'Good', colors: { base: '#112233', secondary: '#223344', trim: '#334455', glow: '#445566' } }
      ]
    }
  });
  assert.equal(hostile.avatars.length, 1);
  assert.equal(hostile.avatars[0].id, 'valid-pilot');
  assert.equal(hostile.skins.length, 1);
  assert.equal(hostile.skins[0].id, 'good-skin');
});

test('selectAvatar and selectSkin update state immutably and fail closed on unknown IDs', () => {
  const catalog = buildAvatarCatalog({ pilotModelsData, catalogData, skinsData, dragonsData });
  let state = createAvatarMountState(catalog);

  const badAvatar = selectAvatar(state, catalog, 'nonexistent-avatar');
  assert.equal(badAvatar.ok, false);
  assert.equal(badAvatar.reason, 'invalid-avatar');
  assert.equal(badAvatar.state, state);

  const goodAvatar = selectAvatar(state, catalog, 'nexus-scout-mini-pilot', 1000);
  assert.equal(goodAvatar.ok, true);
  assert.equal(goodAvatar.changed, true);
  assert.equal(goodAvatar.state.activeAvatarId, 'nexus-scout-mini-pilot');
  assert.equal(goodAvatar.state.swapHistory.length, 1);
  state = goodAvatar.state;

  const badSkin = selectSkin(state, catalog, 'nonexistent-skin');
  assert.equal(badSkin.ok, false);
  assert.equal(badSkin.reason, 'invalid-skin');

  const goodSkin = selectSkin(state, catalog, 'ember', 2000);
  assert.equal(goodSkin.ok, true);
  assert.equal(goodSkin.state.activeSkinId, 'ember');
  assert.equal(goodSkin.state.swapHistory.length, 2);
});

test('Dragon mounts, flight toggle, dismount, movement modifiers and companions work end-to-end', () => {
  const catalog = buildAvatarCatalog({ pilotModelsData, catalogData, skinsData, dragonsData });
  let state = createAvatarMountState(catalog);

  // Unmounted baseline
  assert.deepEqual(getMovementModifiers(state, catalog), {
    speedMultiplier: 1.0,
    altitudeOffset: 0,
    mounted: false,
    flying: false,
    mountId: null
  });

  // Cannot fly while unmounted (fail-closed)
  const deniedFlight = setMountFlight(state, catalog, true);
  assert.equal(deniedFlight.ok, false);
  assert.equal(deniedFlight.reason, 'not-mounted');

  // Cannot summon unknown mount
  assert.equal(summonMount(state, catalog, 'unknown-dragon').ok, false);

  // Summon Neralyth
  const summoned = summonMount(state, catalog, 'neralyth', 3000);
  assert.equal(summoned.ok, true);
  assert.equal(summoned.state.mounted, true);
  assert.equal(summoned.state.flying, false);
  state = summoned.state;

  const groundMods = getMovementModifiers(state, catalog);
  assert.equal(groundMods.mounted, true);
  assert.equal(groundMods.flying, false);
  assert.equal(groundMods.speedMultiplier, summoned.mount.groundSpeedMult);
  assert.ok(groundMods.altitudeOffset > 0);

  // Enable flight
  const flightOn = setMountFlight(state, catalog, true);
  assert.equal(flightOn.ok, true);
  assert.equal(flightOn.state.flying, true);
  state = flightOn.state;

  const airMods = getMovementModifiers(state, catalog);
  assert.equal(airMods.flying, true);
  assert.equal(airMods.speedMultiplier, summoned.mount.flightSpeedMult);
  assert.equal(airMods.altitudeOffset, summoned.mount.flightAltitude);

  // Toggle mount dismounts cleanly and resets flight
  const toggledOff = toggleMount(state, catalog, 'neralyth', 4000);
  assert.equal(toggledOff.ok, true);
  assert.equal(toggledOff.state.mounted, false);
  assert.equal(toggledOff.state.flying, false);
  state = toggledOff.state;

  // Explicit dismount when already dismounted is a no-op
  const noopDismount = dismount(state, 4100);
  assert.equal(noopDismount.ok, true);
  assert.equal(noopDismount.changed, false);

  // Companions
  assert.equal(summonCompanion(state, catalog, 'invalid-pet').ok, false);
  const wisp = summonCompanion(state, catalog, 'auralis-wisp', 5000);
  assert.equal(wisp.ok, true);
  assert.equal(wisp.state.activeCompanionId, 'auralis-wisp');
  state = wisp.state;

  const dismissed = dismissCompanion(state, 6000);
  assert.equal(dismissed.ok, true);
  assert.equal(dismissed.changed, true);
  assert.equal(dismissed.state.activeCompanionId, null);
});

test('Local-simulation Party & World-Event Feed is explicitly offline and deterministic', () => {
  const catalog = buildAvatarCatalog({ pilotModelsData, catalogData, skinsData, dragonsData });
  let state = createAvatarMountState(catalog);

  assert.equal(state.feed.isSimulated, true);
  assert.equal(state.feed.modeLabel, 'Local Simulation (Offline)');
  assert.ok(state.feed.party.length >= 2 && state.feed.party.length <= 4);
  assert.ok(state.feed.party.every(m => m.simulated === true));

  // Push floating text and step until it prunes
  state = pushFloatingText(state, { text: 'Skin: Ember Warden', kind: 'skin', durationSec: 1.5 });
  assert.equal(state.feed.floatingTexts.length, 1);

  const deterministicRng = () => 0.25;
  let stepped = stepWorldFeed(state, 1.0, deterministicRng);
  assert.equal(stepped.state.feed.floatingTexts.length, 1);
  assert.equal(stepped.emittedEvent, null);

  stepped = stepWorldFeed(stepped.state, 1.0, deterministicRng);
  assert.equal(stepped.state.feed.floatingTexts.length, 0, 'Expired floating text should be pruned');

  // Step past nextEventAtSec (9s total)
  stepped = stepWorldFeed(stepped.state, 4.0, deterministicRng);
  stepped = stepWorldFeed(stepped.state, 4.0, deterministicRng);
  assert.ok(stepped.emittedEvent !== null, 'Expected a local simulated world event');
  assert.equal(stepped.emittedEvent.simulated, true);
  assert.equal(stepped.state.feed.isSimulated, true);

  // Direct createLocalWorldFeed contract
  const freshFeed = createLocalWorldFeed();
  assert.equal(freshFeed.isSimulated, true);
  assert.equal(freshFeed.modeLabel, 'Local Simulation (Offline)');
});

test('Versioned save serialization and fail-closed restoration', () => {
  const catalog = buildAvatarCatalog({ pilotModelsData, catalogData, skinsData, dragonsData });
  let state = createAvatarMountState(catalog);
  state = selectAvatar(state, catalog, 'nexo-explorer-01').state;
  state = selectSkin(state, catalog, 'tide').state;
  state = summonMount(state, catalog, 'voltaryn').state;
  state = summonCompanion(state, catalog, 'mini-cryovar').state;

  const raw = serializeAvatarMountState(state);
  const parsed = JSON.parse(raw);
  assert.equal(parsed.schemaVersion, AVATAR_MOUNT_SCHEMA_VERSION);

  const restored = restoreAvatarMountState(raw, catalog);
  assert.equal(restored.activeAvatarId, 'nexo-explorer-01');
  assert.equal(restored.activeSkinId, 'tide');
  assert.equal(restored.selectedMountId, 'voltaryn');
  assert.equal(restored.activeCompanionId, 'mini-cryovar');
  assert.equal(restored.mounted, false, 'Restore starts safely unmounted');

  // Corrupt JSON & invalid IDs fail closed to valid defaults
  const fromCorrupt = restoreAvatarMountState('{bad-json', catalog);
  assert.equal(fromCorrupt.activeAvatarId, catalog.avatars[0].id);

  const fromUnknown = restoreAvatarMountState(JSON.stringify({
    schemaVersion: AVATAR_MOUNT_SCHEMA_VERSION,
    activeAvatarId: '../hack.glb',
    activeSkinId: 'unknown',
    selectedMountId: 'unknown',
    activeCompanionId: 'unknown'
  }), catalog);
  assert.equal(fromUnknown.activeAvatarId, catalog.avatars[0].id);
  assert.equal(fromUnknown.activeSkinId, catalog.skins[0].id);
  assert.equal(fromUnknown.activeCompanionId, null);
});

test('Static security, zero-emoji, photo-mode and play-glb wiring audit', () => {
  const emojiRe = /[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}]/u;
  const unsafeDomRe = /\b(?:innerHTML|outerHTML|insertAdjacentHTML|eval\s*\(|new\s+Function)\b/;
  const todoRe = /\b(?:TODO|FIXME|STUB)\b/;

  const files = [
    'client/logic/avatar-mounts.mjs',
    'client/graphics/mount-avatar-sync.mjs',
    'client/presentation/mmo-hud.mjs'
  ];

  for (const file of files) {
    const src = readFileSync(file, 'utf8');
    assert.equal(unsafeDomRe.test(src), false, 'Unsafe DOM/eval pattern in ' + file);
    assert.equal(emojiRe.test(src), false, 'Emoji found in ' + file);
    assert.equal(todoRe.test(src), false, 'TODO/FIXME/STUB found in ' + file);
  }

  // Logic module must remain DOM- and Three.js-free
  const logicSrc = readFileSync('client/logic/avatar-mounts.mjs', 'utf8');
  assert.equal(/\bdocument\b|\bwindow\b|from\s+['"]three['"]/.test(logicSrc), false, 'avatar-mounts.mjs must be DOM/Three-free');

  // Barrel export check
  assert.equal(typeof logicBarrel.buildAvatarCatalog, 'function');
  assert.equal(typeof logicBarrel.getMovementModifiers, 'function');

  // CSS hides HUD in photo-mode
  const css = readFileSync('client/styles/mmo-hud.css', 'utf8');
  assert.match(css, /body\.photo-mode\s+\.mmo-hud-root/);

  // play-glb.html wires N4 cleanly alongside N1 and N2
  const html = readFileSync('client/play-glb.html', 'utf8');
  assert.match(html, /styles\/mmo-hud\.css/);
  assert.match(html, /createMountAvatarSync/);
  assert.match(html, /createMmoHud/);
  assert.match(html, /character-skins\.json/);
  assert.match(html, /createWorldHud/);
  assert.match(html, /createCombatHud/);
});
