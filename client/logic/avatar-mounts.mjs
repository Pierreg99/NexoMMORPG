/**
 * NexoMMORPG Slice N4 — Pure DOM-/Three.js-free Avatar, Skin, Dragon Mount,
 * Companion & Local-Simulation MMO Feed Engine.
 * Zero DOM or Three.js dependencies; fail-closed on invalid IDs or unsafe paths.
 */

export const AVATAR_MOUNT_SAVE_KEY = 'nexo.avatarMounts.v1';
export const AVATAR_MOUNT_SCHEMA_VERSION = 1;

const SAFE_ID_RE = /^[a-z0-9][a-z0-9-]{0,63}$/;
const SAFE_GLB_PATH_RE = /^assets\/(?:models|characters\/pilot)\/[a-z0-9][a-z0-9-]*\.glb$/;
const HEX_COLOR_RE = /^#[0-9a-fA-F]{6}$/;

const ELEMENT_MOUNT_TUNING = Object.freeze({
  water:  { groundSpeedMult: 1.65, flightSpeedMult: 2.15, flightAltitude: 3.4 },
  fire:   { groundSpeedMult: 1.70, flightSpeedMult: 2.25, flightAltitude: 3.8 },
  ice:    { groundSpeedMult: 1.55, flightSpeedMult: 2.05, flightAltitude: 3.2 },
  nature: { groundSpeedMult: 1.60, flightSpeedMult: 2.10, flightAltitude: 3.3 },
  shadow: { groundSpeedMult: 1.75, flightSpeedMult: 2.30, flightAltitude: 3.6 },
  storm:  { groundSpeedMult: 1.80, flightSpeedMult: 2.40, flightAltitude: 4.1 },
  astral: { groundSpeedMult: 1.75, flightSpeedMult: 2.45, flightAltitude: 4.3 },
  earth:  { groundSpeedMult: 1.50, flightSpeedMult: 1.95, flightAltitude: 2.9 },
  void:   { groundSpeedMult: 1.75, flightSpeedMult: 2.35, flightAltitude: 3.9 }
});

const DEFAULT_MOUNT_TUNING = Object.freeze({
  groundSpeedMult: 1.65,
  flightSpeedMult: 2.15,
  flightAltitude: 3.4
});

const SIMULATED_PARTY_ROSTER = Object.freeze([
  Object.freeze({
    id: 'npc-lyra',
    name: 'Lyra Voss',
    role: 'Tank',
    roleLabel: 'Aegis-Waechter',
    hpPct: 96,
    maxHp: 1480,
    status: 'Bereit',
    simulated: true
  }),
  Object.freeze({
    id: 'npc-kael',
    name: 'Kael Draven',
    role: 'DPS',
    roleLabel: 'Rift-Klinge',
    hpPct: 88,
    maxHp: 1120,
    status: 'Spaeht voraus',
    simulated: true
  }),
  Object.freeze({
    id: 'npc-soren',
    name: 'Soren Tide',
    role: 'Healer',
    roleLabel: 'Gezeiten-Mystiker',
    hpPct: 100,
    maxHp: 1040,
    status: 'Segen aktiv',
    simulated: true
  })
]);

const LOCAL_WORLD_EVENT_POOL = Object.freeze([
  { category: 'dragon', text: 'Neralyth zieht ueber die Gezeitenklippen von Auralis.' },
  { category: 'shrine', text: 'Ein Wegschrein im Becken resoniert mit frischer Nexus-Essenz.' },
  { category: 'weather', text: 'Hoehenwinde drehen: Aufwind fuer Drachenfluege verstaerkt.' },
  { category: 'party', text: 'Lyra Voss meldet ruhige Perimeter-Werte am Westtor.' },
  { category: 'dragon', text: 'Voltaryn wurde am Horizont ueber Sunscar gesichtet.' },
  { category: 'shrine', text: 'Kristallsplitter nahe der alten Bruecke leuchten heller.' },
  { category: 'party', text: 'Soren Tide erneuert den Gruppen-Schutzsegen.' },
  { category: 'weather', text: 'Aether-Schimmer breitet sich ueber dem Auralis-Becken aus.' }
]);

const PARTY_STATUS_POOL = Object.freeze([
  'Bereit',
  'Sichert Flanke',
  'Segen aktiv',
  'Spaeht voraus',
  'Haltelinie stabil'
]);

