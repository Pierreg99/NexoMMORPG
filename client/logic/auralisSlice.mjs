/**
 * Local Auralis solo-slice rules.
 *
 * This module owns deterministic movement, interaction, quest and save data.
 * It is a client prototype: local saves and rewards are not server-authoritative.
 */

export const AURALIS_SAVE_KEY = 'nexo-auralis-solo-v1';
export const AURALIS_SAVE_VERSION = 1;
export const AURALIS_BOUNDS = Object.freeze({ minX: -24, maxX: 24, minZ: -24, maxZ: 24 });
export const AURALIS_PLAYER_RADIUS = 0.42;
export const AURALIS_QUEST_ID = 'first-contact';
export const AURALIS_REQUIRED_SHARDS = 3;
export const AURALIS_REWARD_ESSENCE = 25;
export const AURALIS_DRAGON_POSITION = Object.freeze({ x: 3, z: -9 });
export const AURALIS_START_POSITION = Object.freeze({ x: 0, z: 5 });
export const AURALIS_PROPS = Object.freeze([
  Object.freeze({id:'prop-chest',x:-7,z:-7,radius:.8}),
  Object.freeze({id:'prop-campfire',x:8,z:-13,radius:.8}),
  Object.freeze({id:'prop-lantern',x:7,z:-12,radius:.3}),
  Object.freeze({id:'prop-crate',x:-8,z:-8,radius:.8}),
  Object.freeze({id:'prop-signpost',x:-3,z:4,radius:.35})
]);

export const AURALIS_TREES = Object.freeze(Array.from({ length: 24 }, (_, index) => {
  const angle = index * 2.399;
  const distance = 10 + Math.sqrt(index) * 3.5;
  return Object.freeze({
    x: Math.cos(angle) * distance,
    z: Math.sin(angle) * distance,
    radius: 0.35
  });
}));

export const AURALIS_SHARDS = Object.freeze([
  Object.freeze({ id: 'nexus-shard-west', x: -5, z: -1, radius: 1.8 }),
  Object.freeze({ id: 'nexus-shard-east', x: 5, z: -4, radius: 1.8 }),
  Object.freeze({ id: 'nexus-shard-south', x: -5, z: -11, radius: 1.8 })
]);

function isFiniteNumber(value) {
  return typeof value === 'number' && Number.isFinite(value);
}

function isBlocked(x, z) {
  if (x < AURALIS_BOUNDS.minX || x > AURALIS_BOUNDS.maxX ||
      z < AURALIS_BOUNDS.minZ || z > AURALIS_BOUNDS.maxZ) return true;

  return [...AURALIS_TREES,...AURALIS_PROPS].some(tree => {
    const dx = x - tree.x;
    const dz = z - tree.z;
    const radius = AURALIS_PLAYER_RADIUS + tree.radius;
    return dx * dx + dz * dz < radius * radius;
  });
}

function restorePosition(position) {
  if (!position || !isFiniteNumber(position.x) || !isFiniteNumber(position.z)) {
    return { ...AURALIS_START_POSITION };
  }

  const x = Math.max(AURALIS_BOUNDS.minX, Math.min(AURALIS_BOUNDS.maxX, position.x));
  const z = Math.max(AURALIS_BOUNDS.minZ, Math.min(AURALIS_BOUNDS.maxZ, position.z));
  if (isBlocked(x, z)) return { ...AURALIS_START_POSITION };
  return { x, z };
}

export function createAuralisState() {
  return {
    position: { ...AURALIS_START_POSITION },
    quest: { id: AURALIS_QUEST_ID, accepted: false, completed: false },
    collectedShards: [],
    inventory: { nexusShards: 0, nexusEssence: 0 }
  };
}

/**
 * Restores a versioned local save. Invalid or incompatible data starts fresh.
 */
export function readAuralisSave(raw) {
  if (raw === null || raw === undefined || raw === '') {
    return { state: createAuralisState(), status: 'new' };
  }

  try {
    const save = typeof raw === 'string' ? JSON.parse(raw) : raw;
    if (!save || save.version !== AURALIS_SAVE_VERSION ||
        !save.position || !save.quest ||
        save.quest.id !== AURALIS_QUEST_ID ||
        typeof save.quest.accepted !== 'boolean' ||
        typeof save.quest.completed !== 'boolean' ||
        !Array.isArray(save.collectedShards)) {
      throw new Error('Unsupported Auralis save');
    }

    const validIds = new Set(AURALIS_SHARDS.map(shard => shard.id));
    if (save.collectedShards.some(id => !validIds.has(id))) {
      throw new Error('Unknown shard in Auralis save');
    }
    const collectedShards = [...new Set(save.collectedShards)];
    const accepted = save.quest.accepted;
    if ((!accepted && (collectedShards.length > 0 || save.quest.completed)) ||
        (save.quest.completed && collectedShards.length !== AURALIS_REQUIRED_SHARDS)) {
      throw new Error('Inconsistent Auralis quest save');
    }

    const completed = save.quest.completed;
    return {
      state: {
        position: restorePosition(save.position),
        quest: { id: AURALIS_QUEST_ID, accepted, completed },
        collectedShards,
        inventory: {
          nexusShards: collectedShards.length,
          nexusEssence: completed ? AURALIS_REWARD_ESSENCE : 0
        }
      },
      status: 'loaded'
    };
  } catch {
    return { state: createAuralisState(), status: 'invalid' };
  }
}

