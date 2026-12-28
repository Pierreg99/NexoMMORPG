/**
 * NexoMMORPG Slice N6 — Pure DOM-/Three.js-free 3D World NPCs, Dialogs,
 * Merchant Economy & Quest-Coupling Engine.
 */

import {
  kRpgItemCatalog,
  kRpgQuestCatalog,
  addItem,
  removeItem,
  countInventoryItem,
  acceptQuest,
  completeQuest,
  isQuestReadyToComplete
} from './progression-rpg.mjs';

export const NPC_INTERACT_RADIUS = 3.6;
export const NPC_REPAIR_BASE_COST = 18;

export const kNpcRoles = Object.freeze({
  questgiver: 'Questgeber',
  merchant: 'Haendler & Schmied',
  dragonmaster: 'Drachenmeister',
  shrinekeeper: 'Schreinwaechter'
});

export const kNpcItemPrices = Object.freeze({
  potion_hp: Object.freeze({ buy: 25, sell: 10 }),
  tonic_stamina: Object.freeze({ buy: 22, sell: 9 }),
  elixir_overdrive: Object.freeze({ buy: 48, sell: 20 }),
  aether_shard: Object.freeze({ buy: 35, sell: 14 }),
  dragon_scale: Object.freeze({ buy: 65, sell: 28 }),
  sun_ore: Object.freeze({ buy: 30, sell: 12 }),
  rune_thread: Object.freeze({ buy: 28, sell: 11 }),
  blade_auralis_recruit: Object.freeze({ buy: 75, sell: 30 }),
  spear_frostspire: Object.freeze({ buy: 140, sell: 56 }),
  greatsword_emberforge: Object.freeze({ buy: 260, sell: 104 }),
  scepter_astraeon: Object.freeze({ buy: 520, sell: 208 }),
  tunic_whisperwood: Object.freeze({ buy: 70, sell: 28 }),
  plate_terragon: Object.freeze({ buy: 135, sell: 54 }),
  mail_cryovar: Object.freeze({ buy: 240, sell: 96 }),
  aegis_nyxflame: Object.freeze({ buy: 380, sell: 152 }),
  cloak_portal_scout: Object.freeze({ buy: 85, sell: 34 }),
  mantle_tideglass: Object.freeze({ buy: 150, sell: 60 }),
  shroud_umbral: Object.freeze({ buy: 250, sell: 100 }),
  band_sunscar: Object.freeze({ buy: 130, sell: 52 }),
  signet_voltaryn: Object.freeze({ buy: 230, sell: 92 }),
  charm_heartroot: Object.freeze({ buy: 120, sell: 48 }),
  sigil_celestial_star: Object.freeze({ buy: 360, sell: 144 })
});