const DEFAULT_WISP_COMPANION = Object.freeze({
  id: 'auralis-wisp',
  name: 'Auralis Lichtfunke',
  title: 'Aether-Begleiter',
  kind: 'wisp',
  element: 'astral',
  glbPath: null,
  colors: Object.freeze(['#5af0fc', '#32c9de', '#e0edf2']),
  orbitRadius: 1.35,
  orbitHeight: 1.85,
  orbitSpeed: 1.45
});

/**
 * Validates that a model path is a safe relative GLB inside assets/models or assets/characters/pilot.
 * Returns normalized path or null (fail-closed).
 */
export function validateGlbPath(filePath) {
  if (typeof filePath !== 'string') return null;
  const trimmed = filePath.trim();
  if (!trimmed || trimmed.includes('..') || trimmed.includes('\\')) return null;
  if (!SAFE_GLB_PATH_RE.test(trimmed)) return null;
  return trimmed;
}

function isSafeId(value) {
  return typeof value === 'string' && SAFE_ID_RE.test(value);
}

function sanitizeHexColor(value, fallback = '#5af0fc') {
  return typeof value === 'string' && HEX_COLOR_RE.test(value) ? value.toLowerCase() : fallback;
}

function normalizeLabel(value, fallback) {
  if (typeof value !== 'string') return fallback;
  const clean = value.trim();
  return clean.length > 0 ? clean.slice(0, 80) : fallback;
}

/**
 * Normalizes pilot models, catalog avatars, cosmetic skins, dragon mounts & companions.
 * Fail-closed: skips malformed or unsafe entries rather than trusting raw JSON.
 */
