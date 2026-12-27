/**
 * NexoMMORPG Slice N1 — World Regions, Portal Network, Fast-Travel Shrines,
 * Waypoints & Minimap Radar Projection (DOM-/Three.js-free).
 */

export * from './atmosphere-cycle.mjs';

export const WORLD_SAVE_KEY = 'nexo.world.n1.v1';

// Canonical bidirectional region portal edges matching Nexo continent topology.
const CANONICAL_PORTAL_EDGES = Object.freeze([
  ['auralis', 'frostspire'],
  ['auralis', 'emberforge'],
  ['auralis', 'sunscar'],
  ['auralis', 'verdant'],
  ['auralis', 'celestial'],
  ['frostspire', 'umbral'],
  ['frostspire', 'celestial'],
  ['emberforge', 'celestial'],
  ['emberforge', 'sunscar'],
  ['emberforge', 'tideglass'],
  ['sunscar', 'tideglass'],
  ['sunscar', 'verdant'],
  ['umbral', 'verdant']
]);

const ELEMENT_RESOURCE_NAMES = Object.freeze({
  Nexus: ['Nexus-Kristallader', 'Aether-Quelle'],
  Frost: ['Frostquarz-Cluster', 'Gletscher-Kern'],
  Fire: ['Glutbasalt-Ader', 'Asche-Essenz'],
  Storm: ['Sturmbernstein', 'Blitz-Relikt'],
  Water: ['Korallen-Perle', 'Gezeiten-Salz'],
  Shadow: ['Schatten-Spore', 'Spiegel-Scherbe'],
  Nature: ['Herzwurzel-Harz', 'Moos-Elixier'],
  Astral: ['Sternenstaub-Knoten', 'Astral-Prisma']
});

function slugify(text) {
  return String(text || 'poi')
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-+|-+$/g, '') || 'poi';
}

function round2(value) {
  return Math.round(value * 100) / 100;
}

function normalizeAngle(rad) {
  let a = rad;
  while (a > Math.PI) a -= Math.PI * 2;
  while (a < -Math.PI) a += Math.PI * 2;
  return a;
}

/**
 * Normalizes data/world-regions.json into a connected region graph with
 * bidirectional portals, fast-travel shrines, and regional POI markers.
 */
