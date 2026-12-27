/**
 * NexoMMORPG Slice N2 — Pure Action-Combat, Precision Overdrive & Dragon Boss Engine.
 * Zero DOM and zero Three.js dependencies; runs identically in Node ESM tests and browser clients.
 */

export const DODGE_CONFIG = Object.freeze({
  staminaCost: 20,
  cooldown: 1.15,
  iframeDuration: 0.42,
  distance: 4.5,
  perfectOverdriveGain: 22,
  perfectStaminaRefund: 12,
});

export const PARRY_CONFIG = Object.freeze({
  staminaCost: 10,
  cooldown: 1.4,
  windowDuration: 0.4,
  perfectOverdriveGain: 30,
  perfectStaminaRefund: 16,
  counterDamage: 36,
  counterStagger: 35,
});

export const OVERDRIVE_CONFIG = Object.freeze({
  maxGauge: 100,
  burstDuration: 10.0,
  damageMultiplier: 1.65,
  speedMultiplier: 1.25,
  critBonus: 0.35,
  outOfCombatDelay: 5.0,
  decayPerSecond: 6.0,
});

export const BOSS_PHASE_THRESHOLDS = Object.freeze([1.0, 0.65, 0.3]);

export const SKILL_HOTBAR = Object.freeze([
  Object.freeze({
    slot: 1,
    id: 'melee_strike',
    key: '1',
    name: 'Klingenschlag',
    type: 'melee',
    range: 4.5,
    radius: 0,
    baseDamage: 28,
    staminaCost: 8,
    energyCost: 0,
    cooldown: 0.65,
    overdriveGain: 10,
    stagger: 14,
  }),
  Object.freeze({
    slot: 2,
    id: 'ranged_bolt',
    key: '2',
    name: 'Aether-Bolzen',
    type: 'ranged',
    range: 18,
    radius: 0,
    baseDamage: 22,
    staminaCost: 0,
    energyCost: 12,
    cooldown: 1.1,
    overdriveGain: 8,
    stagger: 8,
  }),
  Object.freeze({
    slot: 3,
    id: 'cleave_arc',
    key: '3',
    name: 'Spaltbogen',
    type: 'aoe',
    range: 5.5,
    radius: 4.5,
    baseDamage: 44,
    staminaCost: 18,
    energyCost: 10,
    cooldown: 3.5,
    overdriveGain: 15,
    stagger: 24,
  }),
  Object.freeze({
    slot: 4,
    id: 'shield_guard',
    key: '4',
    name: 'Aegis-Parade',
    type: 'parry',
    range: 0,
    radius: 0,
    baseDamage: 0,
    staminaCost: 10,
    energyCost: 6,
    cooldown: 2.2,
    parryWindow: 0.45,
    overdriveGain: 0,
    stagger: 0,
  }),
  Object.freeze({
    slot: 5,
    id: 'mobility_dash',
    key: '5',
    name: 'Phasenschritt',
    type: 'dash',
    range: 7.5,
    radius: 2.5,
    baseDamage: 16,
    staminaCost: 16,
    energyCost: 8,
    cooldown: 3.0,
    iframeDuration: 0.38,
    overdriveGain: 6,
    stagger: 10,
  }),
  Object.freeze({
    slot: 6,
    id: 'overdrive_burst',
    key: '6',
    name: 'Overdrive-Nova',
    type: 'ultimate',
    range: 14,
    radius: 6.5,
    baseDamage: 95,
    staminaCost: 0,
    energyCost: 20,
    cooldown: 8.0,
    overdriveGain: 0,
    stagger: 45,
    requiresOverdrive: true,
  }),
]);

const RARITY_SCALING = Object.freeze({
  common: Object.freeze({ hp: 420, attack: 20, stagger: 80, tier: 1 }),
  rare: Object.freeze({ hp: 640, attack: 28, stagger: 100, tier: 2 }),
  epic: Object.freeze({ hp: 860, attack: 34, stagger: 120, tier: 3 }),
  legendary: Object.freeze({ hp: 1050, attack: 40, stagger: 135, tier: 4 }),
  mythic: Object.freeze({ hp: 1300, attack: 48, stagger: 150, tier: 5 }),
});

const MAX_EVENT_LOG = 32;

function clamp(value, min, max) {
  return Math.max(min, Math.min(max, value));
}

function distance2D(a, b) {
  return Math.hypot((a.x || 0) - (b.x || 0), (a.z || 0) - (b.z || 0));
}

function normalize2D(x, z) {
  const len = Math.hypot(x, z);
  if (len < 1e-6) return { x: 0, z: -1 };
  return { x: x / len, z: z / len };
}

function formatLabel(slug) {
  return String(slug || 'unknown')
    .split('_')
    .filter(Boolean)
    .map((part) => part.charAt(0).toUpperCase() + part.slice(1))
    .join(' ');
}

