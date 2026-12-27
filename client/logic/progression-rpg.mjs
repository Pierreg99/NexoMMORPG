/**
 * NexoMMORPG Slice N3 — Pure DOM-/Three.js-free RPG Progression Engine.
 * Covers Level/XP/Stats/Talents, Inventory & Equipment, Quests & Bounties,
 * Crafting & Upgrade Workbench, and Versioned Local Save (schemaVersion: 1).
 */

export const RPG_SAVE_SCHEMA_VERSION = 1;
export const RPG_SAVE_STORAGE_KEY = 'nexo.rpg.progression.v1';
export const RPG_MAX_INVENTORY_SLOTS = 24;
export const RPG_MAX_LEVEL = 50;
export const RPG_MAX_UPGRADE_TIER = 5;
export const RPG_MAX_SAVE_BYTES = 131072;

export const kRpgRarities = Object.freeze([
  'common',
  'uncommon',
  'rare',
  'epic',
  'legendary'
]);

export const kRpgEquipmentSlots = Object.freeze([
  'weapon',
  'armor',
  'cloak',
  'ring',
  'relic'
]);

export const kRpgItemCatalog = Object.freeze({
  blade_auralis_recruit: Object.freeze({
    id: 'blade_auralis_recruit',
    name: 'Auralis Recruit Blade',
    category: 'equipment',
    slot: 'weapon',
    rarity: 'common',
    stackable: false,
    maxStack: 1,
    stats: Object.freeze({ attack: 8, critChance: 0.02 }),
    description: 'Balanced steel forged at Portal Plaza.'
  }),
  spear_frostspire: Object.freeze({
    id: 'spear_frostspire',
    name: 'Frostspire Glacial Spear',
    category: 'equipment',
    slot: 'weapon',
    rarity: 'uncommon',
    stackable: false,
    maxStack: 1,
    stats: Object.freeze({ attack: 14, defense: 4 }),
    description: 'Rime-tempered polearm from the Glacial Observatory.'
  }),
  greatsword_emberforge: Object.freeze({
    id: 'greatsword_emberforge',
    name: 'Emberforge Ashblade',
    category: 'equipment',
    slot: 'weapon',
    rarity: 'rare',
    stackable: false,
    maxStack: 1,
    stats: Object.freeze({ attack: 24, critChance: 0.06, overdriveGain: 0.1 }),
    description: 'Quenched in Ash Cathedral magma vents.'
  }),
  scepter_astraeon: Object.freeze({
    id: 'scepter_astraeon',
    name: 'Astraeon Starwarden Scepter',
    category: 'equipment',
    slot: 'weapon',
    rarity: 'legendary',
    stackable: false,
    maxStack: 1,
    stats: Object.freeze({ attack: 38, critChance: 0.1, overdriveGain: 0.25 }),
    description: 'Resonates with Celestial Reaches starlight.'
  }),
  tunic_whisperwood: Object.freeze({
    id: 'tunic_whisperwood',
    name: 'Whisperwood Ranger Tunic',
    category: 'equipment',
    slot: 'armor',
    rarity: 'common',
    stackable: false,
    maxStack: 1,
    stats: Object.freeze({ maxHp: 30, defense: 6 }),
    description: 'Woven bark-cloth worn along Whisperwood Trail.'
  }),
  plate_terragon: Object.freeze({
    id: 'plate_terragon',
    name: 'Terragon Stoneback Plate',
    category: 'equipment',
    slot: 'armor',
    rarity: 'uncommon',
    stackable: false,
    maxStack: 1,
    stats: Object.freeze({ maxHp: 65, defense: 12 }),
    description: 'Reinforced with geo-crystal scales from Auralis Basin.'
  }),
  mail_cryovar: Object.freeze({
    id: 'mail_cryovar',
    name: 'Cryovar Frosthorn Mail',
    category: 'equipment',
    slot: 'armor',
    rarity: 'rare',
    stackable: false,
    maxStack: 1,
    stats: Object.freeze({ maxHp: 110, defense: 20 }),
    description: 'Interlocking frost-rune links built for peak blizzards.'
  }),
  aegis_nyxflame: Object.freeze({
    id: 'aegis_nyxflame',
    name: 'Nyxflame Rosefire Aegis',
    category: 'equipment',
    slot: 'armor',
    rarity: 'epic',
    stackable: false,
    maxStack: 1,
    stats: Object.freeze({ maxHp: 175, defense: 30, overdriveGain: 0.12 }),
    description: 'Soulfire-tempered cuirass from the Flame Gate.'
  }),
  cloak_portal_scout: Object.freeze({
    id: 'cloak_portal_scout',
    name: 'Portal Scout Cloak',
    category: 'equipment',
    slot: 'cloak',
    rarity: 'common',
    stackable: false,
    maxStack: 1,
    stats: Object.freeze({ defense: 4, speed: 0.4 }),
    description: 'Standard expedition mantle for Nexus travelers.'
  }),
  mantle_tideglass: Object.freeze({
    id: 'mantle_tideglass',
    name: 'Tideglass Coral Mantle',
    category: 'equipment',
    slot: 'cloak',
    rarity: 'rare',
    stackable: false,
    maxStack: 1,
    stats: Object.freeze({ maxHp: 40, defense: 10, speed: 0.9 }),
    description: 'Spun with Moon Pool mist and aqua-pearl threads.'
  }),
  shroud_umbral: Object.freeze({
    id: 'shroud_umbral',
    name: 'Umbral Mire Shroud',
    category: 'equipment',
    slot: 'cloak',
    rarity: 'epic',
    stackable: false,
    maxStack: 1,
    stats: Object.freeze({ defense: 14, speed: 1.2, critChance: 0.07 }),
    description: 'Duskscale weave from Mirror Marsh.'
  }),
  band_sunscar: Object.freeze({
    id: 'band_sunscar',
    name: 'Sunscar Storm Band',
    category: 'equipment',
    slot: 'ring',
    rarity: 'uncommon',
    stackable: false,
    maxStack: 1,
    stats: Object.freeze({ attack: 6, critChance: 0.04 }),
    description: 'Conducts Thunder Spire static into every strike.'
  }),
  signet_voltaryn: Object.freeze({
    id: 'signet_voltaryn',
    name: 'Voltaryn Stormpiercer Signet',
    category: 'equipment',
    slot: 'ring',
    rarity: 'rare',
    stackable: false,
    maxStack: 1,
    stats: Object.freeze({ attack: 12, critChance: 0.07, overdriveGain: 0.15 }),
    description: 'Etched in stormglass harvested in Sunscar Expanse.'
  }),
  charm_heartroot: Object.freeze({
    id: 'charm_heartroot',
    name: 'Heartroot Grove Charm',
    category: 'equipment',
    slot: 'relic',
    rarity: 'uncommon',
    stackable: false,
    maxStack: 1,
    stats: Object.freeze({ maxHp: 50, overdriveGain: 0.08 }),
    description: 'Carved from Verdant Canopy elderwood.'
  }),
  sigil_celestial_star: Object.freeze({
    id: 'sigil_celestial_star',
    name: 'Celestial Starfall Sigil',
    category: 'equipment',
    slot: 'relic',
    rarity: 'legendary',
    stackable: false,
    maxStack: 1,
    stats: Object.freeze({
      maxHp: 120,
      attack: 16,
      defense: 12,
      critChance: 0.08,
      overdriveGain: 0.25
    }),
    description: 'Relic of the Starfall Observatory.'
  }),
  potion_hp: Object.freeze({
    id: 'potion_hp',
    name: 'Auralis Healing Draught',
    category: 'consumable',
    slot: null,
    rarity: 'common',
    stackable: true,
    maxStack: 20,
    effect: Object.freeze({ type: 'heal_hp', amount: 80 }),
    description: 'Restores 80 HP immediately.'
  }),
  tonic_stamina: Object.freeze({
    id: 'tonic_stamina',
    name: 'Whisperwood Stamina Tonic',
    category: 'consumable',
    slot: null,
    rarity: 'uncommon',
    stackable: true,
    maxStack: 20,
    effect: Object.freeze({ type: 'restore_stamina', amount: 50 }),
    description: 'Restores 50 Stamina for sustained sprinting and dodging.'
  }),
  elixir_overdrive: Object.freeze({
    id: 'elixir_overdrive',
    name: 'Sunscar Overdrive Elixir',
    category: 'consumable',
    slot: null,
    rarity: 'rare',
    stackable: true,
    maxStack: 20,
    effect: Object.freeze({ type: 'charge_overdrive', amount: 45 }),
    description: 'Charges Precision Overdrive by 45%.'
  }),
  aether_shard: Object.freeze({
    id: 'aether_shard',
    name: 'Aether Shard',
    category: 'material',
    slot: null,
    rarity: 'common',
    stackable: true,
    maxStack: 99,
    description: 'Crystallized Nexus energy found across Auralis Basin.'
  }),
  dragon_scale: Object.freeze({
    id: 'dragon_scale',
    name: 'Tempered Dragon Scale',
    category: 'material',
    slot: null,
    rarity: 'rare',
    stackable: true,
    maxStack: 99,
    description: 'Dense scale prized for masterwork armor and upgrades.'
  }),
  sun_ore: Object.freeze({
    id: 'sun_ore',
    name: 'Sunscar Ore',
    category: 'material',
    slot: null,
    rarity: 'uncommon',
    stackable: true,
    maxStack: 99,
    description: 'Radiant metal mined between Emberforge and Sunscar.'
  }),
  rune_thread: Object.freeze({
    id: 'rune_thread',
    name: 'Celestial Rune Thread',
    category: 'material',
    slot: null,
    rarity: 'uncommon',
    stackable: true,
    maxStack: 99,
    description: 'Luminous filament used for mantles and relic bindings.'
  })
});

