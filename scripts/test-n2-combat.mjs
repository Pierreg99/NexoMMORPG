import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { test } from 'node:test';
import {
  SKILL_HOTBAR,
  DODGE_CONFIG,
  PARRY_CONFIG,
  OVERDRIVE_CONFIG,
  buildOverdriveProfiles,
  buildDragonCatalog,
  createCombatState,
  setOverdriveStyle,
  spawnEncounter,
  executeSkill,
  triggerDodge,
  triggerParry,
  activateOverdrive,
  rollBossLoot,
  resetPlayer,
  stepCombat,
} from '../client/logic/combat-overdrive.mjs';

const overdriveData = JSON.parse(readFileSync('data/precision-overdrive.json', 'utf8'));
const dragonsData = JSON.parse(readFileSync('data/dragons.json', 'utf8'));

function makeSeededRng(seed = 42) {
  let s = seed >>> 0;
  return () => {
    s = (s * 1664525 + 1013904223) >>> 0;
    return s / 0x100000000;
  };
}

test('loads real precision-overdrive.json and dragons.json catalogs', () => {
  const profiles = buildOverdriveProfiles(overdriveData);
  assert.equal(profiles.classes.length, 10);
  assert.ok(profiles.models.length >= 20);

  const catalog = buildDragonCatalog(dragonsData);
  assert.equal(catalog.length, dragonsData.creatures.length);
  const astraeon = catalog.find((c) => c.id === 'astraeon');
  assert.ok(astraeon, 'Astraeon must be in dragon catalog');
  assert.equal(astraeon.isBoss, true);
  assert.equal(astraeon.phases.length, 3);
  assert.equal(astraeon.loot, 'astral_sigil');
  assert.equal(SKILL_HOTBAR.length, 6);
});

test('melee/ranged skills, cooldown enforcement, and resource fail-closed checks', () => {
  const state = createCombatState({ overdriveData, dragonsData });
  spawnEncounter(state, 'pyrax', { position: { x: 0, z: -3 }, initialAiState: 'aggro' });
  const startHp = state.encounter.hp;

  // Slot 1 melee hits within range
  const hit1 = executeSkill(state, 1, { forceCrit: false });
  assert.equal(hit1.ok, true);
  assert.ok(state.encounter.hp < startHp);
  assert.ok(state.player.cooldowns[1] > 0);

  // Fail-closed on cooldown
  const cdReject = executeSkill(state, 1);
  assert.equal(cdReject.ok, false);
  assert.equal(cdReject.reason, 'on_cooldown');

  // Fail-closed on out-of-range melee, while ranged slot 2 still reaches
  state.encounter.position = { x: 0, z: -12 };
  stepCombat(state, 0.25);
  stepCombat(state, 0.25);
  stepCombat(state, 0.25);
  const meleeFar = executeSkill(state, 1);
  assert.equal(meleeFar.ok, false);
  assert.equal(meleeFar.reason, 'out_of_range');

  const rangedHit = executeSkill(state, 2, { forceCrit: false });
  assert.equal(rangedHit.ok, true);

  // Fail-closed on insufficient energy
  state.player.energy = 0;
  state.player.cooldowns[2] = 0;
  const lowEnergy = executeSkill(state, 2);
  assert.equal(lowEnergy.ok, false);
  assert.equal(lowEnergy.reason, 'insufficient_energy');

  // Style switching from precision-overdrive.json
  assert.equal(setOverdriveStyle(state, 'Mage').ok, true);
  assert.equal(state.overdrive.styleId, 'Mage');
  assert.equal(setOverdriveStyle(state, 'NonExistent').ok, false);
});

test('dodge i-frames negate telegraphed AoE damage and grant Overdrive charge', () => {
  const state = createCombatState({ overdriveData, dragonsData });
  spawnEncounter(state, 'pyrax', { position: { x: 0, z: -3 }, initialAiState: 'aggro' });
  const initialHp = state.player.hp;

  // Trigger telegraph
  stepCombat(state, 0.1);
  assert.equal(state.encounter.aiState, 'telegraph');
  assert.ok(state.encounter.telegraph);

  // Advance until right before telegraph lands, then dodge
  while (state.encounter.telegraph && state.encounter.telegraph.remaining > 0.2) {
    stepCombat(state, 0.1);
  }
  const dodgeRes = triggerDodge(state);
  assert.equal(dodgeRes.ok, true);
  const gaugeBefore = state.overdrive.gauge;

  stepCombat(state, 0.25);
  assert.equal(state.player.hp, initialHp, 'Dodge i-frames must negate AoE damage');
  assert.equal(state.stats.dodges, 1);
  assert.ok(state.overdrive.gauge >= gaugeBefore + DODGE_CONFIG.perfectOverdriveGain - 0.1);
});