export function buildOverdriveProfiles(overdriveData) {
  const rawClasses = Array.isArray(overdriveData?.classes) ? overdriveData.classes : [];
  const rawModels = Array.isArray(overdriveData?.models) ? overdriveData.models : [];

  const classes = rawClasses.length
    ? rawClasses.map((entry) => ({
        id: String(entry.id),
        name: String(entry.name || entry.id),
        motif: String(entry.motif || 'focus'),
      }))
    : [{ id: 'Duelist', name: 'Duellant', motif: 'blades' }];

  const models = rawModels.map((entry) => ({
    id: String(entry.id),
    family: String(entry.family || 'nexo-v1'),
    style: String(entry.style || 'physical-procedural'),
    meshNode: String(entry.meshNode || 'species_overdrive'),
  }));

  return {
    schemaVersion: overdriveData?.schemaVersion ?? 1,
    scope: String(overdriveData?.scope || ''),
    classes,
    models,
  };
}

export function buildDragonCatalog(dragonsData) {
  const creatures = Array.isArray(dragonsData?.creatures)
    ? dragonsData.creatures
    : Array.isArray(dragonsData)
      ? dragonsData
      : [];

  return creatures.map((creature) => {
    const rarity = RARITY_SCALING[creature.rarity] ? creature.rarity : 'rare';
    const scale = RARITY_SCALING[rarity];
    const isBoss = Boolean(creature.bossCandidate || creature.role === 'raid_boss');
    const bossMultiplier = isBoss ? 1.25 : 1.0;
    const abilities =
      Array.isArray(creature.abilities) && creature.abilities.length
        ? creature.abilities.map(String)
        : ['claw_sweep', 'elemental_breath'];
    const evolutions =
      Array.isArray(creature.evolutions) && creature.evolutions.length
        ? creature.evolutions.map(String)
        : ['awakened', 'enraged', 'apex'];

    const primaryAbility = formatLabel(abilities[0]);
    const secondaryAbility = formatLabel(abilities[1] || abilities[0]);
    const apexAbility = formatLabel(evolutions[evolutions.length - 1]) + ' Nova';

    const maxHp = Math.round(scale.hp * bossMultiplier);
    const attackDamage = Math.round(scale.attack * (isBoss ? 1.15 : 1.0));
    const signatureLoot = String(creature.loot || creature.id + '_essence');
    const elementName = String(creature.element || 'aether');

    const phases = [
      {
        phase: 1,
        threshold: BOSS_PHASE_THRESHOLDS[0],
        label: 'Phase I',
        ability: abilities[0],
        abilityName: primaryAbility,
        telegraphDuration: 1.45,
        aoeRadius: 4.8,
        damageMultiplier: 1.0,
        recoverDuration: 1.6,
      },
      {
        phase: 2,
        threshold: BOSS_PHASE_THRESHOLDS[1],
        label: 'Phase II · Enraged',
        ability: abilities[1] || abilities[0],
        abilityName: secondaryAbility + ' Breath',
        telegraphDuration: 1.15,
        aoeRadius: 6.2,
        damageMultiplier: 1.35,
        recoverDuration: 1.2,
      },
      {
        phase: 3,
        threshold: BOSS_PHASE_THRESHOLDS[2],
        label: 'Phase III · Apex Nova',
        ability: creature.id + '_apex_nova',
        abilityName: apexAbility,
        telegraphDuration: 0.95,
        aoeRadius: 7.8,
        damageMultiplier: 1.7,
        recoverDuration: 0.95,
      },
    ];

    const lootTable = [
      {
        id: signatureLoot,
        name: formatLabel(signatureLoot),
        rarity,
        chance: 1.0,
        minQty: 1,
        maxQty: isBoss ? 2 : 1,
      },
      {
        id: elementName + '_overdrive_shard',
        name: formatLabel(elementName) + ' Overdrive Shard',
        rarity: scale.tier >= 4 ? 'epic' : 'rare',
        chance: 0.75,
        minQty: 1,
        maxQty: 3,
      },
      {
        id: creature.id + '_apex_crest',
        name: String(creature.name || creature.id) + ' Apex Crest',
        rarity: scale.tier >= 4 ? 'mythic' : 'legendary',
        chance: isBoss ? 0.5 : 0.25,
        minQty: 1,
        maxQty: 1,
      },
    ];

    return {
      id: String(creature.id),
      name: String(creature.name || creature.id),
      title: String(creature.title || 'World Dragon'),
      kind: String(creature.kind || 'dragon'),
      element: elementName,
      biome: String(creature.biome || 'auralis'),
      rarity,
      role: String(creature.role || 'boss'),
      colors: Array.isArray(creature.colors) ? creature.colors.map(String) : ['#d4b67b'],
      abilities,
      evolutions,
      loot: signatureLoot,
      bossCandidate: Boolean(creature.bossCandidate),
      mountCandidate: Boolean(creature.mountCandidate),
      isBoss,
      maxHp,
      attackDamage,
      maxStagger: scale.stagger,
      aggroRadius: isBoss ? 18 : 14,
      leashRadius: isBoss ? 34 : 26,
      attackRange: isBoss ? 7.5 : 5.5,
      moveSpeed: isBoss ? 4.4 : 3.8,
      phases,
      lootTable,
    };
  });
}