export function buildAvatarCatalog({
  pilotModelsData = null,
  catalogData = null,
  skinsData = null,
  dragonsData = null
} = {}) {
  const avatars = [];
  const avatarById = new Map();

  const knownModelPaths = new Set();
  if (Array.isArray(catalogData?.assets)) {
    for (const item of catalogData.assets) {
      const safePath = validateGlbPath(item?.file);
      if (safePath) knownModelPaths.add(safePath);
    }
  }

  const pushAvatar = (entry, source) => {
    if (!entry || typeof entry !== 'object') return;
    if (entry.category && entry.category !== 'avatar') return;
    if (!isSafeId(entry.id) || avatarById.has(entry.id)) return;
    const glbPath = validateGlbPath(entry.file);
    if (!glbPath) return;
    const record = Object.freeze({
      id: entry.id,
      label: normalizeLabel(entry.label, entry.id),
      variant: typeof entry.variant === 'string' ? entry.variant : (entry.style || 'standard'),
      rig: typeof entry.rig === 'string' ? entry.rig : (pilotModelsData?.rigFamily || 'nexo-humanoid-v1'),
      style: typeof entry.style === 'string' ? entry.style : 'physical-procedural',
      glbPath,
      source,
      animations: Array.isArray(entry.clips)
        ? Object.freeze(entry.clips.filter(c => typeof c === 'string'))
        : Object.freeze(Array.isArray(pilotModelsData?.animations) ? [...pilotModelsData.animations] : ['Idle', 'Walk', 'Run'])
    });
    avatars.push(record);
    avatarById.set(record.id, record);
  };

  if (Array.isArray(pilotModelsData?.assets)) {
    for (const entry of pilotModelsData.assets) pushAvatar(entry, 'pilot');
  }
  if (Array.isArray(catalogData?.assets)) {
    for (const entry of catalogData.assets) pushAvatar(entry, 'catalog');
  }

  const skins = [];
  const skinById = new Map();
  if (Array.isArray(skinsData?.skins)) {
    for (const raw of skinsData.skins) {
      if (!raw || typeof raw !== 'object' || !isSafeId(raw.id) || skinById.has(raw.id)) continue;
      const c = raw.colors;
      if (!c || typeof c !== 'object') continue;
      if (
        !HEX_COLOR_RE.test(c.base || '') ||
        !HEX_COLOR_RE.test(c.secondary || '') ||
        !HEX_COLOR_RE.test(c.trim || '') ||
        !HEX_COLOR_RE.test(c.glow || '')
      ) {
        continue;
      }
      const record = Object.freeze({
        id: raw.id,
        name: normalizeLabel(raw.name, raw.id),
        biome: normalizeLabel(raw.biome, 'Auralis Basin'),
        rarity: typeof raw.rarity === 'string' ? raw.rarity : 'starter',
        cosmeticOnly: true,
        colors: Object.freeze({
          base: c.base.toLowerCase(),
          secondary: c.secondary.toLowerCase(),
          trim: c.trim.toLowerCase(),
          glow: c.glow.toLowerCase()
        })
      });
      skins.push(record);
      skinById.set(record.id, record);
    }
  }

  const mounts = [];
  const mountById = new Map();
  const companions = [DEFAULT_WISP_COMPANION];
  const companionById = new Map([[DEFAULT_WISP_COMPANION.id, DEFAULT_WISP_COMPANION]]);

  const rawCreatures = Array.isArray(dragonsData?.creatures) ? dragonsData.creatures : [];
  // Sort mountCandidate dragons first while keeping deterministic order
  const orderedCreatures = [...rawCreatures].sort((a, b) => Number(Boolean(b?.mountCandidate)) - Number(Boolean(a?.mountCandidate)));

  for (const raw of orderedCreatures) {
    if (!raw || typeof raw !== 'object' || !isSafeId(raw.id) || mountById.has(raw.id)) continue;
    const element = typeof raw.element === 'string' ? raw.element.toLowerCase() : 'astral';
    const tuning = ELEMENT_MOUNT_TUNING[element] || DEFAULT_MOUNT_TUNING;
    const candidatePath = validateGlbPath(raw.glbPath || ('assets/models/' + raw.id + '.glb'));
    const glbPath = candidatePath && (knownModelPaths.size === 0 || knownModelPaths.has(candidatePath))
      ? candidatePath
      : null;

    const palette = Array.isArray(raw.colors) && raw.colors.length > 0
      ? raw.colors.map(col => sanitizeHexColor(col))
      : ['#5af0fc', '#284c7d', '#e0edf2'];

    const mountRecord = Object.freeze({
      id: raw.id,
      name: normalizeLabel(raw.name, raw.id),
      title: normalizeLabel(raw.title, 'Drachenreittier'),
      element,
      biome: normalizeLabel(raw.biome, 'auralis'),
      rarity: typeof raw.rarity === 'string' ? raw.rarity : 'rare',
      role: typeof raw.role === 'string' ? raw.role : 'mount',
      mountCandidate: Boolean(raw.mountCandidate),
      glbPath,
      colors: Object.freeze(palette),
      groundSpeedMult: tuning.groundSpeedMult,
      flightSpeedMult: tuning.flightSpeedMult,
      flightAltitude: tuning.flightAltitude,
      fallbackRig: Object.freeze({
        kind: 'procedural-wing-glider',
        wingSpan: 3.4,
        bodyLength: 2.6,
        primaryColor: palette[0],
        accentColor: palette[1] || palette[0],
        glowColor: palette[2] || palette[0]
      })
    });
    mounts.push(mountRecord);
    mountById.set(mountRecord.id, mountRecord);

    const compId = 'mini-' + raw.id;
    if (!companionById.has(compId)) {
      const compRecord = Object.freeze({
        id: compId,
        name: mountRecord.name + ' (Jungdrache)',
        title: mountRecord.title,
        kind: 'dragon-companion',
        element: mountRecord.element,
        glbPath: mountRecord.glbPath,
        colors: mountRecord.colors,
        orbitRadius: 1.75,
        orbitHeight: 1.65,
        orbitSpeed: 0.95
      });
      companions.push(compRecord);
      companionById.set(compId, compRecord);
    }
  }

  return Object.freeze({
    avatars: Object.freeze(avatars),
    skins: Object.freeze(skins),
    mounts: Object.freeze(mounts),
    companions: Object.freeze(companions),
    byId: Object.freeze({
      avatars: avatarById,
      skins: skinById,
      mounts: mountById,
      companions: companionById
    })
  });
}

/**
 * Creates the explicitly offline / local-simulation Party & World-Event Feed.
 */
export function createLocalWorldFeed() {
  return {
    isSimulated: true,
    modeLabel: 'Local Simulation (Offline)',
    party: SIMULATED_PARTY_ROSTER.map(member => ({ ...member })),
    events: [
      {
        id: 'evt-1',
        category: 'system',
        text: 'Lokale Auralis-Simulation aktiv (Offline-Modus, keine Serververbindung).',
        timestampSec: 0,
        simulated: true
      },
      {
        id: 'evt-2',
        category: 'party',
        text: 'Simulierte Gruppe bereit: Lyra Voss, Kael Draven und Soren Tide.',
        timestampSec: 0,
        simulated: true
      }
    ],
    floatingTexts: [],
    elapsedSec: 0,
    nextEventAtSec: 9,
    eventSeq: 2,
    floatSeq: 0
  };
}

