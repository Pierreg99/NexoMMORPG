import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import {
  RPG_SAVE_SCHEMA_VERSION,
  RPG_MAX_INVENTORY_SLOTS,
  RPG_MAX_UPGRADE_TIER,
  kRpgItemCatalog,
  kRpgTalentCatalog,
  kRpgQuestCatalog,
  kRpgRecipes,
  xpForLevel,
  createRpgState,
  computeDerivedStats,
  grantXp,
  unlockTalent,
  countInventoryItem,
  addItem,
  removeItem,
  equipItem,
  unequipSlot,
  useConsumable,
  acceptQuest,
  recordQuestProgress,
  isQuestReadyToComplete,
  completeQuest,
  craftRecipe,
  upgradeEquippedItem,
  serializeRpgSave,
  deserializeRpgSave
} from '../client/logic/progression-rpg.mjs';

let passed = 0;
function test(name, fn) {
  fn();
  passed++;
  console.log('PASS:', name);
}

test('XP curve, multi-level-up, talent prerequisites & derived stats', () => {
  let state = createRpgState({ now: '2026-12-27T20:00:00.000Z' });
  assert.equal(state.level, 1);
  assert.equal(state.talentPoints, 1);
  const baseStats = computeDerivedStats(state);
  assert.ok(baseStats.maxHp > 100);
  assert.ok(baseStats.attack > 12);

  // Prerequisite check must fail closed
  const blocked = unlockTalent(state, 'vanguard_blade_mastery');
  assert.equal(blocked.ok, false);
  assert.match(blocked.error, /Requires/);

  // Multi-level-up: grant enough XP for levels 1 -> 2 -> 3
  const xpNeededForTwoLevels = xpForLevel(1) + xpForLevel(2) + 25;
  const xpRes = grantXp(state, xpNeededForTwoLevels);
  assert.equal(xpRes.ok, true);
  assert.equal(xpRes.levelsGained, 2);
  assert.equal(xpRes.newLevel, 3);
  state = xpRes.state;
  assert.equal(state.xp, 25);
  assert.equal(state.statPoints, 6);
  assert.equal(state.talentPoints, 3);

  // Unlock prerequisite then dependent talent
  const t1 = unlockTalent(state, 'vanguard_iron_skin');
  assert.equal(t1.ok, true);
  assert.equal(t1.rank, 1);
  state = t1.state;

  const t2 = unlockTalent(state, 'vanguard_blade_mastery');
  assert.equal(t2.ok, true);
  assert.equal(t2.rank, 1);
  state = t2.state;

  const upgradedStats = computeDerivedStats(state);
  assert.ok(upgradedStats.maxHp > baseStats.maxHp);
  assert.ok(upgradedStats.attack > baseStats.attack);
  assert.ok(upgradedStats.defense > baseStats.defense);
});

test('Inventory stacking, slot bounds, equip/unequip swap & consumable use', () => {
  let state = createRpgState();
  const initialSlots = state.inventory.length;

  // Stackable materials merge into existing stack
  const addMat = addItem(state, 'aether_shard', 5);
  assert.equal(addMat.ok, true);
  state = addMat.state;
  assert.equal(state.inventory.length, initialSlots);
  assert.equal(countInventoryItem(state, 'aether_shard'), 9);

  // Add unique gear item and equip it (swapping previous weapon back into inventory)
  const addSword = addItem(state, 'greatsword_emberforge', 1);
  assert.equal(addSword.ok, true);
  state = addSword.state;
  const swordEntry = state.inventory.find(e => e.itemId === 'greatsword_emberforge');
  assert.ok(swordEntry);

  const beforeEquip = computeDerivedStats(state);
  const eqRes = equipItem(state, swordEntry.instanceId);
  assert.equal(eqRes.ok, true);
  assert.equal(eqRes.equipped.itemId, 'greatsword_emberforge');
  assert.equal(eqRes.unequipped.itemId, 'blade_auralis_recruit');
  state = eqRes.state;
  const afterEquip = computeDerivedStats(state);
  assert.ok(afterEquip.attack > beforeEquip.attack);

  // Unequip weapon reduces attack back
  const uneqRes = unequipSlot(state, 'weapon');
  assert.equal(uneqRes.ok, true);
  state = uneqRes.state;
  assert.equal(state.equipment.weapon, null);
  assert.ok(computeDerivedStats(state).attack < afterEquip.attack);

  // Consumable use restores HP / Overdrive and decrements stack
  state = { ...state, hp: 50, overdrive: 10 };
  const heal = useConsumable(state, 'potion_hp');
  assert.equal(heal.ok, true);
  assert.ok(heal.effect.applied > 0);
  state = heal.state;
  assert.equal(state.hp, 130);
  assert.equal(countInventoryItem(state, 'potion_hp'), 2);

  // Slot bounds enforcement (24 max slots)
  while (state.inventory.length < RPG_MAX_INVENTORY_SLOTS) {
    const r = addItem(state, 'band_sunscar', 1);
    assert.equal(r.ok, true);
    state = r.state;
  }
  const overflow = addItem(state, 'band_sunscar', 1);
  assert.equal(overflow.ok, false);
  assert.match(overflow.error, /full/i);

  // Removing unknown/excess quantity fails closed
  const badRem = removeItem(state, 'dragon_scale', 1);
  assert.equal(badRem.ok, false);
});