function pushEvent(state, event) {
  state.eventSeq += 1;
  const entry = {
    id: state.eventSeq,
    time: Number(state.time.toFixed(2)),
    ...event,
  };
  state.events.push(entry);
  if (state.events.length > MAX_EVENT_LOG) {
    state.events.splice(0, state.events.length - MAX_EVENT_LOG);
  }
  return entry;
}

function addOverdriveCharge(state, amount) {
  if (state.overdrive.active || amount <= 0) return;
  state.overdrive.gauge = clamp(
    state.overdrive.gauge + amount,
    0,
    state.overdrive.maxGauge,
  );
  state.overdrive.outOfCombatTimer = 0;
}

function addLootToInventory(state, drops) {
  for (const drop of drops) {
    const existing = state.inventory.find((item) => item.id === drop.id);
    if (existing) {
      existing.quantity += drop.quantity;
    } else {
      state.inventory.push({
        id: drop.id,
        name: drop.name,
        rarity: drop.rarity,
        quantity: drop.quantity,
      });
    }
  }
}

export function rollBossLoot(encounter, rng = Math.random) {
  const table = Array.isArray(encounter?.lootTable) ? encounter.lootTable : [];
  const drops = [];
  for (const entry of table) {
    const roll = entry.chance >= 1 ? 0 : rng();
    if (roll <= entry.chance) {
      const span = Math.max(0, (entry.maxQty ?? 1) - (entry.minQty ?? 1));
      const qty = (entry.minQty ?? 1) + (span > 0 ? Math.floor(rng() * (span + 1)) : 0);
      drops.push({
        id: entry.id,
        name: entry.name,
        rarity: entry.rarity,
        quantity: qty,
      });
    }
  }
  return drops;
}

export function createCombatState(options = {}) {
  const profiles = buildOverdriveProfiles(options.overdriveData);
  const catalog = buildDragonCatalog(options.dragonsData);
  const requestedStyle = options.classStyle || 'Duelist';
  const style =
    profiles.classes.find((c) => c.id === requestedStyle) ||
    profiles.classes[0] ||
    { id: 'Duelist', name: 'Duellant', motif: 'blades' };

  const startPos = options.position
    ? { x: Number(options.position.x) || 0, z: Number(options.position.z) || 0 }
    : { x: 0, z: 0 };

  return {
    time: 0,
    eventSeq: 0,
    profiles,
    catalog,
    skills: SKILL_HOTBAR,
    player: {
      hp: options.maxHp ?? 240,
      maxHp: options.maxHp ?? 240,
      stamina: options.maxStamina ?? 100,
      maxStamina: options.maxStamina ?? 100,
      staminaRegen: 18,
      energy: options.maxEnergy ?? 100,
      maxEnergy: options.maxEnergy ?? 100,
      energyRegen: 12,
      critChance: 0.15,
      position: startPos,
      facing: { x: 0, z: -1 },
      cooldowns: { 1: 0, 2: 0, 3: 0, 4: 0, 5: 0, 6: 0, dodge: 0, parry: 0 },
      iframeTimer: 0,
      parryTimer: 0,
      alive: true,
    },
    overdrive: {
      gauge: 0,
      maxGauge: OVERDRIVE_CONFIG.maxGauge,
      active: false,
      remaining: 0,
      duration: OVERDRIVE_CONFIG.burstDuration,
      damageMultiplier: 1.0,
      speedMultiplier: 1.0,
      critBonus: 0,
      outOfCombatTimer: 0,
      styleId: style.id,
      styleName: style.name,
      motif: style.motif,
    },
    encounter: null,
    events: [],
    inventory: [],
    stats: {
      hits: 0,
      crits: 0,
      dodges: 0,
      parries: 0,
      bossesDefeated: 0,
      totalDamage: 0,
    },
  };
}

export function setOverdriveStyle(state, styleId) {
  const match = state.profiles.classes.find((entry) => entry.id === styleId);
  if (!match) return { ok: false, reason: 'unknown_style' };
  state.overdrive.styleId = match.id;
  state.overdrive.styleName = match.name;
  state.overdrive.motif = match.motif;
  return { ok: true, style: match };
}