export const kRpgTalentCatalog = Object.freeze({
  vanguard_iron_skin: Object.freeze({
    id: 'vanguard_iron_skin',
    name: 'Iron Skin',
    path: 'vanguard',
    maxRank: 3,
    requires: Object.freeze([]),
    bonusesPerRank: Object.freeze({ maxHp: 25, defense: 4 }),
    description: 'Hardens vitality and physical resilience.'
  }),
  vanguard_blade_mastery: Object.freeze({
    id: 'vanguard_blade_mastery',
    name: 'Blade Mastery',
    path: 'vanguard',
    maxRank: 3,
    requires: Object.freeze([Object.freeze({ talentId: 'vanguard_iron_skin', minRank: 1 })]),
    bonusesPerRank: Object.freeze({ attack: 6, critChance: 0.02 }),
    description: 'Sharpens weapon precision and strike power.'
  }),
  vanguard_titan_guard: Object.freeze({
    id: 'vanguard_titan_guard',
    name: 'Titan Guard',
    path: 'vanguard',
    maxRank: 2,
    requires: Object.freeze([Object.freeze({ talentId: 'vanguard_blade_mastery', minRank: 2 })]),
    bonusesPerRank: Object.freeze({ maxHp: 75, defense: 12 }),
    description: 'Unbreakable stance forged against dragon bosses.'
  }),
  arcanist_aether_flow: Object.freeze({
    id: 'arcanist_aether_flow',
    name: 'Aether Flow',
    path: 'arcanist',
    maxRank: 3,
    requires: Object.freeze([]),
    bonusesPerRank: Object.freeze({ attack: 4, overdriveGain: 0.08 }),
    description: 'Channels Nexus currents to accelerate Overdrive.'
  }),
  arcanist_starfire_focus: Object.freeze({
    id: 'arcanist_starfire_focus',
    name: 'Starfire Focus',
    path: 'arcanist',
    maxRank: 3,
    requires: Object.freeze([Object.freeze({ talentId: 'arcanist_aether_flow', minRank: 1 })]),
    bonusesPerRank: Object.freeze({ attack: 8, critChance: 0.04 }),
    description: 'Concentrates astral force into critical bursts.'
  }),
  arcanist_nexus_surge: Object.freeze({
    id: 'arcanist_nexus_surge',
    name: 'Nexus Surge',
    path: 'arcanist',
    maxRank: 2,
    requires: Object.freeze([Object.freeze({ talentId: 'arcanist_starfire_focus', minRank: 2 })]),
    bonusesPerRank: Object.freeze({ attack: 12, overdriveGain: 0.2 }),
    description: 'Overcharges every combo with Celestial resonance.'
  }),
  scout_windstep: Object.freeze({
    id: 'scout_windstep',
    name: 'Windstep',
    path: 'scout',
    maxRank: 3,
    requires: Object.freeze([]),
    bonusesPerRank: Object.freeze({ speed: 0.35, critChance: 0.03 }),
    description: 'Increases expedition travel speed and agility.'
  }),
  scout_keen_eye: Object.freeze({
    id: 'scout_keen_eye',
    name: 'Keen Eye',
    path: 'scout',
    maxRank: 3,
    requires: Object.freeze([Object.freeze({ talentId: 'scout_windstep', minRank: 1 })]),
    bonusesPerRank: Object.freeze({ attack: 5, critChance: 0.05 }),
    description: 'Spots weak points on armored creatures and dragons.'
  }),
  scout_horizon_strider: Object.freeze({
    id: 'scout_horizon_strider',
    name: 'Horizon Strider',
    path: 'scout',
    maxRank: 2,
    requires: Object.freeze([Object.freeze({ talentId: 'scout_keen_eye', minRank: 2 })]),
    bonusesPerRank: Object.freeze({ maxHp: 30, speed: 0.8, overdriveGain: 0.12 }),
    description: 'Master of long-range scouting across all eight regions.'
  })
});