export const kWorldNpcCatalog = Object.freeze([
  Object.freeze({
    id: 'npc_elara_warden',
    name: 'Waechterin Elara',
    role: 'questgiver',
    regionId: 'auralis',
    position: Object.freeze({ x: -4.2, z: 3.8 }),
    accentColor: '#58f4ec',
    cloakColor: '#1f4e56',
    canTrade: false,
    canRepair: false,
    questIds: Object.freeze(['mq_auralis_awakening', 'sq_whisperwood_shards']),
    shopStock: Object.freeze([]),
    dialogs: Object.freeze({
      root: Object.freeze({
        text: 'Willkommen am Portalplatz von Auralis. Der Drache huetet die alten Splitter, doch das Becken ruft nach weiteren Expeditionen.',
        choices: Object.freeze([
          Object.freeze({ id: 'lore', label: 'Was geschieht im Auralis-Becken?', next: 'lore' }),
          Object.freeze({ id: 'tips', label: 'Wie bereite ich mich auf andere Regionen vor?', next: 'tips' })
        ])
      }),
      lore: Object.freeze({
        text: 'Die Nexus-Splitter stabilisieren die acht Regionen. Wer ihre Energie buendelt, oeffnet sichere Pfade ueber die Wegschreine.',
        choices: Object.freeze([
          Object.freeze({ id: 'back', label: 'Zurueck', next: 'root' })
        ])
      }),
      tips: Object.freeze({
        text: 'Sprich mit Schmied Borin fuer Vorraete und pruefe dein Questlog mit J. Jeder gefundene Splitter staerkt auch deinen RPG-Fortschritt.',
        choices: Object.freeze([
          Object.freeze({ id: 'back', label: 'Zurueck', next: 'root' })
        ])
      })
    })
  }),
  Object.freeze({
    id: 'npc_borin_smith',
    name: 'Schmied Borin',
    role: 'merchant',
    regionId: 'auralis',
    position: Object.freeze({ x: 5.2, z: 2.8 }),
    accentColor: '#e8a855',
    cloakColor: '#4a2f1d',
    canTrade: true,
    canRepair: true,
    questIds: Object.freeze([]),
    shopStock: Object.freeze([
      'potion_hp',
      'tonic_stamina',
      'elixir_overdrive',
      'sun_ore',
      'rune_thread',
      'blade_auralis_recruit',
      'plate_terragon',
      'cloak_portal_scout'
    ]),
    dialogs: Object.freeze({
      root: Object.freeze({
        text: 'Klingen, Ruestungen und frische Traenke direkt vom Amboss. Wenn deine Ausruestung stumpf wird, richte ich sie dir sofort.',
        choices: Object.freeze([
          Object.freeze({ id: 'craft', label: 'Welche Materialien suchst du?', next: 'craft' })
        ])
      }),
      craft: Object.freeze({
        text: 'Sonnenerz, Runenfaden und Aethersplitter sind Gold wert. Du kannst ueberschuessige Beute jederzeit bei mir verkaufen.',
        choices: Object.freeze([
          Object.freeze({ id: 'back', label: 'Zurueck', next: 'root' })
        ])
      })
    })
  }),
  Object.freeze({
    id: 'npc_lyra_dragonkeeper',
    name: 'Drachenmeisterin Lyra',
    role: 'dragonmaster',
    regionId: 'auralis',
    position: Object.freeze({ x: 4.5, z: 7.5 }),
    accentColor: '#c884f5',
    cloakColor: '#37234d',
    canTrade: true,
    canRepair: false,
    questIds: Object.freeze(['bounty_pyrax_ashwing']),
    shopStock: Object.freeze(['elixir_overdrive', 'dragon_scale', 'charm_heartroot']),
    dialogs: Object.freeze({
      root: Object.freeze({
        text: 'Dein Begleiter spuert die Resonanz des Himmels. Mit H rufst du dein Reittier und mit F steigst du in den Drachenflug auf.',
        choices: Object.freeze([
          Object.freeze({ id: 'flight', label: 'Was muss ich ueber Drachenbosse wissen?', next: 'flight' })
        ])
      }),
      flight: Object.freeze({
        text: 'Achte auf ihre Telegraph-Phasen und nutze Ausweichen oder Parieren fuer Overdrive-Ladung. Pyrax wartet in der Emberforge Range.',
        choices: Object.freeze([
          Object.freeze({ id: 'back', label: 'Zurueck', next: 'root' })
        ])
      })
    })
  }),
  Object.freeze({
    id: 'npc_kael_shrinekeeper',
    name: 'Schreinwaechter Kael',
    role: 'shrinekeeper',
    regionId: 'auralis',
    position: Object.freeze({ x: -6.5, z: 7.0 }),
    accentColor: '#78e8a8',
    cloakColor: '#1d4436',
    canTrade: false,
    canRepair: false,
    questIds: Object.freeze(['sq_frostspire_observatory']),
    shopStock: Object.freeze([]),
    dialogs: Object.freeze({
      root: Object.freeze({
        text: 'Jeder aktivierte Wegschrein verknuepft die Kontinente dauerhaft auf deiner Weltkarte. Oeffne sie jederzeit mit M.',
        choices: Object.freeze([
          Object.freeze({ id: 'shrines', label: 'Wie finde ich neue Wegschreine?', next: 'shrines' })
        ])
      }),
      shrines: Object.freeze({
        text: 'Folge dem leuchtenden Pfad und den Markierungen auf deiner Minimap. Sobald du dich naeherst, schaltet sich die Schnellreise frei.',
        choices: Object.freeze([
          Object.freeze({ id: 'back', label: 'Zurueck', next: 'root' })
        ])
      })
    })
  }),
  Object.freeze({
    id: 'npc_freya_frost',
    name: 'Eis-Chronistin Freya',
    role: 'questgiver',
    regionId: 'frostspire',
    position: Object.freeze({ x: -6.5, z: 4.0 }),
    accentColor: '#8ad8ff',
    cloakColor: '#1f3b52',
    canTrade: false,
    canRepair: false,
    questIds: Object.freeze(['sq_frostspire_observatory']),
    shopStock: Object.freeze([]),
    dialogs: Object.freeze({
      root: Object.freeze({
        text: 'Die Gipfel von Frostspire fluestern in klaren Naechten. Unsere Messkristalle zeigen ungewöhnliche Aetherstroeme.',
        choices: Object.freeze([
          Object.freeze({ id: 'peaks', label: 'Was lauert hinter den Gletschern?', next: 'peaks' })
        ])
      }),
      peaks: Object.freeze({
        text: 'Cryovar kreist ueber dem Observatorium. Halte Frostschutz-Ruestungen bereit.',
        choices: Object.freeze([
          Object.freeze({ id: 'back', label: 'Zurueck', next: 'root' })
        ])
      })
    })
  }),
  Object.freeze({
    id: 'npc_torvald_frostsmith',
    name: 'Runenschmied Torvald',
    role: 'merchant',
    regionId: 'frostspire',
    position: Object.freeze({ x: 6.0, z: -4.5 }),
    accentColor: '#76c7f0',
    cloakColor: '#253947',
    canTrade: true,
    canRepair: true,
    questIds: Object.freeze([]),
    shopStock: Object.freeze(['potion_hp', 'tonic_stamina', 'spear_frostspire', 'mail_cryovar', 'aether_shard']),
    dialogs: Object.freeze({
      root: Object.freeze({
        text: 'Im Eis haertet Stahl doppelt so scharf. Sieh dir meine Frostspeere und Kettenruestungen an.',
        choices: Object.freeze([])
      })
    })
  }),
  Object.freeze({
    id: 'npc_ignis_forgemaster',
    name: 'Glutmeister Ignis',
    role: 'merchant',
    regionId: 'emberforge',
    position: Object.freeze({ x: -5.5, z: -5.0 }),
    accentColor: '#ff8a4c',
    cloakColor: '#542219',
    canTrade: true,
    canRepair: true,
    questIds: Object.freeze(['mq_emberforge_trial', 'bounty_pyrax_ashwing']),
    shopStock: Object.freeze(['potion_hp', 'elixir_overdrive', 'greatsword_emberforge', 'aegis_nyxflame', 'sun_ore']),
    dialogs: Object.freeze({
      root: Object.freeze({
        text: 'In der Emberforge Range zaehlen nur Hitze, Disziplin und sauberes Timing. Beweise dich in der Pruefung der Glut.',
        choices: Object.freeze([])
      })
    })
  }),
  Object.freeze({
    id: 'npc_marina_tide',
    name: 'Gezeiten-Haendlerin Marina',
    role: 'merchant',
    regionId: 'tideglass',
    position: Object.freeze({ x: 5.0, z: 3.5 }),
    accentColor: '#5ef0e0',
    cloakColor: '#194a4f',
    canTrade: true,
    canRepair: true,
    questIds: Object.freeze([]),
    shopStock: Object.freeze(['potion_hp', 'tonic_stamina', 'mantle_tideglass', 'rune_thread', 'charm_heartroot']),
    dialogs: Object.freeze({
      root: Object.freeze({
        text: 'Frisch von den Sandbaenken der Tideglass Isles: Gezeitenmaentel, Heiltraenke und feinster Runenfaden.',
        choices: Object.freeze([])
      })
    })
  }),
  Object.freeze({
    id: 'npc_sylvan_warden',
    name: 'Waldlaeufer Sylvan',
    role: 'questgiver',
    regionId: 'verdant',
    position: Object.freeze({ x: -5.0, z: 4.5 }),
    accentColor: '#7be08a',
    cloakColor: '#1f4526',
    canTrade: true,
    canRepair: false,
    questIds: Object.freeze(['sq_whisperwood_shards']),
    shopStock: Object.freeze(['potion_hp', 'tunic_whisperwood', 'charm_heartroot', 'rune_thread']),
    dialogs: Object.freeze({
      root: Object.freeze({
        text: 'Unter dem dichten Blaetterdach von Verdant Canopy ruhen alte Aetherwurzeln. Sammle Splitter und schuetze den Hain.',
        choices: Object.freeze([])
      })
    })
  }),
  Object.freeze({
    id: 'npc_vesper_umbral',
    name: 'Schatten-Alchemist Vesper',
    role: 'merchant',
    regionId: 'umbral',
    position: Object.freeze({ x: 5.5, z: -3.5 }),
    accentColor: '#b58cff',
    cloakColor: '#2d2240',
    canTrade: true,
    canRepair: false,
    questIds: Object.freeze([]),
    shopStock: Object.freeze(['elixir_overdrive', 'potion_hp', 'shroud_umbral', 'aether_shard', 'dragon_scale']),
    dialogs: Object.freeze({
      root: Object.freeze({
        text: 'Der Nebel des Umbral Mire verbirgt seltene Essenzen. Meine Elixiere halten deinen Overdrive auf Hoechstleistung.',
        choices: Object.freeze([])
      })
    })
  }),
  Object.freeze({
    id: 'npc_solaris_nomad',
    name: 'Sonnennavigator Solaris',
    role: 'shrinekeeper',
    regionId: 'sunscar',
    position: Object.freeze({ x: -6.0, z: -3.5 }),
    accentColor: '#f5c76b',
    cloakColor: '#523b18',
    canTrade: true,
    canRepair: true,
    questIds: Object.freeze([]),
    shopStock: Object.freeze(['tonic_stamina', 'band_sunscar', 'signet_voltaryn', 'sun_ore']),
    dialogs: Object.freeze({
      root: Object.freeze({
        text: 'Die Duenen der Sunscar Expanse verschieben jeden Pfad. Mit einem guten Ring und klarem Kompass verlierst du nie die Richtung.',
        choices: Object.freeze([])
      })
    })
  }),
  Object.freeze({
    id: 'npc_orion_starwarden',
    name: 'Sternenwaechter Orion',
    role: 'dragonmaster',
    regionId: 'celestial',
    position: Object.freeze({ x: 5.5, z: 4.0 }),
    accentColor: '#a8b8ff',
    cloakColor: '#232854',
    canTrade: true,
    canRepair: true,
    questIds: Object.freeze(['bounty_astraeon_starwarden']),
    shopStock: Object.freeze(['scepter_astraeon', 'sigil_celestial_star', 'elixir_overdrive', 'dragon_scale']),
    dialogs: Object.freeze({
      root: Object.freeze({
        text: 'Du hast die Celestial Reaches erreicht. Nur geuebte Reisende bestehen gegen Astraeon den Sternenwaechter.',
        choices: Object.freeze([])
      })
    })
  })
]);