export function resetPlayer(state) {
  state.player.hp = state.player.maxHp;
  state.player.stamina = state.player.maxStamina;
  state.player.energy = state.player.maxEnergy;
  state.player.iframeTimer = 0;
  state.player.parryTimer = 0;
  state.player.alive = true;
  for (const key of Object.keys(state.player.cooldowns)) {
    state.player.cooldowns[key] = 0;
  }
  return { ok: true };
}

export function spawnEncounter(state, creatureOrId, options = {}) {
  let blueprint = null;
  if (typeof creatureOrId === 'string') {
    blueprint = state.catalog.find((entry) => entry.id === creatureOrId) || null;
  } else if (creatureOrId && typeof creatureOrId === 'object') {
    if (Array.isArray(creatureOrId.phases)) {
      blueprint = creatureOrId;
    } else {
      blueprint = buildDragonCatalog([creatureOrId])[0];
    }
  }

  if (!blueprint) {
    return { ok: false, reason: 'unknown_encounter' };
  }

  const spawnPosition = options.position
    ? { x: Number(options.position.x) || 0, z: Number(options.position.z) || 0 }
    : {
        x: state.player.position.x,
        z: state.player.position.z - (options.distance ?? 10),
      };

  const encounter = {
    id: blueprint.id,
    name: blueprint.name,
    title: blueprint.title,
    kind: blueprint.kind,
    element: blueprint.element,
    biome: blueprint.biome,
    rarity: blueprint.rarity,
    role: blueprint.role,
    colors: [...blueprint.colors],
    isBoss: blueprint.isBoss,
    hp: options.hp ?? blueprint.maxHp,
    maxHp: blueprint.maxHp,
    stagger: 0,
    maxStagger: blueprint.maxStagger,
    staggeredTimer: 0,
    phase: 1,
    phases: blueprint.phases.map((p) => ({ ...p })),
    aiState: options.initialAiState || 'patrol',
    spawnPosition: { ...spawnPosition },
    position: { ...spawnPosition },
    patrolAngle: 0,
    aggroRadius: options.aggroRadius ?? blueprint.aggroRadius,
    leashRadius: options.leashRadius ?? blueprint.leashRadius,
    attackRange: options.attackRange ?? blueprint.attackRange,
    moveSpeed: blueprint.moveSpeed,
    attackDamage: blueprint.attackDamage,
    telegraph: null,
    recoverTimer: 0,
    attackCooldown: 0,
    lootTable: blueprint.lootTable.map((l) => ({ ...l })),
    droppedLoot: null,
  };

  state.encounter = encounter;
  const event = pushEvent(state, {
    type: 'encounter_spawn',
    targetId: encounter.id,
    message:
      encounter.name +
      ' · ' +
      encounter.title +
      ' (' +
      encounter.element.toUpperCase() +
      ') herausgefordert.',
  });

  return { ok: true, encounter, event };
}

function getPhaseForHpRatio(encounter) {
  const ratio = encounter.maxHp > 0 ? encounter.hp / encounter.maxHp : 0;
  if (ratio <= BOSS_PHASE_THRESHOLDS[2]) return 3;
  if (ratio <= BOSS_PHASE_THRESHOLDS[1]) return 2;
  return 1;
}

