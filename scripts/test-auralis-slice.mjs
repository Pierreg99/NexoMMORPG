import { test } from 'node:test';
import assert from 'node:assert/strict';
import {
  AURALIS_BOUNDS, AURALIS_DRAGON_POSITION, AURALIS_PLAYER_RADIUS,
  AURALIS_REWARD_ESSENCE, AURALIS_SHARDS, AURALIS_START_POSITION, AURALIS_TREES,
  createAuralisState, getNearbyAuralisTarget, interactWithAuralis,
  moveAuralisPlayer, readAuralisSave, serializeAuralisSave
} from '../client/logic/auralisSlice.mjs';

const dragon = { kind: 'dragon', id: 'auralis-dragon' };
const shardTarget = shard => ({ kind: 'shard', id: shard.id });
const positioned = (state, position) => ({ ...state, position: { x: position.x, z: position.z } });
const beginQuest = () => interactWithAuralis(positioned(createAuralisState(), AURALIS_DRAGON_POSITION), dragon).state;

test('interaction rules reject distant targets, including forged target coordinates', () => {
  const state = createAuralisState();
  const result = interactWithAuralis(state, { ...dragon, x: state.position.x, z: state.position.z, radius: 999 });
  assert.equal(result.event, 'out-of-range');
  assert.equal(result.changed, false);
  assert.equal(result.state.quest.accepted, false);
});

test('shards require a quest and cannot be collected from a distance', () => {
  const shard = AURALIS_SHARDS[0];
  const blocked = interactWithAuralis(positioned(createAuralisState(), shard), shardTarget(shard));
  assert.equal(blocked.event, 'quest-required');
  assert.equal(blocked.state.inventory.nexusShards, 0);
  const distant = interactWithAuralis(beginQuest(), shardTarget(shard));
  assert.equal(distant.event, 'out-of-range');
  assert.equal(distant.state.inventory.nexusShards, 0);
});

test('collecting a shard twice changes inventory once and preserves the input state', () => {
  const shard = AURALIS_SHARDS[0];
  const original = positioned(beginQuest(), shard);
  const before = structuredClone(original);
  const first = interactWithAuralis(original, shardTarget(shard));
  assert.deepEqual(original, before);
  assert.equal(first.changed, true);
  const repeated = interactWithAuralis(first.state, shardTarget(shard));
  assert.equal(repeated.changed, false);
  assert.equal(repeated.state.inventory.nexusShards, 1);
  assert.deepEqual(repeated.state.collectedShards, [shard.id]);
});

test('quest completion requires actual shard IDs, not an inflated inventory count', () => {
  const state = beginQuest();
  state.inventory.nexusShards = 999;
  const result = interactWithAuralis(state, dragon);
  assert.equal(result.event, 'quest-needs-shards');
  assert.equal(result.state.quest.completed, false);
  assert.equal(result.state.inventory.nexusEssence, 0);
});

test('the full quest is reachable with movement and grants its reward once', () => {
  let state = createAuralisState();
  function walkTo(destination) {
    for (let step = 0; step < 1000; step++) {
      const x = destination.x - state.position.x;
      const z = destination.z - state.position.z;
      if (Math.hypot(x, z) < 0.35) return;
      state = { ...state, position: moveAuralisPlayer(state.position, { x, z, sprint: true }, 0.05) };
    }
    assert.fail('Destination was not reachable: ' + JSON.stringify(destination));
  }
  walkTo(AURALIS_DRAGON_POSITION);
  state = interactWithAuralis(state, getNearbyAuralisTarget(state.position, AURALIS_DRAGON_POSITION, state)).state;
  assert.equal(state.quest.accepted, true);
  for (const shard of AURALIS_SHARDS) {
    walkTo(shard);
    state = interactWithAuralis(state, getNearbyAuralisTarget(state.position, AURALIS_DRAGON_POSITION, state)).state;
  }
  assert.equal(state.inventory.nexusShards, 3);
  walkTo(AURALIS_DRAGON_POSITION);
  const completed = interactWithAuralis(state, dragon);
  assert.equal(completed.event, 'quest-completed');
  assert.equal(completed.state.inventory.nexusEssence, AURALIS_REWARD_ESSENCE);
  const repeated = interactWithAuralis(completed.state, dragon);
  assert.equal(repeated.changed, false);
  assert.deepEqual(repeated.state.inventory, completed.state.inventory);
  const restored = readAuralisSave(serializeAuralisSave(completed.state));
  assert.equal(restored.status, 'loaded');
  assert.equal(restored.state.quest.completed, true);
  assert.equal(interactWithAuralis(restored.state, dragon).state.inventory.nexusEssence, AURALIS_REWARD_ESSENCE);
});