const npcById = new Map(kWorldNpcCatalog.map((npc) => [npc.id, npc]));

export function getNpcById(npcId) {
  if (typeof npcId !== 'string' || !npcById.has(npcId)) return null;
  return npcById.get(npcId);
}

export function getNpcsForRegion(regionId) {
  if (typeof regionId !== 'string') return [];
  return kWorldNpcCatalog.filter((npc) => npc.regionId === regionId);
}

export function findNearbyNpc(regionId, position, radius = NPC_INTERACT_RADIUS) {
  if (!position || !Number.isFinite(position.x) || !Number.isFinite(position.z)) return null;
  const maxRadius = Number.isFinite(radius) && radius > 0 ? radius : NPC_INTERACT_RADIUS;
  let closest = null;
  let bestDist = Infinity;
  for (const npc of getNpcsForRegion(regionId)) {
    const dist = Math.hypot(position.x - npc.position.x, position.z - npc.position.z);
    if (dist <= maxRadius && dist < bestDist) {
      bestDist = dist;
      closest = { npc, distance: dist };
    }
  }
  return closest;
}

export function getNpcQuestStatus(npc, rpgState) {
  if (!npc || !Array.isArray(npc.questIds) || !npc.questIds.length || !rpgState) return 'none';
  const active = rpgState.quests?.active || {};
  const completed = new Set(rpgState.quests?.completed || []);
  let hasAvailable = false;
  let hasActive = false;
  for (const qid of npc.questIds) {
    if (!kRpgQuestCatalog[qid]) continue;
    if (active[qid]) {
      if (isQuestReadyToComplete(rpgState, qid)) return 'turnin';
      hasActive = true;
    } else if (!completed.has(qid)) {
      hasAvailable = true;
    }
  }
  if (hasAvailable) return 'available';
  if (hasActive) return 'active';
  return 'none';
}