export function buildRegionGraph(regionsData) {
  const rawList = Array.isArray(regionsData)
    ? regionsData
    : regionsData && Array.isArray(regionsData.regions)
      ? regionsData.regions
      : null;
  if (!rawList || rawList.length === 0) {
    throw new TypeError('regionsData must contain a non-empty regions array');
  }

  const baseRegions = [];
  const baseById = new Map();
  for (const item of rawList) {
    if (!item || typeof item.id !== 'string' || !item.id.trim()) {
      throw new TypeError('Each region must have a non-empty string id');
    }
    const id = item.id.trim();
    if (baseById.has(id)) {
      throw new Error('Duplicate region id: ' + id);
    }
    const pinX = Number.isFinite(item.pin?.x) ? item.pin.x : 500;
    const pinY = Number.isFinite(item.pin?.y) ? item.pin.y : 350;
    const normalized = {
      id,
      name: typeof item.name === 'string' && item.name.trim() ? item.name.trim() : id,
      element: typeof item.element === 'string' ? item.element : 'Nexus',
      stage: typeof item.stage === 'string' ? item.stage : '3D-Erkundung',
      color: typeof item.color === 'string' && /^#[0-9a-fA-F]{6}$/.test(item.color) ? item.color : '#58f4ec',
      pin: { x: pinX, y: pinY },
      pois: Array.isArray(item.pois) ? item.pois.filter(p => typeof p === 'string' && p.trim()) : [],
      creatures: Array.isArray(item.creatures) ? item.creatures.filter(c => typeof c === 'string' && c.trim()) : [],
      conceptSheet: typeof item.conceptSheet === 'string' ? item.conceptSheet : null
    };
    baseRegions.push(normalized);
    baseById.set(id, normalized);
  }

  // Build adjacency map from canonical edges (restricted to present regions).
  const adjacency = new Map();
  for (const r of baseRegions) adjacency.set(r.id, new Set());
  for (const [a, b] of CANONICAL_PORTAL_EDGES) {
    if (baseById.has(a) && baseById.has(b) && a !== b) {
      adjacency.get(a).add(b);
      adjacency.get(b).add(a);
    }
  }
  // Ensure every region has at least one bidirectional portal if custom/extra regions exist.
  if (baseRegions.length > 1) {
    for (const region of baseRegions) {
      if (adjacency.get(region.id).size > 0) continue;
      let nearest = null;
      let bestDist = Infinity;
      for (const candidate of baseRegions) {
        if (candidate.id === region.id) continue;
        const d = Math.hypot(candidate.pin.x - region.pin.x, candidate.pin.y - region.pin.y);
        if (d < bestDist) {
          bestDist = d;
          nearest = candidate;
        }
      }
      if (nearest) {
        adjacency.get(region.id).add(nearest.id);
        adjacency.get(nearest.id).add(region.id);
      }
    }
  }

  const portals = [];
  const portalById = new Map();
  const portalsByRegion = new Map();
  for (const r of baseRegions) portalsByRegion.set(r.id, []);

  // Deterministic portal placement along outer ring (radius 17.5) facing neighbor direction.
  for (const fromRegion of baseRegions) {
    const neighbors = [...adjacency.get(fromRegion.id)].map(id => baseById.get(id));
    const entries = neighbors.map(toRegion => {
      const angle = Math.atan2(toRegion.pin.y - fromRegion.pin.y, toRegion.pin.x - fromRegion.pin.x);
      return { toRegion, angle };
    }).sort((a, b) => a.angle - b.angle);

    // Space out portals that would otherwise sit too close angularly (< 0.42 rad).
    const minGap = 0.42;
    const placedAngles = [];
    for (const entry of entries) {
      let a = entry.angle;
      for (const prev of placedAngles) {
        if (Math.abs(normalizeAngle(a - prev)) < minGap) {
          a = normalizeAngle(prev + minGap);
        }
      }
      placedAngles.push(a);
      const radius = 17.5;
      const x = round2(Math.cos(a) * radius);
      const z = round2(Math.sin(a) * radius);
      const portal = {
        id: 'portal:' + fromRegion.id + '-to-' + entry.toRegion.id,
        fromRegionId: fromRegion.id,
        toRegionId: entry.toRegion.id,
        label: 'Portal: ' + entry.toRegion.name,
        x,
        z,
        color: entry.toRegion.color,
        targetSpawn: { x: 0, z: 0 } // Filled after reciprocal portals are computed.
      };
      portals.push(portal);
      portalById.set(portal.id, portal);
      portalsByRegion.get(fromRegion.id).push(portal);
    }
  }

  // Set targetSpawn 3.5m inward from the reciprocal portal in the destination region.
  for (const portal of portals) {
    const reverse = portalById.get('portal:' + portal.toRegionId + '-to-' + portal.fromRegionId);
    if (reverse) {
      const dist = Math.hypot(reverse.x, reverse.z) || 1;
      const inward = Math.max(0, dist - 3.6);
      portal.targetSpawn = {
        x: round2((reverse.x / dist) * inward),
        z: round2((reverse.z / dist) * inward)
      };
    } else {
      portal.targetSpawn = { x: 0, z: 4.5 };
    }
  }

  // Build shrines (at least 1 per region) and POI markers.
  const shrines = [];
  const shrineById = new Map();
  const regions = [];
  const regionById = new Map();

  for (const base of baseRegions) {
    const regionShrines = [];
    const primaryName = base.pois[0] ? base.pois[0] + ' Wegschrein' : base.name + ' Wegschrein';
    const primaryPos = base.id === 'auralis' ? { x: 5.5, z: 2.5 } : { x: 4.5, z: -2.0 };
    const primaryShrine = {
      id: 'shrine:' + base.id + ':' + slugify(base.pois[0] || 'primary'),
      regionId: base.id,
      name: primaryName,
      x: primaryPos.x,
      z: primaryPos.z,
      primary: true
    };
    regionShrines.push(primaryShrine);
    shrines.push(primaryShrine);
    shrineById.set(primaryShrine.id, primaryShrine);

    // Optional second discoverable shrine for regions with a second named POI.
    if (base.pois.length > 1) {
      const secName = base.pois[1] + ' Wegschrein';
      const secShrine = {
        id: 'shrine:' + base.id + ':' + slugify(base.pois[1]),
        regionId: base.id,
        name: secName,
        x: -10.5,
        z: 9.0,
        primary: false
      };
      regionShrines.push(secShrine);
      shrines.push(secShrine);
      shrineById.set(secShrine.id, secShrine);
    }

    const regionPortals = portalsByRegion.get(base.id);
    const markers = [];

    for (const portal of regionPortals) {
      markers.push({
        id: portal.id,
        kind: 'portal',
        label: portal.label,
        x: portal.x,
        z: portal.z,
        color: portal.color,
        targetRegionId: portal.toRegionId
      });
    }
    for (const shrine of regionShrines) {
      markers.push({
        id: shrine.id,
        kind: 'shrine',
        label: shrine.name,
        x: shrine.x,
        z: shrine.z,
        color: '#f7d774'
      });
    }
    // Regional Guide / Questgiver NPC
    markers.push({
      id: 'npc:' + base.id + ':wayfinder',
      kind: 'npc',
      label: 'Wegweiser (' + base.name + ')',
      x: -5.2,
      z: 3.4,
      color: '#6bf29c'
    });
    // Regional Boss / Dragon marker(s)
    const bossNames = base.creatures.length ? base.creatures : [base.name + ' Wächter'];
    bossNames.forEach((creatureName, index) => {
      markers.push({
        id: 'boss:' + base.id + ':' + slugify(creatureName),
        kind: 'boss',
        label: creatureName,
        x: index === 0 ? 0 : 9.5,
        z: index === 0 ? -7.0 : -10.5,
        color: '#ff6b7a'
      });
    });
    // Regional Resources
    const resourceNames = ELEMENT_RESOURCE_NAMES[base.element] || ELEMENT_RESOURCE_NAMES.Nexus;
    const resourceCoords = [{ x: -9.5, z: -7.5 }, { x: 10.5, z: 8.0 }];
    resourceNames.forEach((resName, index) => {
      const pos = resourceCoords[index % resourceCoords.length];
      markers.push({
        id: 'resource:' + base.id + ':' + slugify(resName),
        kind: 'resource',
        label: resName,
        x: pos.x,
        z: pos.z,
        color: '#5de0e6'
      });
    });

    const fullRegion = {
      ...base,
      portals: regionPortals,
      shrines: regionShrines,
      markers
    };
    regions.push(fullRegion);
    regionById.set(base.id, fullRegion);
  }

  return {
    regions,
    regionById,
    portals,
    portalById,
    shrines,
    shrineById
  };
}