export const kRpgQuestCatalog = Object.freeze({
  mq_auralis_awakening: Object.freeze({
    id: 'mq_auralis_awakening',
    title: 'Awakening of Auralis Basin',
    kind: 'main',
    regionId: 'auralis',
    giverNpc: 'Archivist Lyra',
    description: 'Attune two wayshrines and gather Aether Shards around Portal Plaza.',
    objectives: Object.freeze([
      Object.freeze({ id: 'shrines', type: 'discover_shrine', label: 'Discover Wayshrines', target: 2 }),
      Object.freeze({ id: 'shards', type: 'gather_shard', label: 'Gather Aether Shards', target: 3 })
    ]),
    rewards: Object.freeze({
      xp: 180,
      gold: 90,
      items: Object.freeze([
        Object.freeze({ itemId: 'spear_frostspire', quantity: 1 }),
        Object.freeze({ itemId: 'potion_hp', quantity: 2 })
      ])
    })
  }),
  mq_emberforge_trial: Object.freeze({
    id: 'mq_emberforge_trial',
    title: 'Trial of the Emberforge',
    kind: 'main',
    regionId: 'emberforge',
    giverNpc: 'Forgemaster Kael',
    description: 'Forge equipment at the workbench and clear hostile scouts near Flame Gate.',
    objectives: Object.freeze([
      Object.freeze({ id: 'craft', type: 'craft_item', label: 'Craft Equipment or Elixir', target: 1 }),
      Object.freeze({ id: 'enemies', type: 'defeat_enemy', label: 'Defeat Hostiles', target: 3 })
    ]),
    rewards: Object.freeze({
      xp: 320,
      gold: 160,
      items: Object.freeze([
        Object.freeze({ itemId: 'mail_cryovar', quantity: 1 }),
        Object.freeze({ itemId: 'dragon_scale', quantity: 2 })
      ])
    })
  }),
  sq_whisperwood_shards: Object.freeze({
    id: 'sq_whisperwood_shards',
    title: 'Whisperwood Shard Harvest',
    kind: 'side',
    regionId: 'verdant',
    giverNpc: 'Scout Orin',
    description: 'Collect Aether Shards drifting from Whisperwood Trail toward Heartroot Grove.',
    objectives: Object.freeze([
      Object.freeze({ id: 'shards', type: 'gather_shard', label: 'Gather Aether Shards', target: 4 })
    ]),
    rewards: Object.freeze({
      xp: 140,
      gold: 75,
      items: Object.freeze([
        Object.freeze({ itemId: 'sun_ore', quantity: 3 }),
        Object.freeze({ itemId: 'rune_thread', quantity: 2 })
      ])
    })
  }),
  sq_frostspire_observatory: Object.freeze({
    id: 'sq_frostspire_observatory',
    title: 'Beacons of Frostspire',
    kind: 'side',
    regionId: 'frostspire',
    giverNpc: 'Seer Vaelen',
    description: 'Link three regional wayshrines to stabilize Glacial Observatory telemetry.',
    objectives: Object.freeze([
      Object.freeze({ id: 'shrines', type: 'discover_shrine', label: 'Discover Wayshrines', target: 3 })
    ]),
    rewards: Object.freeze({
      xp: 220,
      gold: 120,
      items: Object.freeze([
        Object.freeze({ itemId: 'band_sunscar', quantity: 1 }),
        Object.freeze({ itemId: 'elixir_overdrive', quantity: 1 })
      ])
    })
  }),
  bounty_pyrax_ashwing: Object.freeze({
    id: 'bounty_pyrax_ashwing',
    title: 'Dragon Bounty: Pyrax Ashwing',
    kind: 'bounty',
    regionId: 'emberforge',
    giverNpc: 'Marshal Sera',
    description: 'Confront and defeat Pyrax above the Ash Cathedral.',
    objectives: Object.freeze([
      Object.freeze({ id: 'pyrax', type: 'defeat_dragon', targetTag: 'pyrax', label: 'Defeat Pyrax', target: 1 })
    ]),
    rewards: Object.freeze({
      xp: 450,
      gold: 260,
      items: Object.freeze([
        Object.freeze({ itemId: 'greatsword_emberforge', quantity: 1 }),
        Object.freeze({ itemId: 'dragon_scale', quantity: 3 })
      ])
    })
  }),
  bounty_astraeon_starwarden: Object.freeze({
    id: 'bounty_astraeon_starwarden',
    title: 'Dragon Bounty: Astraeon Starwarden',
    kind: 'bounty',
    regionId: 'celestial',
    giverNpc: 'Astral Warden Rhea',
    description: 'Challenge Astraeon at Starfall Observatory in the Celestial Reaches.',
    objectives: Object.freeze([
      Object.freeze({ id: 'astraeon', type: 'defeat_dragon', targetTag: 'astraeon', label: 'Defeat Astraeon', target: 1 })
    ]),
    rewards: Object.freeze({
      xp: 700,
      gold: 420,
      items: Object.freeze([
        Object.freeze({ itemId: 'sigil_celestial_star', quantity: 1 }),
        Object.freeze({ itemId: 'dragon_scale', quantity: 4 })
      ])
    })
  })
});

export const kRpgRecipes = Object.freeze({
  craft_potion_hp: Object.freeze({
    id: 'craft_potion_hp',
    name: 'Brew Auralis Healing Draught x2',
    outputItemId: 'potion_hp',
    outputQuantity: 2,
    goldCost: 15,
    materials: Object.freeze([
      Object.freeze({ itemId: 'aether_shard', quantity: 1 })
    ])
  }),
  craft_elixir_overdrive: Object.freeze({
    id: 'craft_elixir_overdrive',
    name: 'Distill Sunscar Overdrive Elixir',
    outputItemId: 'elixir_overdrive',
    outputQuantity: 1,
    goldCost: 35,
    materials: Object.freeze([
      Object.freeze({ itemId: 'aether_shard', quantity: 2 }),
      Object.freeze({ itemId: 'sun_ore', quantity: 1 })
    ])
  }),
  craft_plate_terragon: Object.freeze({
    id: 'craft_plate_terragon',
    name: 'Forge Terragon Stoneback Plate',
    outputItemId: 'plate_terragon',
    outputQuantity: 1,
    goldCost: 60,
    materials: Object.freeze([
      Object.freeze({ itemId: 'sun_ore', quantity: 3 }),
      Object.freeze({ itemId: 'aether_shard', quantity: 2 })
    ])
  }),
  craft_mantle_tideglass: Object.freeze({
    id: 'craft_mantle_tideglass',
    name: 'Weave Tideglass Coral Mantle',
    outputItemId: 'mantle_tideglass',
    outputQuantity: 1,
    goldCost: 85,
    materials: Object.freeze([
      Object.freeze({ itemId: 'rune_thread', quantity: 3 }),
      Object.freeze({ itemId: 'aether_shard', quantity: 2 })
    ])
  }),
  craft_greatsword_emberforge: Object.freeze({
    id: 'craft_greatsword_emberforge',
    name: 'Forge Emberforge Ashblade',
    outputItemId: 'greatsword_emberforge',
    outputQuantity: 1,
    goldCost: 140,
    materials: Object.freeze([
      Object.freeze({ itemId: 'sun_ore', quantity: 4 }),
      Object.freeze({ itemId: 'dragon_scale', quantity: 2 })
    ])
  }),
  craft_aegis_nyxflame: Object.freeze({
    id: 'craft_aegis_nyxflame',
    name: 'Forge Nyxflame Rosefire Aegis',
    outputItemId: 'aegis_nyxflame',
    outputQuantity: 1,
    goldCost: 220,
    materials: Object.freeze([
      Object.freeze({ itemId: 'dragon_scale', quantity: 4 }),
      Object.freeze({ itemId: 'sun_ore', quantity: 3 }),
      Object.freeze({ itemId: 'rune_thread', quantity: 3 })
    ])
  })
});