function applyDamageToEncounter(state, rawDamage, staggerAmount, options = {}) {
  const enc = state.encounter;
  if (!enc || enc.aiState === 'defeated') return null;

  const rng = options.rng || Math.random;
  const effectiveCritChance = clamp(
    state.player.critChance + state.overdrive.critBonus,
    0,
    1,
  );
  const isCrit = options.forceCrit ?? rng() < effectiveCritChance;
  const critMultiplier = isCrit ? 1.5 : 1.0;
  const staggeredMultiplier = enc.aiState === 'staggered' ? 1.25 : 1.0;
  const finalDamage = Math.max(
    1,
    Math.round(
      rawDamage * state.overdrive.damageMultiplier * critMultiplier * staggeredMultiplier,
    ),
  );

  enc.hp = Math.max(0, enc.hp - finalDamage);
  state.stats.hits += 1;
  state.stats.totalDamage += finalDamage;
  if (isCrit) state.stats.crits += 1;
  state.overdrive.outOfCombatTimer = 0;

  if (enc.aiState === 'patrol') {
    enc.aiState = 'aggro';
  }

  const events = [];
  events.push(
    pushEvent(state, {
      type: isCrit ? 'crit' : 'hit',
      targetId: enc.id,
      amount: finalDamage,
      critical: isCrit,
      skillId: options.skillId || null,
      message:
        (options.skillName || 'Angriff') +
        ' trifft ' +
        enc.name +
        ' fuer ' +
        finalDamage +
        (isCrit ? ' KRIT' : '') +
        '.',
    }),
  );

  if (enc.hp > 0 && staggerAmount > 0 && enc.aiState !== 'staggered') {
    enc.stagger = Math.min(enc.maxStagger, enc.stagger + staggerAmount);
    if (enc.stagger >= enc.maxStagger) {
      enc.stagger = 0;
      enc.aiState = 'staggered';
      enc.staggeredTimer = 3.0;
      enc.telegraph = null;
      events.push(
        pushEvent(state, {
          type: 'stagger',
          targetId: enc.id,
          message: enc.name + ' wurde taumelnd unterbrochen.',
        }),
      );
    }
  }

  if (enc.hp > 0) {
    const nextPhase = getPhaseForHpRatio(enc);
    if (nextPhase > enc.phase) {
      enc.phase = nextPhase;
      const phaseConfig = enc.phases[nextPhase - 1];
      events.push(
        pushEvent(state, {
          type: 'phase_shift',
          targetId: enc.id,
          phase: nextPhase,
          message:
            enc.name +
            ' tritt in ' +
            phaseConfig.label +
            ' ein (' +
            phaseConfig.abilityName +
            ').',
        }),
      );
    }
  } else {
    enc.aiState = 'defeated';
    enc.telegraph = null;
    state.stats.bossesDefeated += 1;
    const loot = rollBossLoot(enc, rng);
    enc.droppedLoot = loot;
    addLootToInventory(state, loot);

    events.push(
      pushEvent(state, {
        type: 'boss_defeated',
        targetId: enc.id,
        message: enc.name + ' · ' + enc.title + ' besiegt!',
      }),
    );

    if (loot.length) {
      const summary = loot.map((item) => item.quantity + 'x ' + item.name).join(', ');
      events.push(
        pushEvent(state, {
          type: 'loot',
          targetId: enc.id,
          loot,
          message: 'Beute erhalten: ' + summary + '.',
        }),
      );
    }
  }

  return { damage: finalDamage, critical: isCrit, events };
}

export function triggerDodge(state, direction = null) {
  if (!state.player.alive) return { ok: false, reason: 'player_defeated' };
  if (state.player.cooldowns.dodge > 0) {
    return { ok: false, reason: 'on_cooldown', remaining: state.player.cooldowns.dodge };
  }
  if (state.player.stamina < DODGE_CONFIG.staminaCost) {
    return { ok: false, reason: 'insufficient_stamina' };
  }

  state.player.stamina -= DODGE_CONFIG.staminaCost;
  state.player.cooldowns.dodge = DODGE_CONFIG.cooldown / state.overdrive.speedMultiplier;
  state.player.iframeTimer = Math.max(state.player.iframeTimer, DODGE_CONFIG.iframeDuration);
  state.overdrive.outOfCombatTimer = 0;

  if (direction && (direction.x || direction.z)) {
    const dir = normalize2D(direction.x, direction.z);
    state.player.facing = dir;
    state.player.position = {
      x: state.player.position.x + dir.x * DODGE_CONFIG.distance,
      z: state.player.position.z + dir.z * DODGE_CONFIG.distance,
    };
  }

  const event = pushEvent(state, {
    type: 'dodge',
    message: 'Ausweichrolle aktiv (Unverwundbarkeit).',
  });
  return { ok: true, event };
}

export function triggerParry(state, windowOverride = null) {
  if (!state.player.alive) return { ok: false, reason: 'player_defeated' };
  if (state.player.cooldowns.parry > 0) {
    return { ok: false, reason: 'on_cooldown', remaining: state.player.cooldowns.parry };
  }
  if (state.player.stamina < PARRY_CONFIG.staminaCost) {
    return { ok: false, reason: 'insufficient_stamina' };
  }

  state.player.stamina -= PARRY_CONFIG.staminaCost;
  state.player.cooldowns.parry = PARRY_CONFIG.cooldown / state.overdrive.speedMultiplier;
  state.player.parryTimer = Math.max(
    state.player.parryTimer,
    windowOverride ?? PARRY_CONFIG.windowDuration,
  );
  state.overdrive.outOfCombatTimer = 0;

  const event = pushEvent(state, {
    type: 'parry_stance',
    message: 'Parade-Fenster aktiv.',
  });
  return { ok: true, event };
}