export function createWorldState(regionsData, { startRegionId, startPosition } = {}) {
  const graph = buildRegionGraph(regionsData);
  let activeId;
  if (startRegionId !== undefined && startRegionId !== null) {
    if (!graph.regionById.has(startRegionId)) {
      throw new RangeError('Unknown startRegionId: ' + String(startRegionId));
    }
    activeId = startRegionId;
  } else {
    activeId = graph.regionById.has('auralis') ? 'auralis' : graph.regions[0].id;
  }

  const activeRegion = graph.regionById.get(activeId);
  const startShrineIds = activeRegion.shrines.length ? [activeRegion.shrines[0].id] : [];
  const x = Number.isFinite(startPosition?.x) ? round2(startPosition.x) : 0;
  const z = Number.isFinite(startPosition?.z) ? round2(startPosition.z) : 5.8;

  return {
    graph,
    activeRegionId: activeId,
    position: { x, z },
    heading: 0,
    discoveredRegions: [activeId],
    unlockedShrines: startShrineIds,
    waypoint: null,
    travelHistory: [{ type: 'start', regionId: activeId }]
  };
}

export function updatePlayerPose(state, { x, z, heading } = {}) {
  const nextX = Number.isFinite(x) ? x : state.position.x;
  const nextZ = Number.isFinite(z) ? z : state.position.z;
  const nextHeading = Number.isFinite(heading) ? heading : state.heading;
  if (nextX === state.position.x && nextZ === state.position.z && nextHeading === state.heading) {
    return state;
  }
  return {
    ...state,
    position: { x: nextX, z: nextZ },
    heading: nextHeading
  };
}

export function findNearbyPortal(state, radius = 3.5) {
  const region = state?.graph?.regionById?.get(state.activeRegionId);
  if (!region) return null;
  const maxDist = Number.isFinite(radius) && radius > 0 ? radius : 3.5;
  let closest = null;
  let bestDist = Infinity;
  for (const portal of region.portals) {
    const dist = Math.hypot(portal.x - state.position.x, portal.z - state.position.z);
    if (dist <= maxDist && dist < bestDist) {
      bestDist = dist;
      closest = { ...portal, distance: round2(dist) };
    }
  }
  return closest;
}