/**
 * Initializes Slice N4 Avatar, Skin, Mount, Companion & Local World Feed state.
 */
export function createAvatarMountState(catalog, options = {}) {
  const avatarMap = catalog?.byId?.avatars;
  const skinMap = catalog?.byId?.skins;
  const mountMap = catalog?.byId?.mounts;
  const companionMap = catalog?.byId?.companions;

  const activeAvatarId = (typeof options.avatarId === 'string' && avatarMap?.has(options.avatarId))
    ? options.avatarId
    : (catalog?.avatars?.[0]?.id || null);

  const activeSkinId = (typeof options.skinId === 'string' && skinMap?.has(options.skinId))
    ? options.skinId
    : (catalog?.skins?.[0]?.id || null);

  const selectedMountId = (typeof options.mountId === 'string' && mountMap?.has(options.mountId))
    ? options.mountId
    : (catalog?.mounts?.[0]?.id || null);

  const activeCompanionId = (typeof options.companionId === 'string' && companionMap?.has(options.companionId))
    ? options.companionId
    : null;

  return {
    schemaVersion: AVATAR_MOUNT_SCHEMA_VERSION,
    activeAvatarId,
    activeSkinId,
    selectedMountId,
    mounted: false,
    flying: false,
    activeCompanionId,
    swapHistory: [],
    feed: createLocalWorldFeed()
  };
}

function appendHistory(history, entry) {
  const next = [...(Array.isArray(history) ? history : []), entry];
  return next.length > 20 ? next.slice(next.length - 20) : next;
}

export function selectAvatar(state, catalog, avatarId, nowMs = Date.now()) {
  if (!state || !isSafeId(avatarId)) {
    return { ok: false, reason: 'invalid-avatar', state };
  }
  const avatar = catalog?.byId?.avatars?.get(avatarId);
  if (!avatar || !validateGlbPath(avatar.glbPath)) {
    return { ok: false, reason: 'invalid-avatar', state };
  }
  const changed = state.activeAvatarId !== avatar.id;
  if (!changed) {
    return { ok: true, changed: false, avatar, state };
  }
  const nextState = {
    ...state,
    activeAvatarId: avatar.id,
    swapHistory: appendHistory(state.swapHistory, {
      kind: 'avatar',
      from: state.activeAvatarId,
      to: avatar.id,
      at: nowMs
    })
  };
  return { ok: true, changed: true, avatar, state: nextState };
}

export function selectSkin(state, catalog, skinId, nowMs = Date.now()) {
  if (!state || !isSafeId(skinId)) {
    return { ok: false, reason: 'invalid-skin', state };
  }
  const skin = catalog?.byId?.skins?.get(skinId);
  if (!skin) {
    return { ok: false, reason: 'invalid-skin', state };
  }
  const changed = state.activeSkinId !== skin.id;
  if (!changed) {
    return { ok: true, changed: false, skin, state };
  }
  const nextState = {
    ...state,
    activeSkinId: skin.id,
    swapHistory: appendHistory(state.swapHistory, {
      kind: 'skin',
      from: state.activeSkinId,
      to: skin.id,
      at: nowMs
    })
  };
  return { ok: true, changed: true, skin, state: nextState };
}

export function summonMount(state, catalog, mountId = state?.selectedMountId, nowMs = Date.now()) {
  if (!state || !isSafeId(mountId)) {
    return { ok: false, reason: 'invalid-mount', state };
  }
  const mount = catalog?.byId?.mounts?.get(mountId);
  if (!mount) {
    return { ok: false, reason: 'invalid-mount', state };
  }
  const switching = state.selectedMountId !== mount.id;
  const nextState = {
    ...state,
    selectedMountId: mount.id,
    mounted: true,
    flying: state.mounted && !switching ? state.flying : false,
    swapHistory: appendHistory(state.swapHistory, {
      kind: 'mount',
      from: state.mounted ? state.selectedMountId : null,
      to: mount.id,
      at: nowMs
    })
  };
  return { ok: true, mount, state: nextState };
}