export function activateOverdrive(state) {
  if (!state.player.alive) return { ok: false, reason: 'player_defeated' };
  if (state.overdrive.active) return { ok: false, reason: 'already_active' };
  if (state.overdrive.gauge < state.overdrive.maxGauge) {
    return { ok: false, reason: 'gauge_not_full', gauge: state.overdrive.gauge };
  }

  state.overdrive.active = true;
  state.overdrive.remaining = state.overdrive.duration;
  state.overdrive.damageMultiplier = OVERDRIVE_CONFIG.damageMultiplier;
  state.overdrive.speedMultiplier = OVERDRIVE_CONFIG.speedMultiplier;
  state.overdrive.critBonus = OVERDRIVE_CONFIG.critBonus;
  state.overdrive.outOfCombatTimer = 0;

  const event = pushEvent(state, {
    type: 'overdrive_start',
    message: 'Praezisions-Overdrive (' + state.overdrive.styleName + ') aktiviert!',
  });
  return { ok: true, event };
}

export function executeSkill(state, slotNumber, options = {}) {
  if (!state.player.alive) return { ok: false, reason: 'player_defeated' };
  const skill = SKILL_HOTBAR.find((entry) => entry.slot === Number(slotNumber));
  if (!skill) return { ok: false, reason: 'invalid_slot' };

  const cd = state.player.cooldowns[skill.slot] || 0;
  if (cd > 0) return { ok: false, reason: 'on_cooldown', remaining: cd };
  if (state.player.stamina < skill.staminaCost) {
    return { ok: false, reason: 'insufficient_stamina' };
  }
  if (state.player.energy < skill.energyCost) {
    return { ok: false, reason: 'insufficient_energy' };
  }

  if (skill.requiresOverdrive) {
    if (!state.overdrive.active && state.overdrive.gauge < state.overdrive.maxGauge) {
      return { ok: false, reason: 'overdrive_not_ready', gauge: state.overdrive.gauge };
    }
  }

  const enc = state.encounter;
  const isDamageSkill = skill.baseDamage > 0;
  if (isDamageSkill && skill.type !== 'dash') {
    if (!enc || enc.aiState === 'defeated') {
      return { ok: false, reason: 'no_active_target' };
    }
    const dist = distance2D(state.player.position, enc.position);
    if (dist > skill.range) {
      return { ok: false, reason: 'out_of_range', distance: dist, range: skill.range };
    }
  }

  state.player.stamina -= skill.staminaCost;
  state.player.energy -= skill.energyCost;
  state.player.cooldowns[skill.slot] = skill.cooldown / state.overdrive.speedMultiplier;
  state.overdrive.outOfCombatTimer = 0;

  if (skill.type === 'parry') {
    state.player.parryTimer = Math.max(
      state.player.parryTimer,
      skill.parryWindow || PARRY_CONFIG.windowDuration,
    );
    const event = pushEvent(state, {
      type: 'parry_stance',
      skillId: skill.id,
      message: skill.name + ' bereit.',
    });
    return { ok: true, skill, event };
  }

  if (skill.requiresOverdrive && !state.overdrive.active) {
    activateOverdrive(state);
  }

  if (skill.type === 'dash') {
    state.player.iframeTimer = Math.max(
      state.player.iframeTimer,
      skill.iframeDuration || 0.35,
    );
    let dir = state.player.facing;
    if (enc && enc.aiState !== 'defeated') {
      dir = normalize2D(
        enc.position.x - state.player.position.x,
        enc.position.z - state.player.position.z,
      );
      state.player.facing = dir;
    }
    const stepDist =
      enc && enc.aiState !== 'defeated'
        ? Math.min(skill.range, Math.max(0, distance2D(state.player.position, enc.position) - 2.0))
        : skill.range * 0.6;
    state.player.position = {
      x: state.player.position.x + dir.x * stepDist,
      z: state.player.position.z + dir.z * stepDist,
    };

    if (enc && enc.aiState !== 'defeated') {
      const postDist = distance2D(state.player.position, enc.position);
      if (postDist <= skill.radius + 2.0) {
        addOverdriveCharge(state, skill.overdriveGain);
        const hit = applyDamageToEncounter(state, skill.baseDamage, skill.stagger, {
          ...options,
          skillId: skill.id,
          skillName: skill.name,
        });
        return { ok: true, skill, hit };
      }
    }

    const event = pushEvent(state, {
      type: 'dodge',
      skillId: skill.id,
      message: skill.name + ' ausgefuehrt.',
    });
    return { ok: true, skill, event };
  }

  addOverdriveCharge(state, skill.overdriveGain);
  const hit = applyDamageToEncounter(state, skill.baseDamage, skill.stagger, {
    ...options,
    skillId: skill.id,
    skillName: skill.name,
  });
  return { ok: true, skill, hit };
}