export function travelThroughPortal(state, portalId) {
  const portal = state?.graph?.portalById?.get(portalId);
  if (!portal) {
    return { ok: false, reason: 'unknown-portal', state };
  }
  if (portal.fromRegionId !== state.activeRegionId) {
    return { ok: false, reason: 'portal-not-in-active-region', state };
  }
  const targetRegion = state.graph.regionById.get(portal.toRegionId);
  if (!targetRegion) {
    return { ok: false, reason: 'unknown-target-region', state };
  }

  const newlyDiscovered = !state.discoveredRegions.includes(targetRegion.id);
  const discoveredRegions = newlyDiscovered
    ? [...state.discoveredRegions, targetRegion.id]
    : state.discoveredRegions;

  // Clear waypoint if we arrived at the waypoint's region and are right next to it, otherwise keep it.
  const nextState = {
    ...state,
    activeRegionId: targetRegion.id,
    position: { x: portal.targetSpawn.x, z: portal.targetSpawn.z },
    discoveredRegions,
    travelHistory: [
      ...state.travelHistory,
      { type: 'portal', portalId: portal.id, fromRegionId: portal.fromRegionId, regionId: targetRegion.id }
    ]
  };
  return {
    ok: true,
    state: nextState,
    portal,
    fromRegionId: portal.fromRegionId,
    toRegionId: targetRegion.id,
    newlyDiscovered
  };
}

export function discoverNearbyShrines(state, radius = 4.2) {
  const region = state?.graph?.regionById?.get(state.activeRegionId);
  if (!region) return { state, newlyUnlocked: [] };
  const maxDist = Number.isFinite(radius) && radius > 0 ? radius : 4.2;
  const newlyUnlocked = [];
  for (const shrine of region.shrines) {
    if (state.unlockedShrines.includes(shrine.id)) continue;
    const dist = Math.hypot(shrine.x - state.position.x, shrine.z - state.position.z);
    if (dist <= maxDist) {
      newlyUnlocked.push(shrine);
    }
  }
  if (!newlyUnlocked.length) {
    return { state, newlyUnlocked: [] };
  }
  return {
    state: {
      ...state,
      unlockedShrines: [...state.unlockedShrines, ...newlyUnlocked.map(s => s.id)]
    },
    newlyUnlocked
  };
}

export function unlockShrine(state, shrineId) {
  const shrine = state?.graph?.shrineById?.get(shrineId);
  if (!shrine) {
    return { ok: false, reason: 'unknown-shrine', state };
  }
  if (state.unlockedShrines.includes(shrine.id)) {
    return { ok: true, state, shrine, newlyUnlocked: false };
  }
  const discoveredRegions = state.discoveredRegions.includes(shrine.regionId)
    ? state.discoveredRegions
    : [...state.discoveredRegions, shrine.regionId];
  return {
    ok: true,
    shrine,
    newlyUnlocked: true,
    state: {
      ...state,
      discoveredRegions,
      unlockedShrines: [...state.unlockedShrines, shrine.id]
    }
  };
}

export function fastTravelToShrine(state, shrineId) {
  const shrine = state?.graph?.shrineById?.get(shrineId);
  if (!shrine) {
    return { ok: false, reason: 'unknown-shrine', state };
  }
  if (!state.unlockedShrines.includes(shrine.id)) {
    return { ok: false, reason: 'shrine-locked', state };
  }
  const discoveredRegions = state.discoveredRegions.includes(shrine.regionId)
    ? state.discoveredRegions
    : [...state.discoveredRegions, shrine.regionId];
  const nextState = {
    ...state,
    activeRegionId: shrine.regionId,
    position: { x: shrine.x, z: shrine.z },
    discoveredRegions,
    travelHistory: [
      ...state.travelHistory,
      { type: 'fast-travel', shrineId: shrine.id, fromRegionId: state.activeRegionId, regionId: shrine.regionId }
    ]
  };
  return {
    ok: true,
    state: nextState,
    shrine,
    fromRegionId: state.activeRegionId,
    toRegionId: shrine.regionId
  };
}

export function setWaypoint(state, { regionId, x, z, label = 'Wegpunkt' } = {}) {
  if (!state?.graph?.regionById?.has(regionId)) {
    throw new RangeError('Unknown waypoint regionId: ' + String(regionId));
  }
  if (typeof x !== 'number' || !Number.isFinite(x) || typeof z !== 'number' || !Number.isFinite(z)) {
    throw new RangeError('Waypoint coordinates x and z must be finite numbers');
  }
  const cleanLabel = typeof label === 'string' && label.trim() ? label.trim().slice(0, 64) : 'Wegpunkt';
  return {
    ...state,
    waypoint: {
      regionId,
      x: round2(x),
      z: round2(z),
      label: cleanLabel
    }
  };
}

export function clearWaypoint(state) {
  if (!state.waypoint) return state;
  return {
    ...state,
    waypoint: null
  };
}

/**
 * Projects all active-region markers + active waypoint into normalized minimap
 * radar coordinates (u, v in [-1, 1], clamped to unit disk, plus px/py, distance, bearing).
 */