export function serializeAuralisSave(state) {
  const collectedShards = AURALIS_SHARDS
    .map(shard => shard.id)
    .filter(id => state.collectedShards.includes(id));
  const completed = Boolean(state.quest.completed);

  return JSON.stringify({
    version: AURALIS_SAVE_VERSION,
    position: restorePosition(state.position),
    quest: {
      id: AURALIS_QUEST_ID,
      accepted: Boolean(state.quest.accepted || completed),
      completed
    },
    collectedShards,
    inventory: {
      nexusShards: collectedShards.length,
      nexusEssence: completed ? AURALIS_REWARD_ESSENCE : 0
    }
  });
}

/**
 * Moves in world units per second, sliding along tree trunks and world bounds.
 */
export function moveAuralisPlayer(position, input, dt) {
  const current = restorePosition(position);
  const xInput = isFiniteNumber(input?.x) ? input.x : 0;
  const zInput = isFiniteNumber(input?.z) ? input.z : 0;
  const length = Math.hypot(xInput, zInput);
  if (!length) return current;

  const duration = Math.max(0, Math.min(isFiniteNumber(dt) ? dt : 0, 0.05));
  const speed = input?.sprint ? 6 : 3.3;
  const distance = duration * speed;
  const dx = xInput / length * distance;
  const dz = zInput / length * distance;
  let x = current.x;
  let z = current.z;
  const nextX = Math.max(AURALIS_BOUNDS.minX, Math.min(AURALIS_BOUNDS.maxX, x + dx));
  if (!isBlocked(nextX, z)) x = nextX;
  const nextZ = Math.max(AURALIS_BOUNDS.minZ, Math.min(AURALIS_BOUNDS.maxZ, z + dz));
  if (!isBlocked(x, nextZ)) z = nextZ;
  return { x, z };
}

/** Returns the nearest usable target, if one is within interaction range. */
export function getNearbyAuralisTarget(position, dragonPosition = AURALIS_DRAGON_POSITION, state = createAuralisState()) {
  const candidates = [{
    kind: 'dragon',
    id: 'auralis-dragon',
    x: dragonPosition.x,
    z: dragonPosition.z,
    radius: 3.8
  }];

  for (const shard of AURALIS_SHARDS) {
    if (!state.collectedShards.includes(shard.id)) candidates.push({ ...shard, kind: 'shard' });
  }

  const nearby = candidates
    .map(target => ({
      ...target,
      distance: Math.hypot(position.x - target.x, position.z - target.z)
    }))
    .filter(target => target.distance <= target.radius)
    .sort((a, b) => a.distance - b.distance);

  return nearby[0] || null;
}

/**
 * Applies one nearby interaction and returns a new state plus a UI event.
 */
export function interactWithAuralis(state, target) {
  const collectedShards = AURALIS_SHARDS
    .map(shard => shard.id)
    .filter(id => state.collectedShards.includes(id));
  const next = {
    ...state,
    quest: { ...state.quest },
    collectedShards,
    inventory: { ...state.inventory, nexusShards: collectedShards.length }
  };

  if (!target) return { state: next, event: 'out-of-range', changed: false };

  // Use world definitions, never coordinates or radii supplied by the caller.
  const worldTarget = target.kind === 'dragon' && target.id === 'auralis-dragon'
    ? { ...AURALIS_DRAGON_POSITION, radius: 3.8 }
    : target.kind === 'shard' && AURALIS_SHARDS.find(shard => shard.id === target.id);
  if (!worldTarget) return { state: next, event: 'invalid-target', changed: false };
  if (!isFiniteNumber(next.position?.x) || !isFiniteNumber(next.position?.z) ||
      Math.hypot(next.position.x - worldTarget.x, next.position.z - worldTarget.z) > worldTarget.radius) {
    return { state: next, event: 'out-of-range', changed: false };
  }

  if (target.kind === 'dragon' && target.id === 'auralis-dragon') {
    if (next.quest.completed) return { state: next, event: 'quest-complete', changed: false };
    if (!next.quest.accepted) {
      next.quest.accepted = true;
      return { state: next, event: 'quest-started', changed: true };
    }
    if (next.inventory.nexusShards < AURALIS_REQUIRED_SHARDS) {
      return { state: next, event: 'quest-needs-shards', changed: false };
    }

    next.quest.completed = true;
    next.inventory.nexusEssence = AURALIS_REWARD_ESSENCE;
    return { state: next, event: 'quest-completed', changed: true };
  }

  if (target.kind === 'shard' && AURALIS_SHARDS.some(shard => shard.id === target.id)) {
    if (!next.quest.accepted) return { state: next, event: 'quest-required', changed: false };
    if (next.collectedShards.includes(target.id)) return { state: next, event: 'shard-collected', changed: false };

    next.collectedShards.push(target.id);
    next.inventory.nexusShards = next.collectedShards.length;
    return { state: next, event: 'shard-collected', changed: true };
  }

  return { state: next, event: 'invalid-target', changed: false };
}