test('Quests & Dragon Bounties: accept, progress, fail-closed incomplete, complete with rewards', () => {
  let state = createRpgState();

  const acc = acceptQuest(state, 'mq_auralis_awakening');
  assert.equal(acc.ok, true);
  state = acc.state;

  // Duplicate accept fails closed
  assert.equal(acceptQuest(state, 'mq_auralis_awakening').ok, false);

  // Partial progress cannot complete
  state = recordQuestProgress(state, 'discover_shrine', 1).state;
  state = recordQuestProgress(state, 'gather_shard', 2).state;
  assert.equal(isQuestReadyToComplete(state, 'mq_auralis_awakening'), false);
  const early = completeQuest(state, 'mq_auralis_awakening');
  assert.equal(early.ok, false);

  // Finish objectives and complete
  state = recordQuestProgress(state, 'discover_shrine', 1).state;
  state = recordQuestProgress(state, 'gather_shard', 1).state;
  assert.equal(isQuestReadyToComplete(state, 'mq_auralis_awakening'), true);

  const goldBefore = state.gold;
  const done = completeQuest(state, 'mq_auralis_awakening');
  assert.equal(done.ok, true);
  state = done.state;
  assert.equal(state.gold, goldBefore + kRpgQuestCatalog.mq_auralis_awakening.rewards.gold);
  assert.ok(state.quests.completed.includes('mq_auralis_awakening'));
  assert.ok(state.inventory.some(e => e.itemId === 'spear_frostspire'));
  assert.ok(state.level >= 2);

  // Dragon bounty respects targetTag
  state = acceptQuest(state, 'bounty_pyrax_ashwing').state;
  state = recordQuestProgress(state, 'defeat_dragon', 1, { targetTag: 'astraeon' }).state;
  assert.equal(isQuestReadyToComplete(state, 'bounty_pyrax_ashwing'), false);
  state = recordQuestProgress(state, 'defeat_dragon', 1, { targetTag: 'pyrax' }).state;
  assert.equal(isQuestReadyToComplete(state, 'bounty_pyrax_ashwing'), true);
});

test('Crafting workbench fail-closed validation & gear upgrade +1 stat boost', () => {
  let state = createRpgState({ gold: 200 });

  // Missing dragon_scale -> fails closed without deducting gold or materials
  const failCraft = craftRecipe(state, 'craft_greatsword_emberforge');
  assert.equal(failCraft.ok, false);
  assert.equal(state.gold, 200);
  assert.equal(countInventoryItem(state, 'sun_ore'), 3);

  // Valid recipe succeeds, deducts cost, grants crafted item
  const okCraft = craftRecipe(state, 'craft_plate_terragon');
  assert.equal(okCraft.ok, true);
  state = okCraft.state;
  assert.equal(state.gold, 140);
  assert.ok(state.inventory.some(e => e.itemId === 'plate_terragon'));

  // Add mats for weapon +1 upgrade
  state = addItem(state, 'sun_ore', 2).state;
  state = addItem(state, 'aether_shard', 2).state;
  const statsBefore = computeDerivedStats(state);
  const upg = upgradeEquippedItem(state, 'weapon');
  assert.equal(upg.ok, true);
  assert.equal(upg.newTier, 1);
  state = upg.state;
  const statsAfter = computeDerivedStats(state);
  assert.ok(statsAfter.attack > statsBefore.attack);
  assert.equal(state.equipment.weapon.upgradeTier, 1);
});