function isPlainObject(value) {
  return value !== null && typeof value === 'object' && !Array.isArray(value);
}

function isFiniteInt(value, min = 0, max = Number.MAX_SAFE_INTEGER) {
  return Number.isInteger(value) && value >= min && value <= max;
}

function roundStat(value, digits = 3) {
  const factor = Math.pow(10, digits);
  return Math.round(value * factor) / factor;
}

function cloneState(state) {
  return {
    level: state.level,
    xp: state.xp,
    gold: state.gold,
    statPoints: state.statPoints,
    talentPoints: state.talentPoints,
    hp: state.hp,
    stamina: state.stamina,
    overdrive: state.overdrive,
    nextInstanceSeq: state.nextInstanceSeq,
    inventory: state.inventory.map(entry => ({ ...entry })),
    equipment: {
      weapon: state.equipment.weapon ? { ...state.equipment.weapon } : null,
      armor: state.equipment.armor ? { ...state.equipment.armor } : null,
      cloak: state.equipment.cloak ? { ...state.equipment.cloak } : null,
      ring: state.equipment.ring ? { ...state.equipment.ring } : null,
      relic: state.equipment.relic ? { ...state.equipment.relic } : null
    },
    talents: { ...state.talents },
    quests: {
      active: Object.fromEntries(
        Object.entries(state.quests.active).map(([qid, q]) => [
          qid,
          { id: q.id, acceptedAt: q.acceptedAt, progress: { ...q.progress } }
        ])
      ),
      completed: [...state.quests.completed]
    },
    updatedAt: state.updatedAt
  };
}

export function xpForLevel(level) {
  const safeLevel = isFiniteInt(level, 1, RPG_MAX_LEVEL) ? level : 1;
  return Math.round(100 * Math.pow(safeLevel, 1.45));
}

export function computeItemEffectiveStats(itemInstance) {
  if (!itemInstance || typeof itemInstance.itemId !== 'string') {
    return { maxHp: 0, attack: 0, defense: 0, critChance: 0, speed: 0, overdriveGain: 0 };
  }
  const def = kRpgItemCatalog[itemInstance.itemId];
  if (!def || !def.stats) {
    return { maxHp: 0, attack: 0, defense: 0, critChance: 0, speed: 0, overdriveGain: 0 };
  }
  const tier = isFiniteInt(itemInstance.upgradeTier, 0, RPG_MAX_UPGRADE_TIER) ? itemInstance.upgradeTier : 0;
  const scale = 1 + tier * 0.15;
  return {
    maxHp: Math.round((def.stats.maxHp || 0) * scale),
    attack: Math.round((def.stats.attack || 0) * scale),
    defense: Math.round((def.stats.defense || 0) * scale),
    critChance: roundStat((def.stats.critChance || 0) * scale, 4),
    speed: roundStat((def.stats.speed || 0) * scale, 3),
    overdriveGain: roundStat((def.stats.overdriveGain || 0) * scale, 4)
  };
}

export function computeDerivedStats(state) {
  const level = isFiniteInt(state?.level, 1, RPG_MAX_LEVEL) ? state.level : 1;
  const stats = {
    maxHp: 100 + (level - 1) * 18,
    attack: 12 + (level - 1) * 3,
    defense: 6 + (level - 1) * 2,
    critChance: 0.05 + (level - 1) * 0.003,
    speed: 5.0,
    overdriveGain: 1.0
  };

  const equipment = state?.equipment || {};
  for (const slot of kRpgEquipmentSlots) {
    const equipped = equipment[slot];
    if (!equipped) continue;
    const itemStats = computeItemEffectiveStats(equipped);
    stats.maxHp += itemStats.maxHp;
    stats.attack += itemStats.attack;
    stats.defense += itemStats.defense;
    stats.critChance += itemStats.critChance;
    stats.speed += itemStats.speed;
    stats.overdriveGain += itemStats.overdriveGain;
  }

  const talents = state?.talents || {};
  for (const [talentId, rank] of Object.entries(talents)) {
    const def = kRpgTalentCatalog[talentId];
    if (!def || !isFiniteInt(rank, 1, def.maxRank)) continue;
    const b = def.bonusesPerRank;
    stats.maxHp += (b.maxHp || 0) * rank;
    stats.attack += (b.attack || 0) * rank;
    stats.defense += (b.defense || 0) * rank;
    stats.critChance += (b.critChance || 0) * rank;
    stats.speed += (b.speed || 0) * rank;
    stats.overdriveGain += (b.overdriveGain || 0) * rank;
  }

  stats.maxHp = Math.round(stats.maxHp);
  stats.attack = Math.round(stats.attack);
  stats.defense = Math.round(stats.defense);
  stats.critChance = roundStat(Math.min(0.85, stats.critChance), 4);
  stats.speed = roundStat(stats.speed, 3);
  stats.overdriveGain = roundStat(stats.overdriveGain, 4);
  return stats;
}

export function createRpgState(options = {}) {
  const now = typeof options.now === 'string' ? options.now : new Date().toISOString();
  const starterEquipment = {
    weapon: { instanceId: 'gear-1', itemId: 'blade_auralis_recruit', upgradeTier: 0 },
    armor: { instanceId: 'gear-2', itemId: 'tunic_whisperwood', upgradeTier: 0 },
    cloak: { instanceId: 'gear-3', itemId: 'cloak_portal_scout', upgradeTier: 0 },
    ring: null,
    relic: null
  };

  const state = {
    level: 1,
    xp: 0,
    gold: isFiniteInt(options.gold, 0, 9999999) ? options.gold : 100,
    statPoints: 0,
    talentPoints: 1,
    hp: 100,
    stamina: 100,
    overdrive: 0,
    nextInstanceSeq: 4,
    inventory: [
      { instanceId: 'stack-potion_hp', itemId: 'potion_hp', quantity: 3 },
      { instanceId: 'stack-tonic_stamina', itemId: 'tonic_stamina', quantity: 2 },
      { instanceId: 'stack-aether_shard', itemId: 'aether_shard', quantity: 4 },
      { instanceId: 'stack-sun_ore', itemId: 'sun_ore', quantity: 3 },
      { instanceId: 'stack-rune_thread', itemId: 'rune_thread', quantity: 2 }
    ],
    equipment: starterEquipment,
    talents: {},
    quests: {
      active: {},
      completed: []
    },
    updatedAt: now
  };

  const derived = computeDerivedStats(state);
  state.hp = derived.maxHp;
  return state;
}