export function projectMinimapMarkers(state, { range = 24, size = 160 } = {}) {
  const region = state?.graph?.regionById?.get(state.activeRegionId);
  if (!region) return [];
  const safeRange = Number.isFinite(range) && range > 0 ? range : 24;
  const safeSize = Number.isFinite(size) && size > 0 ? size : 160;
  const half = safeSize / 2;

  const projectPoint = (targetX, targetZ) => {
    const dx = targetX - state.position.x;
    const dz = targetZ - state.position.z;
    const distance = Math.hypot(dx, dz);
    // Bearing: 0 = North (-Z), +PI/2 = East (+X), PI = South (+Z), -PI/2 = West (-X)
    const bearing = Math.atan2(dx, -dz);
    let u = dx / safeRange;
    let v = dz / safeRange;
    const mag = Math.hypot(u, v);
    let clamped = false;
    if (mag > 1) {
      u /= mag;
      v /= mag;
      clamped = true;
    }
    return {
      u: Number(u.toFixed(4)),
      v: Number(v.toFixed(4)),
      px: round2(half + u * (half - 10)),
      py: round2(half + v * (half - 10)),
      clamped,
      distance: round2(distance),
      bearing: Number(bearing.toFixed(4))
    };
  };

  const results = region.markers.map(marker => {
    const proj = projectPoint(marker.x, marker.z);
    return {
      id: marker.id,
      kind: marker.kind,
      label: marker.label,
      color: marker.color,
      unlocked: marker.kind === 'shrine' ? state.unlockedShrines.includes(marker.id) : undefined,
      targetRegionId: marker.targetRegionId,
      ...proj
    };
  });

  if (state.waypoint) {
    if (state.waypoint.regionId === state.activeRegionId) {
      results.push({
        id: 'waypoint:active',
        kind: 'waypoint',
        label: state.waypoint.label,
        color: '#ffb84d',
        crossRegion: false,
        ...projectPoint(state.waypoint.x, state.waypoint.z)
      });
    } else {
      // If waypoint is in another region, guide toward a direct portal if one exists.
      const directPortal = region.portals.find(p => p.toRegionId === state.waypoint.regionId);
      if (directPortal) {
        results.push({
          id: 'waypoint:active',
          kind: 'waypoint',
          label: state.waypoint.label + ' (über ' + directPortal.label + ')',
          color: '#ffb84d',
          crossRegion: true,
          ...projectPoint(directPortal.x, directPortal.z)
        });
      }
    }
  }

  return results;
}

export function serializeWorldState(state) {
  return JSON.stringify({
    version: 1,
    activeRegionId: state.activeRegionId,
    discoveredRegions: state.discoveredRegions,
    unlockedShrines: state.unlockedShrines,
    waypoint: state.waypoint
  });
}

export function restoreWorldState(raw, regionsData, { startRegionId, startPosition } = {}) {
  const base = createWorldState(regionsData, { startRegionId, startPosition });
  if (typeof raw !== 'string' || !raw.trim()) return base;
  try {
    const parsed = JSON.parse(raw);
    if (!parsed || typeof parsed !== 'object') return base;
    const validDiscovered = Array.isArray(parsed.discoveredRegions)
      ? parsed.discoveredRegions.filter(id => typeof id === 'string' && base.graph.regionById.has(id))
      : [];
    const discoveredRegions = [...new Set([...base.discoveredRegions, ...validDiscovered])];
    const validShrines = Array.isArray(parsed.unlockedShrines)
      ? parsed.unlockedShrines.filter(id => typeof id === 'string' && base.graph.shrineById.has(id))
      : [];
    const unlockedShrines = [...new Set([...base.unlockedShrines, ...validShrines])];
    let waypoint = null;
    if (
      parsed.waypoint &&
      typeof parsed.waypoint === 'object' &&
      base.graph.regionById.has(parsed.waypoint.regionId) &&
      Number.isFinite(parsed.waypoint.x) &&
      Number.isFinite(parsed.waypoint.z)
    ) {
      waypoint = {
        regionId: parsed.waypoint.regionId,
        x: round2(parsed.waypoint.x),
        z: round2(parsed.waypoint.z),
        label: typeof parsed.waypoint.label === 'string' && parsed.waypoint.label.trim()
          ? parsed.waypoint.label.trim().slice(0, 64)
          : 'Wegpunkt'
      };
    }
    return {
      ...base,
      discoveredRegions,
      unlockedShrines,
      waypoint
    };
  } catch {
    return base;
  }
}