test('perfect parry negates damage, refunds stamina, staggers boss and charges Overdrive', () => {
  const state = createCombatState({ overdriveData, dragonsData });
  spawnEncounter(state, 'nocthyr', { position: { x: 0, z: -3 }, initialAiState: 'aggro' });
  const initialHp = state.player.hp;
  const bossStartHp = state.encounter.hp;

  stepCombat(state, 0.1);
  assert.equal(state.encounter.aiState, 'telegraph');
  while (state.encounter.telegraph && state.encounter.telegraph.remaining > 0.2) {
    stepCombat(state, 0.1);
  }

  const parryRes = triggerParry(state);
  assert.equal(parryRes.ok, true);
  const staminaAfterCast = state.player.stamina;

  stepCombat(state, 0.25);
  assert.equal(state.player.hp, initialHp, 'Perfect parry must negate damage');
  assert.equal(state.stats.parries, 1);
  assert.ok(state.player.stamina > staminaAfterCast, 'Perfect parry must refund stamina');
  assert.ok(state.overdrive.gauge >= PARRY_CONFIG.perfectOverdriveGain - 0.1);
  assert.ok(state.encounter.hp < bossStartHp, 'Perfect parry must deal counter damage');
  assert.ok(state.encounter.stagger > 0 || state.encounter.aiState === 'staggered');
});

test('Precision Overdrive activates at 100%, boosts damage, and expires cleanly', () => {
  const state = createCombatState({ overdriveData, dragonsData });
  spawnEncounter(state, 'astraeon', { position: { x: 0, z: -3 }, initialAiState: 'aggro' });

  // Cannot activate below 100%
  state.overdrive.gauge = 60;
  assert.equal(activateOverdrive(state).ok, false);

  // Base damage check
  const baseRes = executeSkill(state, 1, { forceCrit: false });
  assert.equal(baseRes.ok, true);
  const baseDmg = baseRes.hit.damage;

  // Activate at 100%
  state.overdrive.gauge = 100;
  state.player.cooldowns[1] = 0;
  const act = activateOverdrive(state);
  assert.equal(act.ok, true);
  assert.equal(state.overdrive.active, true);
  assert.equal(state.overdrive.damageMultiplier, OVERDRIVE_CONFIG.damageMultiplier);

  const boostedRes = executeSkill(state, 1, { forceCrit: false });
  assert.equal(boostedRes.ok, true);
  assert.ok(boostedRes.hit.damage > baseDmg, 'Overdrive must amplify skill damage');

  // Timed expiration
  for (let i = 0; i < 60; i++) stepCombat(state, 0.2);
  assert.equal(state.overdrive.active, false);
  assert.equal(state.overdrive.gauge, 0);
  assert.equal(state.overdrive.damageMultiplier, 1.0);
});

test('enemy AI transitions: patrol -> aggro -> telegraph -> attack -> recover -> leash -> patrol', () => {
  const state = createCombatState({ overdriveData, dragonsData, position: { x: 0, z: 30 } });
  spawnEncounter(state, 'terragon', {
    position: { x: 0, z: 0 },
    initialAiState: 'patrol',
    aggroRadius: 12,
    leashRadius: 20,
    attackRange: 6,
  });

  // Patrol when player is far
  stepCombat(state, 0.2);
  assert.equal(state.encounter.aiState, 'patrol');

  // Move player within aggroRadius -> aggro
  state.player.position = { x: 0, z: 10 };
  stepCombat(state, 0.1);
  assert.equal(state.encounter.aiState, 'aggro');

  // Move player into attackRange -> telegraph
  state.player.position = { x: 0, z: 3 };
  stepCombat(state, 0.1);
  assert.equal(state.encounter.aiState, 'telegraph');

  // Finish telegraph -> resolves attack -> recover
  for (let i = 0; i < 15; i++) {
    stepCombat(state, 0.15);
    if (state.encounter.aiState === 'recover') break;
  }
  assert.equal(state.encounter.aiState, 'recover');
  assert.ok(state.player.hp < state.player.maxHp, 'Unmitigated telegraph must deal damage');

  // Drag player beyond leashRadius -> leash -> patrol reset
  state.encounter.hp = Math.round(state.encounter.maxHp * 0.5);
  state.player.position = { x: 0, z: 40 };
  stepCombat(state, 0.1);
  assert.equal(state.encounter.aiState, 'leash');

  for (let i = 0; i < 40; i++) {
    stepCombat(state, 0.2);
    if (state.encounter.aiState === 'patrol') break;
  }
  assert.equal(state.encounter.aiState, 'patrol');
  assert.equal(state.encounter.hp, state.encounter.maxHp);
  assert.equal(state.encounter.phase, 1);
});