export function grantXp(state, amount) {
  if (!isPlainObject(state) || !Number.isFinite(amount) || amount <= 0) {
    return { ok: false, state, levelsGained: 0, error: 'XP amount must be a positive finite number.' };
  }
  const next = cloneState(state);
  const previousLevel = next.level;
  const gained = Math.floor(amount);
  if (gained <= 0) {
    return { ok: false, state, levelsGained: 0, error: 'XP amount must be at least 1.' };
  }

  let levelsGained = 0;
  if (next.level < RPG_MAX_LEVEL) {
    next.xp += gained;
    while (next.level < RPG_MAX_LEVEL) {
      const needed = xpForLevel(next.level);
      if (next.xp < needed) break;
      next.xp -= needed;
      next.level += 1;
      next.statPoints += 3;
      next.talentPoints += 1;
      levelsGained += 1;
    }
    if (next.level >= RPG_MAX_LEVEL) {
      next.level = RPG_MAX_LEVEL;
      next.xp = 0;
    }
  }

  if (levelsGained > 0) {
    const derived = computeDerivedStats(next);
    next.hp = derived.maxHp;
    next.stamina = 100;
  }
  next.updatedAt = new Date().toISOString();

  return {
    ok: true,
    state: next,
    levelsGained,
    previousLevel,
    newLevel: next.level
  };
}

export function unlockTalent(state, talentId) {
  if (!isPlainObject(state) || typeof talentId !== 'string') {
    return { ok: false, state, error: 'Invalid talent unlock input.' };
  }
  const def = kRpgTalentCatalog[talentId];
  if (!def) {
    return { ok: false, state, error: 'Unknown talent: ' + talentId };
  }
  if (state.talentPoints < 1) {
    return { ok: false, state, error: 'No talent points available.' };
  }
  const currentRank = state.talents[talentId] || 0;
  if (currentRank >= def.maxRank) {
    return { ok: false, state, error: 'Talent already at maximum rank.' };
  }
  for (const req of def.requires) {
    const have = state.talents[req.talentId] || 0;
    if (have < req.minRank) {
      const reqDef = kRpgTalentCatalog[req.talentId];
      return {
        ok: false,
        state,
        error: 'Requires ' + (reqDef ? reqDef.name : req.talentId) + ' rank ' + req.minRank + '.'
      };
    }
  }

  const next = cloneState(state);
  next.talentPoints -= 1;
  next.talents[talentId] = currentRank + 1;
  const derived = computeDerivedStats(next);
  if (next.hp > derived.maxHp) next.hp = derived.maxHp;
  next.updatedAt = new Date().toISOString();
  return { ok: true, state: next, talentId, rank: next.talents[talentId] };
}

export function countInventoryItem(state, itemId) {
  if (!isPlainObject(state) || !Array.isArray(state.inventory)) return 0;
  let total = 0;
  for (const entry of state.inventory) {
    if (entry.itemId === itemId) total += entry.quantity || 1;
  }
  return total;
}

export function addItem(state, itemId, quantity = 1, options = {}) {
  if (!isPlainObject(state) || typeof itemId !== 'string') {
    return { ok: false, state, added: 0, error: 'Invalid addItem arguments.' };
  }
  const def = kRpgItemCatalog[itemId];
  if (!def) {
    return { ok: false, state, added: 0, error: 'Unknown item: ' + itemId };
  }
  if (!isFiniteInt(quantity, 1, 999)) {
    return { ok: false, state, added: 0, error: 'Quantity must be a positive integer.' };
  }

  const next = cloneState(state);
  if (def.stackable) {
    let remaining = quantity;
    for (const entry of next.inventory) {
      if (entry.itemId !== itemId) continue;
      const room = def.maxStack - entry.quantity;
      if (room <= 0) continue;
      const add = Math.min(room, remaining);
      entry.quantity += add;
      remaining -= add;
      if (remaining === 0) break;
    }
    while (remaining > 0) {
      if (next.inventory.length >= RPG_MAX_INVENTORY_SLOTS) {
        return { ok: false, state, added: 0, error: 'Inventory is full.' };
      }
      const chunk = Math.min(def.maxStack, remaining);
      const idSuffix = next.nextInstanceSeq++;
      next.inventory.push({
        instanceId: 'stack-' + itemId + '-' + idSuffix,
        itemId,
        quantity: chunk
      });
      remaining -= chunk;
    }
  } else {
    if (next.inventory.length + quantity > RPG_MAX_INVENTORY_SLOTS) {
      return { ok: false, state, added: 0, error: 'Inventory is full.' };
    }
    const upgradeTier = isFiniteInt(options.upgradeTier, 0, RPG_MAX_UPGRADE_TIER) ? options.upgradeTier : 0;
    for (let i = 0; i < quantity; i++) {
      const seq = next.nextInstanceSeq++;
      next.inventory.push({
        instanceId: 'gear-' + seq,
        itemId,
        quantity: 1,
        upgradeTier
      });
    }
  }

  next.updatedAt = new Date().toISOString();
  return { ok: true, state: next, added: quantity };
}

export function removeItem(state, selector, quantity = 1) {
  if (!isPlainObject(state) || typeof selector !== 'string' || !isFiniteInt(quantity, 1, 999)) {
    return { ok: false, state, removed: 0, error: 'Invalid removeItem arguments.' };
  }
  const next = cloneState(state);

  const byInstanceIdx = next.inventory.findIndex(e => e.instanceId === selector);
  if (byInstanceIdx !== -1) {
    const entry = next.inventory[byInstanceIdx];
    if (entry.quantity < quantity) {
      return { ok: false, state, removed: 0, error: 'Insufficient item quantity.' };
    }
    entry.quantity -= quantity;
    if (entry.quantity <= 0) {
      next.inventory.splice(byInstanceIdx, 1);
    }
    next.updatedAt = new Date().toISOString();
    return { ok: true, state: next, removed: quantity };
  }

  const totalHave = countInventoryItem(next, selector);
  if (totalHave < quantity) {
    return { ok: false, state, removed: 0, error: 'Insufficient item quantity for ' + selector + '.' };
  }
  let remaining = quantity;
  for (let i = next.inventory.length - 1; i >= 0 && remaining > 0; i--) {
    const entry = next.inventory[i];
    if (entry.itemId !== selector) continue;
    const take = Math.min(entry.quantity, remaining);
    entry.quantity -= take;
    remaining -= take;
    if (entry.quantity <= 0) {
      next.inventory.splice(i, 1);
    }
  }
  next.updatedAt = new Date().toISOString();
  return { ok: true, state: next, removed: quantity };
}