export function getNpcQuestsSummary(npcId, rpgState) {
  const npc = getNpcById(npcId);
  if (!npc || !rpgState) return [];
  const active = rpgState.quests?.active || {};
  const completed = new Set(rpgState.quests?.completed || []);
  const list = [];
  for (const qid of npc.questIds) {
    const def = kRpgQuestCatalog[qid];
    if (!def) continue;
    const isCompleted = completed.has(qid);
    const activeEntry = active[qid] || null;
    const ready = activeEntry ? isQuestReadyToComplete(rpgState, qid) : false;
    list.push({
      id: qid,
      title: def.title,
      type: def.type,
      description: def.description,
      rewardXp: def.rewardXp,
      rewardGold: def.rewardGold,
      status: isCompleted ? 'completed' : ready ? 'turnin' : activeEntry ? 'active' : 'available',
      objectives: def.objectives.map((obj) => ({
        id: obj.id,
        label: obj.label,
        current: activeEntry ? (activeEntry.progress?.[obj.id] || 0) : (isCompleted ? obj.target : 0),
        target: obj.target
      }))
    });
  }
  return list;
}

export function getNpcDialogNode(npcId, nodeId = 'root', rpgState = null) {
  const npc = getNpcById(npcId);
  if (!npc) return null;
  const safeNodeId = typeof nodeId === 'string' && Object.hasOwn(npc.dialogs, nodeId) ? nodeId : 'root';
  const node = npc.dialogs[safeNodeId];
  return {
    npcId: npc.id,
    npcName: npc.name,
    role: npc.role,
    roleLabel: kNpcRoles[npc.role] || npc.role,
    nodeId: safeNodeId,
    text: node.text,
    choices: node.choices.map((c) => ({ ...c })),
    questStatus: getNpcQuestStatus(npc, rpgState),
    canTrade: npc.canTrade,
    canRepair: npc.canRepair
  };
}

