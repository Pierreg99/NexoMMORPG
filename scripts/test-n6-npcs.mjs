import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

import {
  kWorldNpcCatalog,
  kNpcItemPrices,
  getNpcById,
  getNpcsForRegion,
  findNearbyNpc,
  getNpcQuestStatus,
  getNpcQuestsSummary,
  getNpcDialogNode,
  getNpcShopCatalog,
  buyFromNpc,
  sellToNpc,
  getRepairCost,
  repairEquipmentWithNpc,
  acceptNpcQuest,
  completeNpcQuest
} from '../client/logic/world-npcs.mjs';
import {
  createRpgState,
  kRpgItemCatalog,
  kRpgQuestCatalog,
  recordQuestProgress
} from '../client/logic/progression-rpg.mjs';
import { REGION_DEFINITIONS } from '../client/logic/regionTerrain.mjs';
import { AURALIS_DRAGON_POSITION, AURALIS_SHARDS } from '../client/logic/auralisSlice.mjs';

const root = fileURLToPath(new URL('../', import.meta.url));
let passed = 0;

function test(name, fn) {
  fn();
  passed++;
  console.log('PASS:', name);
}

test('All 8 browser regions have valid NPCs and Auralis NPCs avoid dragon/shard overlap', () => {
  assert.ok(kWorldNpcCatalog.length >= 12, 'Expected at least 12 NPCs');
  for (const regionId of Object.keys(REGION_DEFINITIONS)) {
    const regionNpcs = getNpcsForRegion(regionId);
    assert.ok(regionNpcs.length >= 1, `Missing NPC in region ${regionId}`);
  }
  const auralisNpcs = getNpcsForRegion('auralis');
  assert.ok(auralisNpcs.length >= 4, 'Expected at least 4 NPCs in Auralis Basin');
  for (const npc of auralisNpcs) {
    const dDragon = Math.hypot(npc.position.x - AURALIS_DRAGON_POSITION.x, npc.position.z - AURALIS_DRAGON_POSITION.z);
    assert.ok(dDragon >= 3.0, `NPC ${npc.id} too close to Auralis dragon (${dDragon})`);
    for (const shard of AURALIS_SHARDS) {
      const dShard = Math.hypot(npc.position.x - shard.x, npc.position.z - shard.z);
      assert.ok(dShard >= 2.2, `NPC ${npc.id} too close to shard ${shard.id} (${dShard})`);
    }
  }
});

test('All NPC shop items and quest IDs exist in RPG catalogs', () => {
  for (const npc of kWorldNpcCatalog) {
    for (const qid of npc.questIds) {
      assert.ok(kRpgQuestCatalog[qid], `Unknown questId ${qid} on ${npc.id}`);
    }
    for (const itemId of npc.shopStock) {
      assert.ok(kRpgItemCatalog[itemId], `Unknown itemId ${itemId} on ${npc.id}`);
      assert.ok(kNpcItemPrices[itemId], `Missing price for ${itemId} on ${npc.id}`);
    }
  }
});

test('findNearbyNpc detects closest NPC within radius and rejects out-of-range/invalid input', () => {
  const elara = getNpcById('npc_elara_warden');
  assert.ok(elara);
  const hit = findNearbyNpc('auralis', { x: elara.position.x + 1.0, z: elara.position.z }, 3.6);
  assert.equal(hit?.npc.id, 'npc_elara_warden');
  assert.equal(findNearbyNpc('auralis', { x: 20, z: 20 }, 3.6), null);
  assert.equal(findNearbyNpc('auralis', { x: NaN, z: 0 }, 3.6), null);
});

test('Dialog tree navigation and quest status transitions work cleanly', () => {
  let state = createRpgState();
  const elara = getNpcById('npc_elara_warden');
  assert.equal(getNpcQuestStatus(elara, state), 'available');

  const rootNode = getNpcDialogNode('npc_elara_warden', 'root', state);
  assert.equal(rootNode.nodeId, 'root');
  assert.ok(rootNode.choices.length >= 2);
  const loreNode = getNpcDialogNode('npc_elara_warden', 'lore', state);
  assert.equal(loreNode.nodeId, 'lore');
  const fallbackNode = getNpcDialogNode('npc_elara_warden', 'nonexistent', state);
  assert.equal(fallbackNode.nodeId, 'root');

  const acc = acceptNpcQuest(state, 'npc_elara_warden', 'sq_whisperwood_shards');
  assert.equal(acc.ok, true);
  state = acc.state;

  const summary = getNpcQuestsSummary('npc_elara_warden', state);
  const sq = summary.find((q) => q.id === 'sq_whisperwood_shards');
  assert.equal(sq.status, 'active');

  state = recordQuestProgress(state, 'gather_shard', 10).state;
  assert.equal(getNpcQuestStatus(elara, state), 'turnin');

  const done = completeNpcQuest(state, 'npc_elara_warden', 'sq_whisperwood_shards');
  assert.equal(done.ok, true);
  assert.ok(done.state.gold > state.gold);
});