export function equipItem(state, instanceId) {
  if (!isPlainObject(state) || typeof instanceId !== 'string') {
    return { ok: false, state, error: 'Invalid equipItem arguments.' };
  }
  const idx = state.inventory.findIndex(e => e.instanceId === instanceId);
  if (idx === -1) {
    return { ok: false, state, error: 'Item instance not found in inventory.' };
  }
  const entry = state.inventory[idx];
  const def = kRpgItemCatalog[entry.itemId];
  if (!def || def.category !== 'equipment' || !kRpgEquipmentSlots.includes(def.slot)) {
    return { ok: false, state, error: 'Item cannot be equipped.' };
  }

  const next = cloneState(state);
  const [removedEntry] = next.inventory.splice(idx, 1);
  const previous = next.equipment[def.slot];
  if (previous) {
    next.inventory.splice(idx, 0, {
      instanceId: previous.instanceId,
      itemId: previous.itemId,
      quantity: 1,
      upgradeTier: previous.upgradeTier || 0
    });
  }
  next.equipment[def.slot] = {
    instanceId: removedEntry.instanceId,
    itemId: removedEntry.itemId,
    upgradeTier: isFiniteInt(removedEntry.upgradeTier, 0, RPG_MAX_UPGRADE_TIER) ? removedEntry.upgradeTier : 0
  };

  const derived = computeDerivedStats(next);
  if (next.hp > derived.maxHp) next.hp = derived.maxHp;
  next.updatedAt = new Date().toISOString();
  return {
    ok: true,
    state: next,
    slot: def.slot,
    equipped: next.equipment[def.slot],
    unequipped: previous || null
  };
}

export function unequipSlot(state, slot) {
  if (!isPlainObject(state) || !kRpgEquipmentSlots.includes(slot)) {
    return { ok: false, state, error: 'Invalid equipment slot.' };
  }
  const equipped = state.equipment[slot];
  if (!equipped) {
    return { ok: false, state, error: 'Slot is already empty.' };
  }
  if (state.inventory.length >= RPG_MAX_INVENTORY_SLOTS) {
    return { ok: false, state, error: 'Inventory is full; cannot unequip.' };
  }

  const next = cloneState(state);
  const removed = next.equipment[slot];
  next.equipment[slot] = null;
  next.inventory.push({
    instanceId: removed.instanceId,
    itemId: removed.itemId,
    quantity: 1,
    upgradeTier: removed.upgradeTier || 0
  });
  const derived = computeDerivedStats(next);
  if (next.hp > derived.maxHp) next.hp = derived.maxHp;
  next.updatedAt = new Date().toISOString();
  return { ok: true, state: next, unequipped: removed };
}

export function useConsumable(state, itemId) {
  if (!isPlainObject(state) || typeof itemId !== 'string') {
    return { ok: false, state, error: 'Invalid useConsumable arguments.' };
  }
  const def = kRpgItemCatalog[itemId];
  if (!def || def.category !== 'consumable' || !def.effect) {
    return { ok: false, state, error: 'Item is not a consumable: ' + itemId };
  }
  const removal = removeItem(state, itemId, 1);
  if (!removal.ok) {
    return { ok: false, state, error: removal.error };
  }
  const next = removal.state;
  const derived = computeDerivedStats(next);
  const effect = { type: def.effect.type, amount: def.effect.amount, applied: 0 };

  if (def.effect.type === 'heal_hp') {
    const before = next.hp;
    next.hp = Math.min(derived.maxHp, next.hp + def.effect.amount);
    effect.applied = next.hp - before;
  } else if (def.effect.type === 'restore_stamina') {
    const before = next.stamina;
    next.stamina = Math.min(100, next.stamina + def.effect.amount);
    effect.applied = next.stamina - before;
  } else if (def.effect.type === 'charge_overdrive') {
    const before = next.overdrive;
    next.overdrive = Math.min(100, next.overdrive + def.effect.amount);
    effect.applied = next.overdrive - before;
  }
  next.updatedAt = new Date().toISOString();
  return { ok: true, state: next, effect };
}

export function acceptQuest(state, questId) {
  if (!isPlainObject(state) || typeof questId !== 'string') {
    return { ok: false, state, error: 'Invalid questId.' };
  }
  const def = kRpgQuestCatalog[questId];
  if (!def) {
    return { ok: false, state, error: 'Unknown quest: ' + questId };
  }
  if (state.quests.completed.includes(questId)) {
    return { ok: false, state, error: 'Quest already completed.' };
  }
  if (state.quests.active[questId]) {
    return { ok: false, state, error: 'Quest already active.' };
  }

  const next = cloneState(state);
  const progress = {};
  for (const obj of def.objectives) {
    progress[obj.id] = 0;
  }
  next.quests.active[questId] = {
    id: questId,
    acceptedAt: new Date().toISOString(),
    progress
  };
  next.updatedAt = new Date().toISOString();
  return { ok: true, state: next, quest: def };
}

export function recordQuestProgress(state, eventType, amount = 1, meta = {}) {
  if (!isPlainObject(state) || typeof eventType !== 'string' || !isFiniteInt(amount, 1, 999)) {
    return { ok: false, state, updatedQuests: [] };
  }
  const next = cloneState(state);
  const updatedQuests = [];

  for (const [questId, active] of Object.entries(next.quests.active)) {
    const def = kRpgQuestCatalog[questId];
    if (!def) continue;
    let changed = false;
    for (const obj of def.objectives) {
      if (obj.type !== eventType) continue;
      if (obj.targetTag && meta?.targetTag !== obj.targetTag) continue;
      const cur = active.progress[obj.id] || 0;
      if (cur >= obj.target) continue;
      active.progress[obj.id] = Math.min(obj.target, cur + amount);
      changed = true;
    }
    if (changed) updatedQuests.push(questId);
  }

  if (updatedQuests.length > 0) {
    next.updatedAt = new Date().toISOString();
  }
  return { ok: true, state: next, updatedQuests };
}

export function isQuestReadyToComplete(state, questId) {
  const def = kRpgQuestCatalog[questId];
  const active = state?.quests?.active?.[questId];
  if (!def || !active) return false;
  return def.objectives.every(obj => (active.progress[obj.id] || 0) >= obj.target);
}