test('multi-phase Dragon Boss transitions (1 -> 2 -> 3), defeat, and deterministic loot drop', () => {
  const state = createCombatState({ overdriveData, dragonsData });
  spawnEncounter(state, 'astraeon', { position: { x: 0, z: -3 }, initialAiState: 'aggro' });
  const enc = state.encounter;
  assert.equal(enc.phase, 1);

  const rng = makeSeededRng(1337);

  // Push into Phase 2 (<= 65% HP)
  enc.hp = Math.floor(enc.maxHp * 0.66);
  executeSkill(state, 1, { forceCrit: false, rng });
  assert.equal(enc.phase, 2);
  assert.ok(state.events.some((e) => e.type === 'phase_shift' && e.phase === 2));

  // Push into Phase 3 (<= 30% HP)
  state.player.cooldowns[3] = 0;
  enc.hp = Math.floor(enc.maxHp * 0.31);
  executeSkill(state, 3, { forceCrit: false, rng });
  assert.equal(enc.phase, 3);
  assert.ok(state.events.some((e) => e.type === 'phase_shift' && e.phase === 3));

  // Defeat boss with Overdrive Nova (slot 6)
  enc.hp = 40;
  state.overdrive.gauge = 100;
  state.player.energy = 100;
  const killRes = executeSkill(state, 6, { forceCrit: true, rng });
  assert.equal(killRes.ok, true);
  assert.equal(enc.aiState, 'defeated');
  assert.equal(state.stats.bossesDefeated, 1);
  assert.ok(Array.isArray(enc.droppedLoot) && enc.droppedLoot.length >= 1);
  assert.equal(enc.droppedLoot[0].id, 'astral_sigil');
  assert.ok(state.events.some((e) => e.type === 'boss_defeated'));
  assert.ok(state.events.some((e) => e.type === 'loot'));
  assert.ok(state.inventory.some((item) => item.id === 'astral_sigil'));

  // Deterministic rollBossLoot check
  const lootA = rollBossLoot(enc, makeSeededRng(9001));
  const lootB = rollBossLoot(enc, makeSeededRng(9001));
  assert.deepEqual(lootA, lootB);

  // Reset player restores full vitals
  state.player.hp = 0;
  state.player.alive = false;
  resetPlayer(state);
  assert.equal(state.player.alive, true);
  assert.equal(state.player.hp, state.player.maxHp);
});

test('static verification: play-glb.html & combat-hud.mjs wiring, zero innerHTML, zero emojis', () => {
  const playHtml = readFileSync('client/play-glb.html', 'utf8');
  const hudSource = readFileSync('client/presentation/combat-hud.mjs', 'utf8');
  const hudCss = readFileSync('client/styles/combat-hud.css', 'utf8');
  const logicSource = readFileSync('client/logic/combat-overdrive.mjs', 'utf8');

  assert.match(playHtml, /combat-hud\.css/);
  assert.match(playHtml, /createCombatHud/);
  assert.match(playHtml, /precision-overdrive\.json/);
  assert.match(playHtml, /dragons\.json/);
  assert.match(hudCss, /body\.photo-mode\s+\.combat-hud-root/);

  for (const [name, content] of [
    ['combat-hud.mjs', hudSource],
    ['combat-overdrive.mjs', logicSource],
    ['combat-hud.css', hudCss],
  ]) {
    assert.equal(/\binnerHTML\b/.test(content), false, name + ' must not use innerHTML');
    assert.equal(/\p{Extended_Pictographic}/u.test(content), false, name + ' must not contain emojis');
  }
});