test('mid-quest saves preserve position and progress and derive inventory from unique pickups', () => {
  const shard = AURALIS_SHARDS[0];
  const state = interactWithAuralis(positioned(beginQuest(), shard), shardTarget(shard)).state;
  const save = JSON.parse(serializeAuralisSave(state));
  save.inventory.nexusShards = 999;
  save.inventory.nexusEssence = 999;
  save.collectedShards.push(shard.id);
  const restored = readAuralisSave(JSON.stringify(save));
  assert.equal(restored.status, 'loaded');
  assert.deepEqual(restored.state.position, state.position);
  assert.deepEqual(restored.state.inventory, { nexusShards: 1, nexusEssence: 0 });
});

test('missing saves start fresh; malformed, future and inconsistent saves are rejected', () => {
  assert.equal(readAuralisSave(null).status, 'new');
  assert.equal(readAuralisSave('{broken').status, 'invalid');
  const fresh = JSON.parse(serializeAuralisSave(createAuralisState()));
  for (const override of [
    { version: 999 },
    { collectedShards: ['unknown-shard'] },
    { collectedShards: [AURALIS_SHARDS[0].id] },
    { quest: { ...fresh.quest, completed: true } },
    { quest: { ...fresh.quest, completed: true }, collectedShards: AURALIS_SHARDS.map(shard => shard.id) }
  ]) {
    const restored = readAuralisSave(JSON.stringify({ ...fresh, ...override }));
    assert.equal(restored.status, 'invalid', JSON.stringify(override));
    assert.deepEqual(restored.state, createAuralisState());
  }
});

test('unsafe saved positions recover to a navigable spawn', () => {
  const saved = JSON.parse(serializeAuralisSave(beginQuest()));
  for (const position of [{ x: null, z: 1 }, AURALIS_TREES[0]]) {
    const restored = readAuralisSave(JSON.stringify({ ...saved, position }));
    assert.deepEqual(restored.state.position, AURALIS_START_POSITION);
    assert.equal(restored.state.quest.accepted, true);
  }
});

test('diagonal movement keeps walk speed and frame spikes cannot teleport the player', () => {
  const origin = AURALIS_START_POSITION;
  const straight = moveAuralisPlayer(origin, { x: 1, z: 0 }, 0.05);
  const diagonal = moveAuralisPlayer(origin, { x: 1, z: 1 }, 0.05);
  assert.ok(Math.abs(Math.hypot(diagonal.x - origin.x, diagonal.z - origin.z) - (straight.x - origin.x)) < 1e-12);
  const sprint = moveAuralisPlayer(origin, { x: 1, z: 0, sprint: true }, 100);
  assert.ok(Math.abs(sprint.x - origin.x - 0.3) < 1e-12);
  assert.deepEqual(moveAuralisPlayer(origin, { x: NaN, z: Infinity }, 0.05), origin);
  assert.deepEqual(moveAuralisPlayer(origin, { x: 1, z: 0 }, NaN), origin);
});

test('tree collision stops forward motion while permitting movement along the trunk', () => {
  const tree = AURALIS_TREES[0];
  let position = { x: tree.x - 1, z: tree.z };
  for (let i = 0; i < 50; i++) position = moveAuralisPlayer(position, { x: 1, z: 0, sprint: true }, 0.05);
  assert.ok(tree.x - position.x >= tree.radius + AURALIS_PLAYER_RADIUS);
  assert.ok(position.x >= tree.x - 1);
  const sliding = moveAuralisPlayer({ x: tree.x - 0.8, z: tree.z }, { x: 1, z: 1 }, 0.05);
  assert.equal(sliding.x, tree.x - 0.8);
  assert.ok(sliding.z > tree.z);
});

test('movement respects all four world bounds', () => {
  for (const [position, input] of [
    [{ x: 23.9, z: 5 }, { x: 1, z: 0 }],
    [{ x: -23.9, z: 0 }, { x: -1, z: 0 }],
    [{ x: 0, z: 23.9 }, { x: 0, z: 1 }],
    [{ x: 0, z: -23.9 }, { x: 0, z: -1 }]
  ]) {
    const next = moveAuralisPlayer(position, { ...input, sprint: true }, 0.05);
    assert.ok(next.x >= AURALIS_BOUNDS.minX && next.x <= AURALIS_BOUNDS.maxX);
    assert.ok(next.z >= AURALIS_BOUNDS.minZ && next.z <= AURALIS_BOUNDS.maxZ);
  }
});

test('collected shards no longer appear as nearby interaction targets', () => {
  const shard = AURALIS_SHARDS[0];
  const state = interactWithAuralis(positioned(beginQuest(), shard), shardTarget(shard)).state;
  assert.equal(getNearbyAuralisTarget(state.position, AURALIS_DRAGON_POSITION, state), null);
});
