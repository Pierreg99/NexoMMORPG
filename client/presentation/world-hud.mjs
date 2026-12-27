/**
 * NexoMMORPG Slice N1 — World HUD Presentation Module.
 * Live Canvas Minimap, Day/Night & Weather Pill, Portal Prompt, and World-Map Overlay.
 * Safe DOM only: createElement + textContent (zero raw HTML strings, zero emojis).
 */

import { projectMinimapMarkers } from '../logic/world-expansion.mjs';
import { WEATHER_PRESETS } from '../logic/atmosphere-cycle.mjs';

const PHASE_LABELS = Object.freeze({
  dawn: 'Morgengrauen',
  day: 'Tag',
  dusk: 'Abendrot',
  night: 'Nacht'
});

const TIME_PRESETS = Object.freeze([
  { id: 'dawn', label: 'Morgen', hour: 6.5 },
  { id: 'day', label: 'Mittag', hour: 12.5 },
  { id: 'dusk', label: 'Abend', hour: 18.5 },
  { id: 'night', label: 'Nacht', hour: 23.0 }
]);

function el(tag, className, text) {
  const node = document.createElement(tag);
  if (className) node.className = className;
  if (text !== undefined && text !== null) node.textContent = String(text);
  return node;
}

export function createWorldHud({
  container = document.body,
  getWorldState,
  getAtmosphereState,
  onTravelPortal,
  onFastTravelShrine,
  onSetWaypoint,
  onClearWaypoint,
  onSetTimeOfDay,
  onSetWeather,
  onTogglePause
}) {
  // 1. Live Minimap & Atmosphere Dock (top-right)
  const dock = el('section', 'n1-hud-dock');
  dock.id = 'n1WorldDock';
  dock.setAttribute('aria-label', 'Minimap und Tageszeit');

  const minimapCard = el('div', 'panel n1-minimap-card');
  const minimapTop = el('div', 'n1-minimap-head');
  const regionTitle = el('strong', 'n1-region-title', 'Auralis Basin');
  const coordsLabel = el('small', 'n1-coords', '0, 0');
  minimapTop.append(regionTitle, coordsLabel);

  const canvasWrap = el('div', 'n1-minimap-wrap');
  const minimapCanvas = document.createElement('canvas');
  minimapCanvas.id = 'n1MinimapCanvas';
  minimapCanvas.width = 168;
  minimapCanvas.height = 168;
  minimapCanvas.setAttribute('aria-label', 'Live-Minimap');
  canvasWrap.append(minimapCanvas);

  const minimapFooter = el('div', 'n1-minimap-foot');
  const mapBtn = el('button', 'n1-btn n1-btn-primary', 'Weltkarte · M');
  mapBtn.id = 'n1WorldMapBtn';
  mapBtn.type = 'button';
  const clearWpBtn = el('button', 'n1-btn', 'WP aus');
  clearWpBtn.id = 'n1ClearWaypointBtn';
  clearWpBtn.type = 'button';
  clearWpBtn.hidden = true;
  clearWpBtn.addEventListener('click', () => onClearWaypoint?.());
  minimapFooter.append(mapBtn, clearWpBtn);

  minimapCard.append(minimapTop, canvasWrap, minimapFooter);

  // 2. Day/Night & Weather HUD Pill
  const atmoCard = el('div', 'panel n1-atmo-pill');
  atmoCard.id = 'n1AtmospherePill';

  const atmoRow = el('div', 'n1-atmo-row');
  const clockText = el('strong', 'n1-clock', '10:00');
  clockText.id = 'n1ClockText';
  const phaseText = el('span', 'n1-phase', 'Tag');
  phaseText.id = 'n1PhaseText';
  const pauseBtn = el('button', 'n1-btn n1-btn-compact', 'Pause');
  pauseBtn.id = 'n1AtmoPauseBtn';
  pauseBtn.type = 'button';
  pauseBtn.addEventListener('click', () => onTogglePause?.());
  atmoRow.append(clockText, phaseText, pauseBtn);

  const timeBar = el('div', 'n1-preset-row');
  for (const preset of TIME_PRESETS) {
    const b = el('button', 'n1-btn n1-btn-compact', preset.label);
    b.type = 'button';
    b.dataset.timePreset = preset.id;
    b.addEventListener('click', () => onSetTimeOfDay?.(preset.hour));
    timeBar.append(b);
  }

  const weatherRow = el('div', 'n1-weather-row');
  const weatherLabel = el('label', 'n1-weather-label', 'Wetter');
  weatherLabel.htmlFor = 'n1WeatherSelect';
  const weatherSelect = document.createElement('select');
  weatherSelect.id = 'n1WeatherSelect';
  for (const preset of Object.values(WEATHER_PRESETS)) {
    weatherSelect.add(new Option(preset.label, preset.id));
  }
  weatherSelect.addEventListener('change', () => onSetWeather?.(weatherSelect.value));
  weatherRow.append(weatherLabel, weatherSelect);

  atmoCard.append(atmoRow, timeBar, weatherRow);
  dock.append(minimapCard, atmoCard);

  // 3. Portal / Shrine Proximity Prompt
  const promptBar = el('div', 'panel n1-portal-prompt');
  promptBar.id = 'n1PortalPrompt';
  promptBar.setAttribute('role', 'status');
  promptBar.setAttribute('aria-live', 'polite');
  promptBar.hidden = true;
  const promptText = el('span', 'n1-prompt-text', '');
  const promptAction = el('button', 'n1-btn n1-btn-primary', 'E · Durchqueren');
  promptAction.id = 'n1PortalActionBtn';
  promptAction.type = 'button';
  let activePromptPortalId = null;
  promptAction.addEventListener('click', () => {
    if (activePromptPortalId) onTravelPortal?.(activePromptPortalId);
  });
  promptBar.append(promptText, promptAction);

  // 4. World-Map Overlay Modal (M key or button)
  const overlay = el('div', 'n1-worldmap-overlay');
  overlay.id = 'n1WorldMapOverlay';
  overlay.setAttribute('role', 'dialog');
  overlay.setAttribute('aria-modal', 'true');
  overlay.setAttribute('aria-label', 'Weltkarte und Schnellreise');
  overlay.hidden = true;

  const modal = el('div', 'panel n1-worldmap-modal');
  const modalHeader = el('div', 'n1-worldmap-header');
  const modalTitle = el('h2', 'n1-worldmap-title', 'NEXO Weltkarte · Regionen, Portale & Wegschreine');
  const closeBtn = el('button', 'n1-btn', 'Schließen · M / Esc');
  closeBtn.id = 'n1CloseWorldMapBtn';
  closeBtn.type = 'button';
  modalHeader.append(modalTitle, closeBtn);

  const modalBody = el('div', 'n1-worldmap-body');
  const mapStage = el('div', 'n1-continent-stage');
  const mapCanvas = document.createElement('canvas');
  mapCanvas.id = 'n1ContinentCanvas';
  mapCanvas.width = 640;
  mapCanvas.height = 420;
  mapStage.append(mapCanvas);

  const inspector = el('div', 'n1-region-inspector');
  inspector.id = 'n1RegionInspector';

  modalBody.append(mapStage, inspector);
  modal.append(modalHeader, modalBody);
  overlay.append(modal);

  container.append(dock, promptBar, overlay);

  let selectedRegionId = null;
  let toastText = '';
  let toastUntil = 0;

  function showToast(message, durationMs = 3400) {
    toastText = String(message || '');
    toastUntil = performance.now() + durationMs;
  }

  function isWorldMapOpen() {
    return !overlay.hidden;
  }

  function setWorldMapOpen(open) {
    const next = Boolean(open);
    overlay.hidden = !next;
    if (next) {
      const state = getWorldState();
      if (!selectedRegionId || !state.graph.regionById.has(selectedRegionId)) {
        selectedRegionId = state.activeRegionId;
      }
      renderWorldMap();
      closeBtn.focus();
    } else {
      mapBtn.focus();
    }
  }

  mapBtn.addEventListener('click', () => setWorldMapOpen(!isWorldMapOpen()));
  closeBtn.addEventListener('click', () => setWorldMapOpen(false));
  overlay.addEventListener('click', (event) => {
    if (event.target === overlay) setWorldMapOpen(false);
  });

  // Map continent pin coordinates into canvas space
  function computePinLayout(regions, width, height) {
    const padX = 56;
    const padY = 46;
    let minX = Infinity, maxX = -Infinity, minY = Infinity, maxY = -Infinity;
    for (const r of regions) {
      if (r.pin.x < minX) minX = r.pin.x;
      if (r.pin.x > maxX) maxX = r.pin.x;
      if (r.pin.y < minY) minY = r.pin.y;
      if (r.pin.y > maxY) maxY = r.pin.y;
    }
    const spanX = Math.max(1, maxX - minX);
    const spanY = Math.max(1, maxY - minY);
    const coords = new Map();
    for (const r of regions) {
      const cx = padX + ((r.pin.x - minX) / spanX) * (width - padX * 2);
      const cy = padY + ((r.pin.y - minY) / spanY) * (height - padY * 2);
      coords.set(r.id, { x: cx, y: cy });
    }
    return coords;
  }

  mapCanvas.addEventListener('click', (event) => {
    const state = getWorldState();
    const rect = mapCanvas.getBoundingClientRect();
    const scaleX = mapCanvas.width / Math.max(1, rect.width);
    const scaleY = mapCanvas.height / Math.max(1, rect.height);
    const mx = (event.clientX - rect.left) * scaleX;
    const my = (event.clientY - rect.top) * scaleY;
    const layout = computePinLayout(state.graph.regions, mapCanvas.width, mapCanvas.height);

    let hitRegion = null;
    let best = 30;
    for (const r of state.graph.regions) {
      const pt = layout.get(r.id);
      const d = Math.hypot(pt.x - mx, pt.y - my);
      if (d < best) {
        best = d;
        hitRegion = r;
      }
    }
    if (hitRegion) {
      selectedRegionId = hitRegion.id;
      renderWorldMap();
    }
  });

  function renderWorldMap() {
    const state = getWorldState();
    const ctx = mapCanvas.getContext('2d');
    const w = mapCanvas.width;
    const h = mapCanvas.height;
    ctx.clearRect(0, 0, w, h);

    // Dark atmospheric map backdrop
    const grad = ctx.createRadialGradient(w * 0.5, h * 0.45, 20, w * 0.5, h * 0.5, w * 0.65);
    grad.addColorStop(0, '#13283d');
    grad.addColorStop(1, '#08121d');
    ctx.fillStyle = grad;
    ctx.fillRect(0, 0, w, h);

    // Subtle coordinate grid
    ctx.strokeStyle = 'rgba(130, 190, 220, 0.08)';
    ctx.lineWidth = 1;
    for (let gx = 40; gx < w; gx += 64) {
      ctx.beginPath(); ctx.moveTo(gx, 0); ctx.lineTo(gx, h); ctx.stroke();
    }
    for (let gy = 40; gy < h; gy += 64) {
      ctx.beginPath(); ctx.moveTo(0, gy); ctx.lineTo(w, gy); ctx.stroke();
    }

    const layout = computePinLayout(state.graph.regions, w, h);

    // Draw portal edges
    const drawnEdges = new Set();
    for (const portal of state.graph.portals) {
      const edgeKey = [portal.fromRegionId, portal.toRegionId].sort().join('--');
      if (drawnEdges.has(edgeKey)) continue;
      drawnEdges.add(edgeKey);
      const pA = layout.get(portal.fromRegionId);
      const pB = layout.get(portal.toRegionId);
      const isActiveEdge = portal.fromRegionId === state.activeRegionId || portal.toRegionId === state.activeRegionId;
      ctx.strokeStyle = isActiveEdge ? 'rgba(94, 240, 232, 0.55)' : 'rgba(130, 180, 210, 0.24)';
      ctx.lineWidth = isActiveEdge ? 2.2 : 1.3;
      ctx.setLineDash(isActiveEdge ? [] : [5, 5]);
      ctx.beginPath();
      ctx.moveTo(pA.x, pA.y);
      ctx.lineTo(pB.x, pB.y);
      ctx.stroke();
    }
    ctx.setLineDash([]);

    // Draw region nodes
    for (const region of state.graph.regions) {
      const pt = layout.get(region.id);
      const isActive = region.id === state.activeRegionId;
      const isSelected = region.id === selectedRegionId;
      const isDiscovered = state.discoveredRegions.includes(region.id);
      const hasWaypoint = state.waypoint && state.waypoint.regionId === region.id;

      if (isSelected) {
        ctx.beginPath();
        ctx.arc(pt.x, pt.y, 20, 0, Math.PI * 2);
        ctx.strokeStyle = '#ffffff';
        ctx.lineWidth = 2;
        ctx.stroke();
      }
      if (isActive) {
        ctx.beginPath();
        ctx.arc(pt.x, pt.y, 15, 0, Math.PI * 2);
        ctx.fillStyle = 'rgba(88, 244, 236, 0.22)';
        ctx.fill();
      }

      ctx.beginPath();
      ctx.arc(pt.x, pt.y, 10, 0, Math.PI * 2);
      ctx.fillStyle = isDiscovered ? region.color : '#3c4c5c';
      ctx.fill();
      ctx.strokeStyle = isActive ? '#ffffff' : 'rgba(8, 18, 29, 0.9)';
      ctx.lineWidth = 2;
      ctx.stroke();

      if (hasWaypoint) {
        ctx.beginPath();
        ctx.arc(pt.x + 12, pt.y - 12, 4.5, 0, Math.PI * 2);
        ctx.fillStyle = '#ffb84d';
        ctx.fill();
      }

      ctx.font = '600 12px system-ui, -apple-system, sans-serif';
      ctx.textAlign = 'center';
      ctx.fillStyle = isDiscovered ? '#e9f4fa' : '#8aa0b5';
      ctx.fillText(region.name, pt.x, pt.y + 24);
    }

    renderInspector(state);
  }

  function renderInspector(state) {
    inspector.replaceChildren();
    const region = state.graph.regionById.get(selectedRegionId || state.activeRegionId);
    if (!region) return;

    const isActive = region.id === state.activeRegionId;
    const isDiscovered = state.discoveredRegions.includes(region.id);

    const head = el('div', 'n1-insp-head');
    const title = el('h3', '', region.name);
    const badge = el('span', 'n1-badge', region.element + ' · ' + (isActive ? 'Aktuell' : isDiscovered ? 'Entdeckt' : 'Unentdeckt'));
    head.append(title, badge);
    inspector.append(head);

    // Shrines section (1-click Fast Travel for unlocked shrines)
    const shrineTitle = el('h4', 'n1-insp-sub', 'Wegschreine (Schnellreise)');
    inspector.append(shrineTitle);
    const shrineList = el('div', 'n1-insp-list');
    for (const shrine of region.shrines) {
      const unlocked = state.unlockedShrines.includes(shrine.id);
      const row = el('div', 'n1-insp-row');
      const nameSpan = el('span', '', shrine.name + (unlocked ? '' : ' (Gesperrt)'));
      const btn = el('button', unlocked ? 'n1-btn n1-btn-primary n1-btn-compact' : 'n1-btn n1-btn-compact', unlocked ? 'Schnellreise' : 'Entdecken');
      btn.type = 'button';
      btn.disabled = !unlocked;
      btn.addEventListener('click', () => {
        onFastTravelShrine?.(shrine.id);
        setWorldMapOpen(false);
      });
      row.append(nameSpan, btn);
      shrineList.append(row);
    }
    inspector.append(shrineList);

    // Portals section
    const portalTitle = el('h4', 'n1-insp-sub', 'Regionen-Portale');
    inspector.append(portalTitle);
    const portalList = el('div', 'n1-insp-list');
    for (const portal of region.portals) {
      const row = el('div', 'n1-insp-row');
      const label = el('span', '', portal.label);
      if (isActive) {
        const travelBtn = el('button', 'n1-btn n1-btn-compact', 'Wegpunkt');
        travelBtn.type = 'button';
        travelBtn.addEventListener('click', () => {
          onSetWaypoint?.({ regionId: region.id, x: portal.x, z: portal.z, label: portal.label });
          renderWorldMap();
        });
        row.append(label, travelBtn);
      } else {
        row.append(label);
      }
      portalList.append(row);
    }
    inspector.append(portalList);

    // Waypoint section (click to set / clear waypoint in selected region)
    const wpTitle = el('h4', 'n1-insp-sub', 'Wegpunkt setzen');
    inspector.append(wpTitle);
    const wpRow = el('div', 'n1-wp-actions');
    const setCenterWp = el('button', 'n1-btn n1-btn-compact', 'Zentrum markieren');
    setCenterWp.type = 'button';
    setCenterWp.addEventListener('click', () => {
      onSetWaypoint?.({ regionId: region.id, x: 0, z: 0, label: region.name + ' Zentrum' });
      renderWorldMap();
    });
    const setBoss = region.markers.find(m => m.kind === 'boss');
    wpRow.append(setCenterWp);
    if (setBoss) {
      const setBossWp = el('button', 'n1-btn n1-btn-compact', 'Boss: ' + setBoss.label);
      setBossWp.type = 'button';
      setBossWp.addEventListener('click', () => {
        onSetWaypoint?.({ regionId: region.id, x: setBoss.x, z: setBoss.z, label: setBoss.label });
        renderWorldMap();
      });
      wpRow.append(setBossWp);
    }
    if (state.waypoint) {
      const clearBtn = el('button', 'n1-btn n1-btn-compact', 'Wegpunkt löschen');
      clearBtn.type = 'button';
      clearBtn.addEventListener('click', () => {
        onClearWaypoint?.();
        renderWorldMap();
      });
      wpRow.append(clearBtn);
    }
    inspector.append(wpRow);
  }

  function renderMinimap(state) {
    const ctx = minimapCanvas.getContext('2d');
    const size = minimapCanvas.width;
    const half = size / 2;
    ctx.clearRect(0, 0, size, size);

    // Circular radar clip
    ctx.save();
    ctx.beginPath();
    ctx.arc(half, half, half - 3, 0, Math.PI * 2);
    ctx.fillStyle = 'rgba(8, 20, 32, 0.88)';
    ctx.fill();
    ctx.clip();

    // Radar rings & crosshairs
    ctx.strokeStyle = 'rgba(120, 195, 225, 0.16)';
    ctx.lineWidth = 1;
    for (const r of [half * 0.35, half * 0.68]) {
      ctx.beginPath();
      ctx.arc(half, half, r, 0, Math.PI * 2);
      ctx.stroke();
    }
    ctx.beginPath();
    ctx.moveTo(half, 6); ctx.lineTo(half, size - 6);
    ctx.moveTo(6, half); ctx.lineTo(size - 6, half);
    ctx.stroke();

    const markers = projectMinimapMarkers(state, { range: 24, size });
    for (const m of markers) {
      ctx.save();
      ctx.translate(m.px, m.py);
      if (m.kind === 'portal') {
        ctx.fillStyle = m.color || '#58f4ec';
        ctx.beginPath();
        ctx.moveTo(0, -5); ctx.lineTo(5, 0); ctx.lineTo(0, 5); ctx.lineTo(-5, 0);
        ctx.closePath();
        ctx.fill();
      } else if (m.kind === 'shrine') {
        ctx.beginPath();
        ctx.arc(0, 0, 4.2, 0, Math.PI * 2);
        if (m.unlocked) {
          ctx.fillStyle = '#f7d774';
          ctx.fill();
        } else {
          ctx.strokeStyle = '#9fb4c7';
          ctx.lineWidth = 1.6;
          ctx.stroke();
        }
      } else if (m.kind === 'boss') {
        ctx.fillStyle = '#ff6b7a';
        ctx.fillRect(-3.5, -3.5, 7, 7);
      } else if (m.kind === 'npc') {
        ctx.fillStyle = '#6bf29c';
        ctx.beginPath();
        ctx.arc(0, 0, 3.2, 0, Math.PI * 2);
        ctx.fill();
      } else if (m.kind === 'resource') {
        ctx.fillStyle = '#5de0e6';
        ctx.beginPath();
        ctx.arc(0, 0, 2.4, 0, Math.PI * 2);
        ctx.fill();
      } else if (m.kind === 'waypoint') {
        ctx.strokeStyle = '#ffb84d';
        ctx.lineWidth = 2;
        ctx.beginPath();
        ctx.arc(0, 0, 5.8, 0, Math.PI * 2);
        ctx.stroke();
      }
      ctx.restore();
    }

    // Player arrow at center
    ctx.save();
    ctx.translate(half, half);
    ctx.rotate(state.heading || 0);
    ctx.fillStyle = '#ffffff';
    ctx.beginPath();
    ctx.moveTo(0, -6.5);
    ctx.lineTo(4.5, 5);
    ctx.lineTo(0, 2.5);
    ctx.lineTo(-4.5, 5);
    ctx.closePath();
    ctx.fill();
    ctx.restore();
    ctx.restore();

    // Outer compass ring + N label
    ctx.beginPath();
    ctx.arc(half, half, half - 3, 0, Math.PI * 2);
    ctx.strokeStyle = 'rgba(94, 240, 232, 0.42)';
    ctx.lineWidth = 1.6;
    ctx.stroke();

    ctx.font = '700 10px system-ui, -apple-system, sans-serif';
    ctx.textAlign = 'center';
    ctx.fillStyle = '#dff6ff';
    ctx.fillText('N', half, 13);
  }

  function update({ nearbyPortal = null } = {}) {
    const state = getWorldState();
    const atmo = getAtmosphereState();
    const region = state.graph.regionById.get(state.activeRegionId);

    if (region) regionTitle.textContent = region.name;
    coordsLabel.textContent = Math.round(state.position.x) + ', ' + Math.round(state.position.z);
    clearWpBtn.hidden = !state.waypoint;

    renderMinimap(state);

    if (atmo) {
      clockText.textContent = atmo.formattedTime;
      phaseText.textContent = (PHASE_LABELS[atmo.phase] || atmo.phase) + ' · ' + (atmo.lighting?.weatherLabel || atmo.weather);
      pauseBtn.textContent = atmo.paused ? 'Weiter' : 'Pause';
      if (weatherSelect.value !== atmo.weather) {
        weatherSelect.value = atmo.weather;
      }
    }

    const now = performance.now();
    if (nearbyPortal) {
      activePromptPortalId = nearbyPortal.id;
      promptText.textContent = nearbyPortal.label + ' (' + nearbyPortal.distance + 'm)';
      promptAction.hidden = false;
      promptBar.hidden = false;
    } else if (toastText && now < toastUntil) {
      activePromptPortalId = null;
      promptText.textContent = toastText;
      promptAction.hidden = true;
      promptBar.hidden = false;
    } else {
      activePromptPortalId = null;
      promptBar.hidden = true;
    }
  }

  return {
    update,
    showToast,
    isWorldMapOpen,
    setWorldMapOpen,
    toggleWorldMap() { setWorldMapOpen(!isWorldMapOpen()); },
    renderWorldMap
  };
}