export function completeQuest(state, questId) {
  if (!isPlainObject(state) || typeof questId !== 'string') {
    return { ok: false, state, error: 'Invalid questId.' };
  }
  const def = kRpgQuestCatalog[questId];
  if (!def) {
    return { ok: false, state, error: 'Unknown quest: ' + questId };
  }
  const active = state.quests.active[questId];
  if (!active) {
    return { ok: false, state, error: 'Quest is not active.' };
  }
  for (const obj of def.objectives) {
    const have = active.progress[obj.id] || 0;
    if (have < obj.target) {
      return {
        ok: false,
        state,
        error: 'Objective incomplete: ' + obj.label + ' (' + have + '/' + obj.target + ').'
      };
    }
  }

  let next = cloneState(state);
  // Pre-verify reward items fit in inventory (fail-closed so rewards are never lost).
  for (const rewardItem of def.rewards.items || []) {
    const added = addItem(next, rewardItem.itemId, rewardItem.quantity);
    if (!added.ok) {
      return { ok: false, state, error: 'Cannot claim quest rewards: ' + added.error };
    }
    next = added.state;
  }

  delete next.quests.active[questId];
  next.quests.completed.push(questId);
  next.gold += def.rewards.gold || 0;

  let levelsGained = 0;
  if (def.rewards.xp > 0) {
    const xpRes = grantXp(next, def.rewards.xp);
    if (xpRes.ok) {
      next = xpRes.state;
      levelsGained = xpRes.levelsGained;
    }
  }
  next.updatedAt = new Date().toISOString();

  return {
    ok: true,
    state: next,
    quest: def,
    rewards: def.rewards,
    levelsGained
  };
}

export function getUpgradeCost(itemInstance) {
  if (!itemInstance || typeof itemInstance.itemId !== 'string') return null;
  const tier = isFiniteInt(itemInstance.upgradeTier, 0, RPG_MAX_UPGRADE_TIER) ? itemInstance.upgradeTier : 0;
  if (tier >= RPG_MAX_UPGRADE_TIER) return null;
  const nextTier = tier + 1;
  const materials = [
    { itemId: 'sun_ore', quantity: nextTier },
    { itemId: 'aether_shard', quantity: nextTier + 1 }
  ];
  if (nextTier >= 3) {
    materials.push({ itemId: 'dragon_scale', quantity: nextTier - 2 });
  }
  return {
    nextTier,
    goldCost: 40 * nextTier,
    materials
  };
}

export function craftRecipe(state, recipeId) {
  if (!isPlainObject(state) || typeof recipeId !== 'string') {
    return { ok: false, state, error: 'Invalid recipeId.' };
  }
  const recipe = kRpgRecipes[recipeId];
  if (!recipe) {
    return { ok: false, state, error: 'Unknown recipe: ' + recipeId };
  }
  if (state.gold < recipe.goldCost) {
    return { ok: false, state, error: 'Insufficient gold (need ' + recipe.goldCost + ').' };
  }
  for (const mat of recipe.materials) {
    const have = countInventoryItem(state, mat.itemId);
    if (have < mat.quantity) {
      const matDef = kRpgItemCatalog[mat.itemId];
      return {
        ok: false,
        state,
        error: 'Missing material: ' + (matDef ? matDef.name : mat.itemId) + ' (' + have + '/' + mat.quantity + ').'
      };
    }
  }

  let next = cloneState(state);
  next.gold -= recipe.goldCost;
  for (const mat of recipe.materials) {
    const rem = removeItem(next, mat.itemId, mat.quantity);
    if (!rem.ok) {
      return { ok: false, state, error: rem.error };
    }
    next = rem.state;
  }

  const added = addItem(next, recipe.outputItemId, recipe.outputQuantity);
  if (!added.ok) {
    return { ok: false, state, error: added.error };
  }
  next = added.state;

  const questProg = recordQuestProgress(next, 'craft_item', 1, { recipeId });
  next = questProg.state;
  next.updatedAt = new Date().toISOString();

  return {
    ok: true,
    state: next,
    crafted: { itemId: recipe.outputItemId, quantity: recipe.outputQuantity }
  };
}

export function upgradeEquippedItem(state, slot) {
  if (!isPlainObject(state) || !kRpgEquipmentSlots.includes(slot)) {
    return { ok: false, state, error: 'Invalid equipment slot.' };
  }
  const equipped = state.equipment[slot];
  if (!equipped) {
    return { ok: false, state, error: 'No item equipped in slot: ' + slot };
  }
  const cost = getUpgradeCost(equipped);
  if (!cost) {
    return { ok: false, state, error: 'Item is already at maximum upgrade tier (+' + RPG_MAX_UPGRADE_TIER + ').' };
  }
  if (state.gold < cost.goldCost) {
    return { ok: false, state, error: 'Insufficient gold (need ' + cost.goldCost + ').' };
  }
  for (const mat of cost.materials) {
    const have = countInventoryItem(state, mat.itemId);
    if (have < mat.quantity) {
      const matDef = kRpgItemCatalog[mat.itemId];
      return {
        ok: false,
        state,
        error: 'Missing material: ' + (matDef ? matDef.name : mat.itemId) + ' (' + have + '/' + mat.quantity + ').'
      };
    }
  }

  let next = cloneState(state);
  next.gold -= cost.goldCost;
  for (const mat of cost.materials) {
    const rem = removeItem(next, mat.itemId, mat.quantity);
    if (!rem.ok) return { ok: false, state, error: rem.error };
    next = rem.state;
  }

  next.equipment[slot] = {
    ...next.equipment[slot],
    upgradeTier: cost.nextTier
  };
  next.updatedAt = new Date().toISOString();

  return {
    ok: true,
    state: next,
    slot,
    item: next.equipment[slot],
    newTier: cost.nextTier
  };
}

export function serializeRpgSave(state) {
  if (!isPlainObject(state)) {
    throw new Error('Cannot serialize non-object RPG state.');
  }
  const envelope = {
    schemaVersion: RPG_SAVE_SCHEMA_VERSION,
    savedAt: new Date().toISOString(),
    state: cloneState(state)
  };
  const json = JSON.stringify(envelope);
  if (json.length > RPG_MAX_SAVE_BYTES) {
    throw new Error('Serialized RPG save exceeds maximum size limit.');
  }
  return json;
}