export function dismount(state, nowMs = Date.now()) {
  if (!state) return { ok: false, reason: 'invalid-state', state };
  if (!state.mounted) {
    return { ok: true, changed: false, state };
  }
  const nextState = {
    ...state,
    mounted: false,
    flying: false,
    swapHistory: appendHistory(state.swapHistory, {
      kind: 'mount',
      from: state.selectedMountId,
      to: null,
      at: nowMs
    })
  };
  return { ok: true, changed: true, state: nextState };
}

export function toggleMount(state, catalog, mountId = state?.selectedMountId, nowMs = Date.now()) {
  if (!state) return { ok: false, reason: 'invalid-state', state };
  if (state.mounted && (!mountId || mountId === state.selectedMountId)) {
    return dismount(state, nowMs);
  }
  return summonMount(state, catalog, mountId || state.selectedMountId, nowMs);
}

export function setMountFlight(state, catalog, flying) {
  if (!state || typeof flying !== 'boolean') {
    return { ok: false, reason: 'invalid-flight-flag', state };
  }
  if (flying && !state.mounted) {
    return { ok: false, reason: 'not-mounted', state };
  }
  const mount = catalog?.byId?.mounts?.get(state.selectedMountId);
  if (flying && !mount) {
    return { ok: false, reason: 'invalid-mount', state };
  }
  if (state.flying === flying) {
    return { ok: true, changed: false, flying, state };
  }
  return {
    ok: true,
    changed: true,
    flying,
    state: {
      ...state,
      flying
    }
  };
}

export function summonCompanion(state, catalog, companionId, nowMs = Date.now()) {
  if (!state || !isSafeId(companionId)) {
    return { ok: false, reason: 'invalid-companion', state };
  }
  const companion = catalog?.byId?.companions?.get(companionId);
  if (!companion) {
    return { ok: false, reason: 'invalid-companion', state };
  }
  const changed = state.activeCompanionId !== companion.id;
  if (!changed) {
    return { ok: true, changed: false, companion, state };
  }
  const nextState = {
    ...state,
    activeCompanionId: companion.id,
    swapHistory: appendHistory(state.swapHistory, {
      kind: 'companion',
      from: state.activeCompanionId,
      to: companion.id,
      at: nowMs
    })
  };
  return { ok: true, changed: true, companion, state: nextState };
}

export function dismissCompanion(state, nowMs = Date.now()) {
  if (!state) return { ok: false, reason: 'invalid-state', state };
  if (!state.activeCompanionId) {
    return { ok: true, changed: false, state };
  }
  const nextState = {
    ...state,
    activeCompanionId: null,
    swapHistory: appendHistory(state.swapHistory, {
      kind: 'companion',
      from: state.activeCompanionId,
      to: null,
      at: nowMs
    })
  };
  return { ok: true, changed: true, state: nextState };
}

/**
 * Returns movement modifiers for the 3D movement loop.
 * Fail-closed to baseline walking modifiers if unmounted or mount is unknown.
 */
export function getMovementModifiers(state, catalog) {
  if (!state?.mounted) {
    return {
      speedMultiplier: 1.0,
      altitudeOffset: 0,
      mounted: false,
      flying: false,
      mountId: null
    };
  }
  const mount = catalog?.byId?.mounts?.get(state.selectedMountId);
  if (!mount) {
    return {
      speedMultiplier: 1.0,
      altitudeOffset: 0,
      mounted: false,
      flying: false,
      mountId: null
    };
  }
  if (state.flying) {
    return {
      speedMultiplier: mount.flightSpeedMult,
      altitudeOffset: mount.flightAltitude,
      mounted: true,
      flying: true,
      mountId: mount.id
    };
  }
  return {
    speedMultiplier: mount.groundSpeedMult,
    altitudeOffset: 0.72,
    mounted: true,
    flying: false,
    mountId: mount.id
  };
}

/**
 * Pushes a floating combat/status text entry into the local feed overlay queue.
 */
export function pushFloatingText(state, { text, kind = 'info', durationSec = 2.2 } = {}) {
  if (!state?.feed || typeof text !== 'string') return state;
  const clean = text.trim().slice(0, 80);
  if (!clean) return state;
  const duration = Number.isFinite(durationSec) ? Math.max(0.4, Math.min(8, durationSec)) : 2.2;
  const seq = (state.feed.floatSeq || 0) + 1;
  const entry = {
    id: 'flt-' + seq,
    text: clean,
    kind: typeof kind === 'string' ? kind : 'info',
    age: 0,
    ttl: duration,
    duration
  };
  const nextList = [...(state.feed.floatingTexts || []), entry];
  const capped = nextList.length > 10 ? nextList.slice(nextList.length - 10) : nextList;
  return {
    ...state,
    feed: {
      ...state.feed,
      floatSeq: seq,
      floatingTexts: capped
    }
  };
}