test('Versioned save roundtrip & fail-closed rejection of invalid/tampered payloads', () => {
  let state = createRpgState({ gold: 250 });
  state = grantXp(state, 150).state;
  state = unlockTalent(state, 'arcanist_aether_flow').state;
  state = acceptQuest(state, 'sq_whisperwood_shards').state;

  const raw = serializeRpgSave(state);
  const parsed = JSON.parse(raw);
  assert.equal(parsed.schemaVersion, RPG_SAVE_SCHEMA_VERSION);

  const restored = deserializeRpgSave(raw);
  assert.equal(restored.ok, true);
  assert.equal(restored.state.level, state.level);
  assert.equal(restored.state.gold, 250);
  assert.equal(restored.state.talents.arcanist_aether_flow, 1);
  assert.ok(restored.state.quests.active.sq_whisperwood_shards);

  // Malformed JSON
  assert.equal(deserializeRpgSave('{bad json').ok, false);
  // Unsupported schemaVersion
  assert.equal(deserializeRpgSave(JSON.stringify({ ...parsed, schemaVersion: 99 })).ok, false);
  // Tampered negative gold
  const negGold = structuredClone(parsed);
  negGold.state.gold = -50;
  assert.equal(deserializeRpgSave(JSON.stringify(negGold)).ok, false);
  // Out-of-range upgradeTier
  const badTier = structuredClone(parsed);
  badTier.state.equipment.weapon.upgradeTier = RPG_MAX_UPGRADE_TIER + 1;
  assert.equal(deserializeRpgSave(JSON.stringify(badTier)).ok, false);
  // Unknown itemId
  const badItem = structuredClone(parsed);
  badItem.state.inventory.push({ instanceId: 'x-1', itemId: 'hacked_sword', quantity: 1 });
  assert.equal(deserializeRpgSave(JSON.stringify(badItem)).ok, false);
});

test('Static wiring & safety guards (0 innerHTML, 0 emojis, DOM-free logic, photo-mode hidden)', () => {
  const logicSrc = readFileSync('client/logic/progression-rpg.mjs', 'utf8');
  const hudSrc = readFileSync('client/presentation/rpg-hud.mjs', 'utf8');
  const cssSrc = readFileSync('client/styles/rpg-hud.css', 'utf8');
  const htmlSrc = readFileSync('client/play-glb.html', 'utf8');
  const indexSrc = readFileSync('client/logic/index.mjs', 'utf8');
  const buildSrc = readFileSync('scripts/build-web.mjs', 'utf8');

  const emojiRegex = /\p{Extended_Pictographic}/u;
  for (const [name, src] of [['progression-rpg.mjs', logicSrc], ['rpg-hud.mjs', hudSrc]]) {
    assert.ok(!/innerHTML|outerHTML|insertAdjacentHTML|\beval\s*\(/.test(src), name + ' contains unsafe DOM/eval pattern');
    assert.ok(!emojiRegex.test(src), name + ' contains emoji');
  }
  assert.ok(!/\bdocument\b|\bwindow\b|\blocalStorage\b|from\s+['"]three/i.test(logicSrc), 'progression-rpg.mjs must remain DOM-/Three.js-free');
  assert.ok(cssSrc.includes('body.photo-mode .n3-rpg-bar'), 'rpg-hud.css must hide HUD in photo-mode');
  assert.ok(htmlSrc.includes('./styles/rpg-hud.css'), 'play-glb.html must link rpg-hud.css');
  assert.ok(htmlSrc.includes('./presentation/rpg-hud.mjs'), 'play-glb.html must import rpg-hud.mjs');
  assert.ok(indexSrc.includes('./progression-rpg.mjs'), 'client/logic/index.mjs must export progression-rpg.mjs');
  assert.ok(buildSrc.includes('client/styles/rpg-hud.css'), 'scripts/build-web.mjs must bundle rpg-hud.css');

  // Verify catalog sizes meet Slice N3 spec
  assert.ok(Object.keys(kRpgTalentCatalog).length >= 6);
  assert.ok(Object.keys(kRpgItemCatalog).length >= 15);
  assert.ok(Object.keys(kRpgQuestCatalog).length >= 6);
  assert.ok(Object.keys(kRpgRecipes).length >= 6);
});

console.log('ALL N3 PROGRESSION TESTS PASSED (' + passed + '/' + passed + ')');