export function deserializeRpgSave(rawJson) {
  if (typeof rawJson !== 'string' || rawJson.length === 0) {
    return { ok: false, state: null, error: 'Save payload must be a non-empty JSON string.' };
  }
  if (rawJson.length > RPG_MAX_SAVE_BYTES) {
    return { ok: false, state: null, error: 'Save payload exceeds maximum allowed size.' };
  }

  let parsed;
  try {
    parsed = JSON.parse(rawJson);
  } catch {
    return { ok: false, state: null, error: 'Malformed JSON save payload.' };
  }

  if (!isPlainObject(parsed)) {
    return { ok: false, state: null, error: 'Save root must be a JSON object.' };
  }
  if (parsed.schemaVersion !== RPG_SAVE_SCHEMA_VERSION) {
    return {
      ok: false,
      state: null,
      error: 'Unsupported save schemaVersion: ' + String(parsed.schemaVersion)
    };
  }
  const s = parsed.state;
  if (!isPlainObject(s)) {
    return { ok: false, state: null, error: 'Missing state object in save payload.' };
  }

  if (!isFiniteInt(s.level, 1, RPG_MAX_LEVEL)) {
    return { ok: false, state: null, error: 'Invalid level in save.' };
  }
  if (!isFiniteInt(s.xp, 0, 10000000)) {
    return { ok: false, state: null, error: 'Invalid xp in save.' };
  }
  if (!isFiniteInt(s.gold, 0, 100000000)) {
    return { ok: false, state: null, error: 'Invalid gold in save.' };
  }
  if (!isFiniteInt(s.statPoints, 0, 10000) || !isFiniteInt(s.talentPoints, 0, 1000)) {
    return { ok: false, state: null, error: 'Invalid statPoints or talentPoints in save.' };
  }
  if (!Number.isFinite(s.hp) || s.hp < 0 || !Number.isFinite(s.stamina) || s.stamina < 0 || s.stamina > 100 || !Number.isFinite(s.overdrive) || s.overdrive < 0 || s.overdrive > 100) {
    return { ok: false, state: null, error: 'Invalid vital meters (hp/stamina/overdrive) in save.' };
  }
  if (!isFiniteInt(s.nextInstanceSeq, 1, 100000000)) {
    return { ok: false, state: null, error: 'Invalid nextInstanceSeq in save.' };
  }

  if (!Array.isArray(s.inventory) || s.inventory.length > RPG_MAX_INVENTORY_SLOTS) {
    return { ok: false, state: null, error: 'Invalid or oversized inventory in save.' };
  }
  const seenInstanceIds = new Set();
  const cleanInventory = [];
  for (const entry of s.inventory) {
    if (!isPlainObject(entry) || typeof entry.instanceId !== 'string' || entry.instanceId.length === 0) {
      return { ok: false, state: null, error: 'Corrupted inventory entry.' };
    }
    if (seenInstanceIds.has(entry.instanceId)) {
      return { ok: false, state: null, error: 'Duplicate inventory instanceId: ' + entry.instanceId };
    }
    seenInstanceIds.add(entry.instanceId);
    const def = kRpgItemCatalog[entry.itemId];
    if (!def) {
      return { ok: false, state: null, error: 'Unknown inventory itemId: ' + String(entry.itemId) };
    }
    if (!isFiniteInt(entry.quantity, 1, def.maxStack)) {
      return { ok: false, state: null, error: 'Invalid stack quantity for ' + def.id };
    }
    if (def.category === 'equipment') {
      const tier = entry.upgradeTier ?? 0;
      if (!isFiniteInt(tier, 0, RPG_MAX_UPGRADE_TIER)) {
        return { ok: false, state: null, error: 'Invalid upgradeTier for ' + def.id };
      }
      cleanInventory.push({ instanceId: entry.instanceId, itemId: def.id, quantity: 1, upgradeTier: tier });
    } else {
      cleanInventory.push({ instanceId: entry.instanceId, itemId: def.id, quantity: entry.quantity });
    }
  }

  if (!isPlainObject(s.equipment)) {
    return { ok: false, state: null, error: 'Invalid equipment map in save.' };
  }
  const cleanEquipment = { weapon: null, armor: null, cloak: null, ring: null, relic: null };
  for (const slot of kRpgEquipmentSlots) {
    const eq = s.equipment[slot];
    if (eq === null || eq === undefined) {
      cleanEquipment[slot] = null;
      continue;
    }
    if (!isPlainObject(eq) || typeof eq.instanceId !== 'string' || eq.instanceId.length === 0) {
      return { ok: false, state: null, error: 'Corrupted equipped item in slot ' + slot };
    }
    const def = kRpgItemCatalog[eq.itemId];
    if (!def || def.category !== 'equipment' || def.slot !== slot) {
      return { ok: false, state: null, error: 'Invalid item for equipment slot ' + slot };
    }
    const tier = eq.upgradeTier ?? 0;
    if (!isFiniteInt(tier, 0, RPG_MAX_UPGRADE_TIER)) {
      return { ok: false, state: null, error: 'Invalid upgradeTier on equipped item in slot ' + slot };
    }
    cleanEquipment[slot] = { instanceId: eq.instanceId, itemId: def.id, upgradeTier: tier };
  }

  if (!isPlainObject(s.talents)) {
    return { ok: false, state: null, error: 'Invalid talents map in save.' };
  }
  const cleanTalents = {};
  for (const [talentId, rank] of Object.entries(s.talents)) {
    const def = kRpgTalentCatalog[talentId];
    if (!def || !isFiniteInt(rank, 1, def.maxRank)) {
      return { ok: false, state: null, error: 'Invalid talent rank for ' + talentId };
    }
    cleanTalents[talentId] = rank;
  }

  if (!isPlainObject(s.quests) || !isPlainObject(s.quests.active) || !Array.isArray(s.quests.completed)) {
    return { ok: false, state: null, error: 'Invalid quests section in save.' };
  }
  const cleanCompleted = [];
  for (const qid of s.quests.completed) {
    if (typeof qid !== 'string' || !kRpgQuestCatalog[qid]) {
      return { ok: false, state: null, error: 'Unknown completed quest: ' + String(qid) };
    }
    if (!cleanCompleted.includes(qid)) cleanCompleted.push(qid);
  }
  const cleanActive = {};
  for (const [qid, active] of Object.entries(s.quests.active)) {
    const def = kRpgQuestCatalog[qid];
    if (!def || !isPlainObject(active) || !isPlainObject(active.progress)) {
      return { ok: false, state: null, error: 'Invalid active quest: ' + qid };
    }
    if (cleanCompleted.includes(qid)) {
      return { ok: false, state: null, error: 'Quest cannot be both active and completed: ' + qid };
    }
    const cleanProgress = {};
    for (const obj of def.objectives) {
      const val = active.progress[obj.id] ?? 0;
      if (!isFiniteInt(val, 0, obj.target)) {
        return { ok: false, state: null, error: 'Invalid objective progress in quest ' + qid };
      }
      cleanProgress[obj.id] = val;
    }
    cleanActive[qid] = {
      id: qid,
      acceptedAt: typeof active.acceptedAt === 'string' ? active.acceptedAt : new Date().toISOString(),
      progress: cleanProgress
    };
  }

  const restored = {
    level: s.level,
    xp: s.xp,
    gold: s.gold,
    statPoints: s.statPoints,
    talentPoints: s.talentPoints,
    hp: Math.round(s.hp),
    stamina: Math.round(s.stamina),
    overdrive: Math.round(s.overdrive),
    nextInstanceSeq: s.nextInstanceSeq,
    inventory: cleanInventory,
    equipment: cleanEquipment,
    talents: cleanTalents,
    quests: {
      active: cleanActive,
      completed: cleanCompleted
    },
    updatedAt: typeof s.updatedAt === 'string' ? s.updatedAt : new Date().toISOString()
  };

  const derived = computeDerivedStats(restored);
  if (restored.hp > derived.maxHp) {
    restored.hp = derived.maxHp;
  }

  return { ok: true, state: restored, error: null };
}