function resolveTelegraphAttack(state, enc, rng) {
  const tg = enc.telegraph;
  enc.telegraph = null;
  if (!tg) return;

  const distToCenter = distance2D(state.player.position, tg.center);
  if (distToCenter > tg.radius) {
    pushEvent(state, {
      type: 'dodge',
      targetId: enc.id,
      message: tg.label + ' ausgewichen (ausserhalb des AoE-Radius).',
    });
    return;
  }

  if (state.player.parryTimer > 0) {
    state.player.parryTimer = 0;
    state.player.stamina = Math.min(
      state.player.maxStamina,
      state.player.stamina + PARRY_CONFIG.perfectStaminaRefund,
    );
    state.stats.parries += 1;
    addOverdriveCharge(state, PARRY_CONFIG.perfectOverdriveGain);
    pushEvent(state, {
      type: 'parry',
      targetId: enc.id,
      message:
        'Perfekte Parade gegen ' +
        tg.label +
        '! +' +
        PARRY_CONFIG.perfectOverdriveGain +
        '% Overdrive.',
    });
    applyDamageToEncounter(state, PARRY_CONFIG.counterDamage, PARRY_CONFIG.counterStagger, {
      rng,
      skillId: 'perfect_parry_counter',
      skillName: 'Parade-Konter',
    });
    return;
  }

  if (state.player.iframeTimer > 0) {
    state.player.stamina = Math.min(
      state.player.maxStamina,
      state.player.stamina + DODGE_CONFIG.perfectStaminaRefund,
    );
    state.stats.dodges += 1;
    addOverdriveCharge(state, DODGE_CONFIG.perfectOverdriveGain);
    pushEvent(state, {
      type: 'dodge',
      targetId: enc.id,
      message:
        'Perfektes Ausweichen gegen ' +
        tg.label +
        '! +' +
        DODGE_CONFIG.perfectOverdriveGain +
        '% Overdrive.',
    });
    return;
  }

  state.player.hp = Math.max(0, state.player.hp - tg.damage);
  state.overdrive.outOfCombatTimer = 0;
  pushEvent(state, {
    type: 'enemy_hit',
    targetId: enc.id,
    amount: tg.damage,
    message: enc.name + ' trifft mit ' + tg.label + ' fuer ' + tg.damage + ' Schaden.',
  });

  if (state.player.hp <= 0) {
    state.player.alive = false;
    pushEvent(state, {
      type: 'player_defeated',
      targetId: enc.id,
      message: 'Reisender gefallen. Reset startet einen neuen Versuch.',
    });
  }
}