export function getNpcShopCatalog(npcId) {
  const npc = getNpcById(npcId);
  if (!npc || !npc.canTrade) return [];
  const items = [];
  for (const itemId of npc.shopStock) {
    const def = kRpgItemCatalog[itemId];
    const price = kNpcItemPrices[itemId];
    if (!def || !price) continue;
    items.push({
      id: def.id,
      name: def.name,
      category: def.category,
      slot: def.slot || null,
      rarity: def.rarity,
      description: def.description,
      buyPrice: price.buy,
      sellPrice: price.sell
    });
  }
  return items;
}

export function getItemSellPrice(itemId) {
  const price = kNpcItemPrices[itemId];
  return price ? price.sell : 8;
}

export function buyFromNpc(rpgState, npcId, itemId, quantity = 1) {
  const npc = getNpcById(npcId);
  if (!npc) return { ok: false, error: 'Unbekannter NPC.' };
  if (!npc.canTrade) return { ok: false, error: 'Dieser NPC betreibt keinen Handel.' };
  if (!npc.shopStock.includes(itemId)) return { ok: false, error: 'Dieser Gegenstand ist hier nicht im Angebot.' };
  const qty = Number.isInteger(quantity) && quantity > 0 && quantity <= 20 ? quantity : 0;
  if (!qty) return { ok: false, error: 'Ungueltige Menge.' };
  const priceEntry = kNpcItemPrices[itemId];
  const itemDef = kRpgItemCatalog[itemId];
  if (!priceEntry || !itemDef) return { ok: false, error: 'Unbekannter Gegenstand.' };
  const totalCost = priceEntry.buy * qty;
  const currentGold = Number.isFinite(rpgState?.gold) ? rpgState.gold : 0;
  if (currentGold < totalCost) {
    return { ok: false, error: 'Nicht genug Gold (' + totalCost + ' benoetigt).' };
  }
  const added = addItem(rpgState, itemId, qty);
  if (!added.ok) return added;
  const nextState = {
    ...added.state,
    gold: Math.max(0, currentGold - totalCost)
  };
  return {
    ok: true,
    state: nextState,
    itemId,
    itemName: itemDef.name,
    quantity: qty,
    spent: totalCost
  };
}