/**
 * Steps the local-simulation party & world event feed deterministically.
 */
export function stepWorldFeed(state, dtSeconds, rng = Math.random) {
  if (!state?.feed) return { state, emittedEvent: null };
  const dt = Number.isFinite(dtSeconds) ? Math.max(0, Math.min(5, dtSeconds)) : 0;
  const feed = state.feed;
  const elapsedSec = feed.elapsedSec + dt;

  const floatingTexts = (feed.floatingTexts || [])
    .map(item => ({
      ...item,
      age: item.age + dt,
      ttl: item.ttl - dt
    }))
    .filter(item => item.ttl > 0);

  let emittedEvent = null;
  let events = feed.events;
  let party = feed.party;
  let eventSeq = feed.eventSeq || 0;
  let nextEventAtSec = feed.nextEventAtSec;

  if (elapsedSec >= nextEventAtSec) {
    const pick = () => {
      const val = Number(rng());
      return Number.isFinite(val) ? Math.min(0.999999, Math.max(0, val)) : 0;
    };
    const template = LOCAL_WORLD_EVENT_POOL[Math.floor(pick() * LOCAL_WORLD_EVENT_POOL.length)];
    eventSeq += 1;
    emittedEvent = {
      id: 'evt-' + eventSeq,
      category: template.category,
      text: template.text,
      timestampSec: Math.round(elapsedSec * 10) / 10,
      simulated: true
    };
    const updatedEvents = [...events, emittedEvent];
    events = updatedEvents.length > 8 ? updatedEvents.slice(updatedEvents.length - 8) : updatedEvents;

    // Gentle simulated party fluctuation
    const memberIndex = Math.floor(pick() * party.length);
    const delta = Math.round((pick() - 0.42) * 14);
    const statusText = PARTY_STATUS_POOL[Math.floor(pick() * PARTY_STATUS_POOL.length)];
    party = party.map((m, idx) => {
      if (idx !== memberIndex) return m;
      const hpPct = Math.max(68, Math.min(100, m.hpPct + delta));
      return { ...m, hpPct, status: statusText };
    });

    nextEventAtSec = elapsedSec + 10 + pick() * 8;
  }

  const nextState = {
    ...state,
    feed: {
      ...feed,
      isSimulated: true,
      modeLabel: 'Local Simulation (Offline)',
      elapsedSec,
      nextEventAtSec,
      eventSeq,
      events,
      party,
      floatingTexts
    }
  };
  return { state: nextState, emittedEvent };
}

export function serializeAvatarMountState(state) {
  return JSON.stringify({
    schemaVersion: AVATAR_MOUNT_SCHEMA_VERSION,
    activeAvatarId: state?.activeAvatarId || null,
    activeSkinId: state?.activeSkinId || null,
    selectedMountId: state?.selectedMountId || null,
    activeCompanionId: state?.activeCompanionId || null
  });
}

export function restoreAvatarMountState(raw, catalog, fallbackOptions = {}) {
  if (typeof raw !== 'string' || !raw.trim()) {
    return createAvatarMountState(catalog, fallbackOptions);
  }
  try {
    const parsed = JSON.parse(raw);
    if (!parsed || typeof parsed !== 'object' || parsed.schemaVersion !== AVATAR_MOUNT_SCHEMA_VERSION) {
      return createAvatarMountState(catalog, fallbackOptions);
    }
    return createAvatarMountState(catalog, {
      avatarId: typeof parsed.activeAvatarId === 'string' ? parsed.activeAvatarId : fallbackOptions.avatarId,
      skinId: typeof parsed.activeSkinId === 'string' ? parsed.activeSkinId : fallbackOptions.skinId,
      mountId: typeof parsed.selectedMountId === 'string' ? parsed.selectedMountId : fallbackOptions.mountId,
      companionId: typeof parsed.activeCompanionId === 'string' ? parsed.activeCompanionId : fallbackOptions.companionId
    });
  } catch {
    return createAvatarMountState(catalog, fallbackOptions);
  }
}