export function stepCombat(state, dt, options = {}) {
  const step = clamp(Number(dt) || 0, 0, 0.25);
  if (step <= 0) return state;

  const rng = options.rng || Math.random;
  state.time += step;

  if (options.playerPosition) {
    state.player.position = {
      x: Number(options.playerPosition.x) || 0,
      z: Number(options.playerPosition.z) || 0,
    };
  }

  for (const key of Object.keys(state.player.cooldowns)) {
    if (state.player.cooldowns[key] > 0) {
      state.player.cooldowns[key] = Math.max(0, state.player.cooldowns[key] - step);
    }
  }
  if (state.player.iframeTimer > 0) {
    state.player.iframeTimer = Math.max(0, state.player.iframeTimer - step);
  }
  if (state.player.parryTimer > 0) {
    state.player.parryTimer = Math.max(0, state.player.parryTimer - step);
  }

  if (state.player.alive) {
    const regenBoost = state.overdrive.active ? 1.25 : 1.0;
    state.player.stamina = Math.min(
      state.player.maxStamina,
      state.player.stamina + state.player.staminaRegen * regenBoost * step,
    );
    state.player.energy = Math.min(
      state.player.maxEnergy,
      state.player.energy + state.player.energyRegen * regenBoost * step,
    );
  }

  if (state.overdrive.active) {
    state.overdrive.remaining = Math.max(0, state.overdrive.remaining - step);
    state.overdrive.gauge =
      (state.overdrive.remaining / state.overdrive.duration) * state.overdrive.maxGauge;
    if (state.overdrive.remaining <= 0) {
      state.overdrive.active = false;
      state.overdrive.gauge = 0;
      state.overdrive.damageMultiplier = 1.0;
      state.overdrive.speedMultiplier = 1.0;
      state.overdrive.critBonus = 0;
      pushEvent(state, {
        type: 'overdrive_end',
        message: 'Praezisions-Overdrive abgeklungen.',
      });
    }
  } else {
    state.overdrive.outOfCombatTimer += step;
    if (
      state.overdrive.outOfCombatTimer >= OVERDRIVE_CONFIG.outOfCombatDelay &&
      state.overdrive.gauge > 0
    ) {
      state.overdrive.gauge = Math.max(
        0,
        state.overdrive.gauge - OVERDRIVE_CONFIG.decayPerSecond * step,
      );
    }
  }

  const enc = state.encounter;
  if (!enc || enc.aiState === 'defeated') return state;

  if (enc.attackCooldown > 0) {
    enc.attackCooldown = Math.max(0, enc.attackCooldown - step);
  }

  const distToPlayer = distance2D(enc.position, state.player.position);
  const distToSpawn = distance2D(enc.position, enc.spawnPosition);

  if (enc.aiState === 'staggered') {
    enc.staggeredTimer = Math.max(0, enc.staggeredTimer - step);
    if (enc.staggeredTimer <= 0) {
      enc.aiState = state.player.alive ? 'aggro' : 'leash';
    }
    return state;
  }

  if (enc.aiState === 'leash') {
    enc.telegraph = null;
    if (distToSpawn <= 1.2) {
      enc.position = { ...enc.spawnPosition };
      enc.hp = enc.maxHp;
      enc.stagger = 0;
      enc.phase = 1;
      enc.aiState = 'patrol';
      pushEvent(state, {
        type: 'leash_reset',
        targetId: enc.id,
        message: enc.name + ' kehrt zum Ausgangspunkt zurueck.',
      });
    } else {
      const dir = normalize2D(
        enc.spawnPosition.x - enc.position.x,
        enc.spawnPosition.z - enc.position.z,
      );
      const move = Math.min(distToSpawn, enc.moveSpeed * 1.8 * step);
      enc.position = {
        x: enc.position.x + dir.x * move,
        z: enc.position.z + dir.z * move,
      };
      enc.hp = Math.min(enc.maxHp, enc.hp + enc.maxHp * 0.25 * step);
    }
    return state;
  }

  if (enc.aiState === 'patrol') {
    enc.patrolAngle = (enc.patrolAngle + step * 0.6) % (Math.PI * 2);
    enc.position = {
      x: enc.spawnPosition.x + Math.cos(enc.patrolAngle) * 2.5,
      z: enc.spawnPosition.z + Math.sin(enc.patrolAngle) * 2.5,
    };
    if (state.player.alive && distToPlayer <= enc.aggroRadius) {
      enc.aiState = 'aggro';
      state.overdrive.outOfCombatTimer = 0;
    }
    return state;
  }

  if (!state.player.alive || distToSpawn > enc.leashRadius || distToPlayer > enc.leashRadius) {
    enc.aiState = 'leash';
    enc.telegraph = null;
    return state;
  }

  if (enc.aiState === 'aggro') {
    state.overdrive.outOfCombatTimer = 0;
    if (distToPlayer <= enc.attackRange && enc.attackCooldown <= 0) {
      const phaseCfg = enc.phases[enc.phase - 1] || enc.phases[0];
      enc.aiState = 'telegraph';
      enc.telegraph = {
        ability: phaseCfg.ability,
        label: phaseCfg.abilityName,
        center: { ...state.player.position },
        radius: phaseCfg.aoeRadius,
        duration: phaseCfg.telegraphDuration,
        remaining: phaseCfg.telegraphDuration,
        damage: Math.round(enc.attackDamage * phaseCfg.damageMultiplier),
        phase: enc.phase,
      };
      pushEvent(state, {
        type: 'telegraph',
        targetId: enc.id,
        phase: enc.phase,
        message:
          'Achtung: ' +
          enc.name +
          ' laedt ' +
          phaseCfg.abilityName +
          ' (' +
          phaseCfg.telegraphDuration.toFixed(1) +
          's)!',
      });
    } else if (distToPlayer > enc.attackRange * 0.85) {
      const dir = normalize2D(
        state.player.position.x - enc.position.x,
        state.player.position.z - enc.position.z,
      );
      const speed = enc.moveSpeed * (enc.phase === 3 ? 1.25 : enc.phase === 2 ? 1.1 : 1.0);
      const move = Math.min(distToPlayer - enc.attackRange * 0.8, speed * step);
      enc.position = {
        x: enc.position.x + dir.x * Math.max(0, move),
        z: enc.position.z + dir.z * Math.max(0, move),
      };
    }
    return state;
  }

  if (enc.aiState === 'telegraph') {
    state.overdrive.outOfCombatTimer = 0;
    if (!enc.telegraph) {
      enc.aiState = 'aggro';
      return state;
    }
    enc.telegraph.remaining = Math.max(0, enc.telegraph.remaining - step);
    if (enc.telegraph.remaining <= 0) {
      enc.aiState = 'attack';
      resolveTelegraphAttack(state, enc, rng);
      const phaseCfg = enc.phases[enc.phase - 1] || enc.phases[0];
      enc.aiState = 'recover';
      enc.recoverTimer = phaseCfg.recoverDuration;
      enc.attackCooldown = phaseCfg.recoverDuration * 0.75;
    }
    return state;
  }

  if (enc.aiState === 'recover') {
    enc.recoverTimer = Math.max(0, enc.recoverTimer - step);
    if (enc.recoverTimer <= 0) {
      enc.aiState = 'aggro';
    }
  }

  return state;
}