export function sellToNpc(rpgState, npcId, itemId, quantity = 1) {
  const npc = getNpcById(npcId);
  if (!npc) return { ok: false, error: 'Unbekannter NPC.' };
  if (!npc.canTrade) return { ok: false, error: 'Dieser NPC kauft keine Waren an.' };
  const qty = Number.isInteger(quantity) && quantity > 0 && quantity <= 20 ? quantity : 0;
  if (!qty) return { ok: false, error: 'Ungueltige Menge.' };
  const itemDef = kRpgItemCatalog[itemId];
  if (!itemDef) return { ok: false, error: 'Unbekannter Gegenstand.' };
  const owned = countInventoryItem(rpgState, itemId);
  if (owned < qty) return { ok: false, error: 'Nicht genug Stueck im Inventar.' };
  const removed = removeItem(rpgState, itemId, qty);
  if (!removed.ok) return removed;
  const earned = getItemSellPrice(itemId) * qty;
  const currentGold = Number.isFinite(removed.state.gold) ? removed.state.gold : 0;
  const nextState = {
    ...removed.state,
    gold: currentGold + earned
  };
  return {
    ok: true,
    state: nextState,
    itemId,
    itemName: itemDef.name,
    quantity: qty,
    earned
  };
}

export function getRepairCost(rpgState) {
  if (!rpgState || !rpgState.equipment) return 0;
  const equippedCount = Object.values(rpgState.equipment).filter(Boolean).length;
  return equippedCount > 0 ? NPC_REPAIR_BASE_COST + equippedCount * 6 : 0;
}

export function repairEquipmentWithNpc(rpgState, npcId) {
  const npc = getNpcById(npcId);
  if (!npc) return { ok: false, error: 'Unbekannter NPC.' };
  if (!npc.canRepair) return { ok: false, error: 'Dieser NPC bietet keine Schmiede-Reparatur an.' };
  const equippedCount = Object.values(rpgState?.equipment || {}).filter(Boolean).length;
  if (!equippedCount) return { ok: false, error: 'Keine ausgeruesteten Gegenstaende zum Reparieren.' };
  const cost = getRepairCost(rpgState);
  const currentGold = Number.isFinite(rpgState.gold) ? rpgState.gold : 0;
  if (currentGold < cost) {
    return { ok: false, error: 'Nicht genug Gold fuer die Reparatur (' + cost + ' Gold).' };
  }
  const nextState = {
    ...rpgState,
    gold: Math.max(0, currentGold - cost)
  };
  return {
    ok: true,
    state: nextState,
    repairedCount: equippedCount,
    cost
  };
}

export function acceptNpcQuest(rpgState, npcId, questId) {
  const npc = getNpcById(npcId);
  if (!npc) return { ok: false, error: 'Unbekannter NPC.' };
  if (!npc.questIds.includes(questId)) return { ok: false, error: 'Dieser NPC vergibt diese Quest nicht.' };
  return acceptQuest(rpgState, questId);
}

export function completeNpcQuest(rpgState, npcId, questId) {
  const npc = getNpcById(npcId);
  if (!npc) return { ok: false, error: 'Unbekannter NPC.' };
  if (!npc.questIds.includes(questId)) return { ok: false, error: 'Dieser NPC schliesst diese Quest nicht ab.' };
  return completeQuest(rpgState, questId);
}