test('Merchant economy: buy, sell, repair and fail-closed rejections', () => {
  let state = { ...createRpgState(), gold: 200 };
  const catalog = getNpcShopCatalog('npc_borin_smith');
  assert.ok(catalog.length >= 5);

  const bought = buyFromNpc(state, 'npc_borin_smith', 'potion_hp', 2);
  assert.equal(bought.ok, true);
  assert.equal(bought.spent, 50);
  assert.equal(bought.state.gold, 150);
  state = bought.state;

  const tooExpensive = buyFromNpc({ ...state, gold: 5 }, 'npc_borin_smith', 'plate_terragon', 1);
  assert.equal(tooExpensive.ok, false);

  const nonMerchant = buyFromNpc(state, 'npc_elara_warden', 'potion_hp', 1);
  assert.equal(nonMerchant.ok, false);

  const sold = sellToNpc(state, 'npc_borin_smith', 'potion_hp', 1);
  assert.equal(sold.ok, true);
  assert.equal(sold.earned, 10);
  assert.equal(sold.state.gold, 160);
  state = sold.state;

  const repCost = getRepairCost(state);
  assert.ok(repCost > 0);
  const repaired = repairEquipmentWithNpc(state, 'npc_borin_smith');
  assert.equal(repaired.ok, true);
  assert.equal(repaired.state.gold, state.gold - repCost);

  const noRepair = repairEquipmentWithNpc(state, 'npc_elara_warden');
  assert.equal(noRepair.ok, false);
});

test('Static security, zero-emoji, zero-innerHTML and HUD overlap fix checks', () => {
  const n6Files = [
    'client/logic/world-npcs.mjs',
    'client/graphics/npc-actors.mjs',
    'client/presentation/npc-dialog-hud.mjs',
    'client/styles/npc-dialog-hud.css'
  ];
  const emojiRe = /\p{Extended_Pictographic}/u;
  for (const rel of n6Files) {
    const src = readFileSync(resolve(root, rel), 'utf8');
    assert.ok(!/innerHTML|outerHTML|document\.write|\beval\s*\(/.test(src), `Unsafe DOM/eval in ${rel}`);
    assert.ok(!emojiRe.test(src), `Emoji found in ${rel}`);
    assert.ok(!/\bTODO\b|\bFIXME\b|\bSTUB\b/.test(src), `TODO/STUB found in ${rel}`);
  }
  const playHtml = readFileSync(resolve(root, 'client/play-glb.html'), 'utf8');
  assert.ok(playHtml.includes('./styles/npc-dialog-hud.css'), 'play-glb.html missing npc-dialog-hud.css');
  assert.ok(playHtml.includes('./graphics/npc-actors.mjs'), 'play-glb.html missing npc-actors.mjs');
  assert.ok(playHtml.includes('hudCompactToggle'), 'play-glb.html missing hudCompactToggle');

  const worldCss = readFileSync(resolve(root, 'client/styles/world-hud.css'), 'utf8');
  assert.ok(worldCss.includes('top: 48px;'), 'world-hud.css must offset dock below #status');

  const auralisCss = readFileSync(resolve(root, 'client/styles/auralis.css'), 'utf8');
  assert.ok(auralisCss.includes('top: 126px;'), 'auralis.css must anchor #menu above .mmo-feed-panel');

  const buildWeb = readFileSync(resolve(root, 'scripts/build-web.mjs'), 'utf8');
  assert.ok(buildWeb.includes('client/styles/npc-dialog-hud.css'), 'build-web.mjs missing npc-dialog-hud.css');
});

console.log(`N6 test suite complete: ${passed}/6 passed.`);
