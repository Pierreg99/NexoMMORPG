/**
 * NexoMMORPG Slice N4 — Safe DOM MMORPG HUD:
 * - Avatar & Mount Wardrobe Drawer (V key / button)
 * - Dragon Mount Summon/Dismount (H) & Flight/Glide Toggle (F)
 * - Compact Local-Simulation Party & World-Event Feed (explicitly tagged Offline)
 * - Floating Combat/Status Text Overlay
 *
 * Security: safe DOM construction only (createElement / textContent; no raw HTML injection or emojis).
 */

import {
  AVATAR_MOUNT_SAVE_KEY,
  buildAvatarCatalog,
  restoreAvatarMountState,
  serializeAvatarMountState,
  selectAvatar,
  selectSkin,
  summonMount,
  dismount,
  toggleMount,
  setMountFlight,
  summonCompanion,
  dismissCompanion,
  getMovementModifiers,
  pushFloatingText,
  stepWorldFeed
} from '../logic/avatar-mounts.mjs';

function el(tag, className = '', text = '') {
  const node = document.createElement(tag);
  if (className) node.className = className;
  if (text) node.textContent = text;
  return node;
}

export function createMmoHud({
  mount = document.body,
  pilotModelsData = null,
  catalogData = null,
  skinsData = null,
  dragonsData = null,
  initialAvatarId = null,
  onSelectAvatar = null,
  onSelectSkin = null,
  onMountChanged = null,
  onCompanionChanged = null
} = {}) {
  const catalog = buildAvatarCatalog({
    pilotModelsData,
    catalogData,
    skinsData,
    dragonsData
  });

  let rawSaved = null;
  try {
    rawSaved = localStorage.getItem(AVATAR_MOUNT_SAVE_KEY);
  } catch {
    rawSaved = null;
  }

  let state = restoreAvatarMountState(rawSaved, catalog, {
    avatarId: initialAvatarId || catalog.avatars[0]?.id || null
  });
  let drawerOpen = false;
  let lastFeedSignature = '';
  let lastFloatSignature = '';

  function persist() {
    try {
      localStorage.setItem(AVATAR_MOUNT_SAVE_KEY, serializeAvatarMountState(state));
    } catch {
      // Ignore storage quota or private-mode errors
    }
  }

  const root = el('div', 'mmo-hud-root');
  root.setAttribute('aria-label', 'MMORPG Garderobe, Reittiere und lokaler Gruppen-Feed');

  // --- 1. Bottom-left Compact Party & Local World-Event Feed ---
  const feedPanel = el('section', 'mmo-panel mmo-feed-panel');
  feedPanel.setAttribute('aria-label', 'Lokale Gruppen- und Weltsimulation');

  const quickBar = el('div', 'mmo-quick-bar');
  const wardrobeBtn = el('button', 'mmo-action-btn', 'Garderobe (V)');
  wardrobeBtn.type = 'button';
  wardrobeBtn.setAttribute('aria-expanded', 'false');

  const mountBtn = el('button', 'mmo-action-btn', 'Reittier (H)');
  mountBtn.type = 'button';

  const flightBtn = el('button', 'mmo-action-btn', 'Flug (F)');
  flightBtn.type = 'button';

  quickBar.append(wardrobeBtn, mountBtn, flightBtn);

  const feedHeader = el('div', 'mmo-feed-header');
  const feedTitle = el('span', 'mmo-feed-title', 'Gruppe & Welt-Feed');
  const simBadge = el('span', 'mmo-sim-badge', 'LOCAL SIMULATION · OFFLINE');
  feedHeader.append(feedTitle, simBadge);

  const partyList = el('div', 'mmo-party-list');
  const eventList = el('ul', 'mmo-event-list');

  feedPanel.append(quickBar, feedHeader, partyList, eventList);

  // --- 2. Floating Status / Combat Text Layer ---
  const floatingLayer = el('div', 'mmo-floating-layer');
  floatingLayer.setAttribute('aria-live', 'polite');

  // --- 3. Wardrobe & Mount Drawer ---
  const drawer = el('aside', 'mmo-panel mmo-wardrobe-drawer');
  drawer.setAttribute('aria-label', 'Avatar, Skins, Drachen-Reittiere und Begleiter');
  drawer.dataset.open = 'false';
  drawer.hidden = true;

  const drawerHead = el('div', 'mmo-drawer-head');
  const drawerTitle = el('h2', 'mmo-drawer-title', 'Garderobe & Reittiere');
  const drawerClose = el('button', 'mmo-close-btn', 'Schliessen (Esc)');
  drawerClose.type = 'button';
  drawerHead.append(drawerTitle, drawerClose);

  const drawerBody = el('div', 'mmo-drawer-body');

  // Avatar section
  const avatarSec = el('section', 'mmo-section');
  avatarSec.append(el('h3', 'mmo-section-title', '3D-GLB Avatar'));
  const avatarGrid = el('div', 'mmo-choice-grid');
  avatarSec.append(avatarGrid);

  // Skin palette section
  const skinSec = el('section', 'mmo-section');
  skinSec.append(el('h3', 'mmo-section-title', 'Skin-Palette (Kosmetisch)'));
  const skinGrid = el('div', 'mmo-skin-grid');
  skinSec.append(skinGrid);

  // Dragon Mounts section
  const mountSec = el('section', 'mmo-section');
  const mountHead = el('div', 'mmo-section-row');
  mountHead.append(el('h3', 'mmo-section-title', 'Drachen-Reittiere'));
  const mountStatusPill = el('span', 'mmo-status-pill', 'Zu Fuss · 1.00x');
  mountHead.append(mountStatusPill);

  const mountControls = el('div', 'mmo-mount-controls');
  const drawerMountToggle = el('button', 'mmo-action-btn', 'Aufsitzen (H)');
  drawerMountToggle.type = 'button';
  const drawerFlightToggle = el('button', 'mmo-action-btn', 'Flug / Gleiten (F)');
  drawerFlightToggle.type = 'button';
  mountControls.append(drawerMountToggle, drawerFlightToggle);

  const mountGrid = el('div', 'mmo-choice-grid');
  mountSec.append(mountHead, mountControls, mountGrid);

  // Companions section
  const compSec = el('section', 'mmo-section');
  const compHead = el('div', 'mmo-section-row');
  compHead.append(el('h3', 'mmo-section-title', 'Begleiter'));
  const dismissCompBtn = el('button', 'mmo-mini-btn', 'Entlassen');
  dismissCompBtn.type = 'button';
  compHead.append(dismissCompBtn);

  const compGrid = el('div', 'mmo-choice-grid');
  compSec.append(compHead, compGrid);

  drawerBody.append(avatarSec, skinSec, mountSec, compSec);
  drawer.append(drawerHead, drawerBody);

  root.append(feedPanel, floatingLayer, drawer);
  mount.append(root);

  function notifySkin() {
    const skin = catalog.byId.skins.get(state.activeSkinId) || null;
    if (skin && typeof onSelectSkin === 'function') {
      onSelectSkin(skin);
    }
  }

  function handleSelectAvatar(avatarId) {
    const res = selectAvatar(state, catalog, avatarId);
    if (!res.ok) return;
    state = res.state;
    state = pushFloatingText(state, { text: 'Avatar: ' + res.avatar.label, kind: 'avatar' });
    persist();
    renderDrawer();
    renderFloating();
    if (typeof onSelectAvatar === 'function') {
      onSelectAvatar(res.avatar, catalog.byId.skins.get(state.activeSkinId) || null);
    }
  }

  function handleSelectSkin(skinId) {
    const res = selectSkin(state, catalog, skinId);
    if (!res.ok) return;
    state = res.state;
    state = pushFloatingText(state, { text: 'Skin: ' + res.skin.name, kind: 'skin' });
    persist();
    renderDrawer();
    renderFloating();
    notifySkin();
  }

  function handleToggleMount(explicitMountId = null) {
    const res = explicitMountId
      ? (state.mounted && state.selectedMountId === explicitMountId
          ? dismount(state)
          : summonMount(state, catalog, explicitMountId))
      : toggleMount(state, catalog, state.selectedMountId);
    if (!res.ok) return;
    state = res.state;
    if (state.mounted) {
      const m = catalog.byId.mounts.get(state.selectedMountId);
      state = pushFloatingText(state, {
        text: 'Reittier gerufen: ' + (m ? m.name : state.selectedMountId),
        kind: 'mount'
      });
    } else {
      state = pushFloatingText(state, { text: 'Abgesessen', kind: 'info' });
    }
    persist();
    renderQuickBar();
    renderDrawer();
    renderFloating();
    if (typeof onMountChanged === 'function') {
      onMountChanged(state, getMovementModifiers(state, catalog));
    }
  }

  function handleToggleFlight() {
    if (!state.mounted) {
      state = pushFloatingText(state, { text: 'Zuerst Reittier rufen (H)', kind: 'warn' });
      renderFloating();
      return;
    }
    const res = setMountFlight(state, catalog, !state.flying);
    if (!res.ok) return;
    state = res.state;
    state = pushFloatingText(state, {
      text: state.flying ? 'Drachenflug aktiviert' : 'Gleitlandung aktiv',
      kind: 'flight'
    });
    renderQuickBar();
    renderDrawer();
    renderFloating();
    if (typeof onMountChanged === 'function') {
      onMountChanged(state, getMovementModifiers(state, catalog));
    }
  }

  function handleSelectCompanion(companionId) {
    if (state.activeCompanionId === companionId) {
      handleDismissCompanion();
      return;
    }
    const res = summonCompanion(state, catalog, companionId);
    if (!res.ok) return;
    state = res.state;
    state = pushFloatingText(state, { text: 'Begleiter: ' + res.companion.name, kind: 'companion' });
    persist();
    renderDrawer();
    renderFloating();
    if (typeof onCompanionChanged === 'function') {
      onCompanionChanged(res.companion);
    }
  }

  function handleDismissCompanion() {
    const res = dismissCompanion(state);
    if (!res.ok || !res.changed) return;
    state = res.state;
    state = pushFloatingText(state, { text: 'Begleiter entlassen', kind: 'info' });
    persist();
    renderDrawer();
    renderFloating();
    if (typeof onCompanionChanged === 'function') {
      onCompanionChanged(null);
    }
  }

  function setDrawerOpen(open) {
    drawerOpen = Boolean(open);
    drawer.dataset.open = drawerOpen ? 'true' : 'false';
    drawer.hidden = !drawerOpen;
    wardrobeBtn.setAttribute('aria-expanded', drawerOpen ? 'true' : 'false');
    wardrobeBtn.classList.toggle('is-active', drawerOpen);
  }

  function renderQuickBar() {
    const mods = getMovementModifiers(state, catalog);
    mountBtn.classList.toggle('is-active', state.mounted);
    mountBtn.textContent = state.mounted ? 'Absitzen (H)' : 'Reittier (H)';

    flightBtn.classList.toggle('is-active', state.flying);
    flightBtn.disabled = !state.mounted;
    flightBtn.textContent = state.flying ? 'Landen (F)' : 'Flug (F)';

    drawerMountToggle.classList.toggle('is-active', state.mounted);
    drawerMountToggle.textContent = state.mounted ? 'Absitzen (H)' : 'Aufsitzen (H)';
    drawerFlightToggle.classList.toggle('is-active', state.flying);
    drawerFlightToggle.disabled = !state.mounted;
    drawerFlightToggle.textContent = state.flying ? 'Landen (F)' : 'Flug / Gleiten (F)';

    const speedLabel = mods.speedMultiplier.toFixed(2) + 'x';
    mountStatusPill.textContent = state.flying
      ? 'Flug · ' + speedLabel
      : state.mounted
        ? 'Beritten · ' + speedLabel
        : 'Zu Fuss · ' + speedLabel;
  }

  function renderDrawer() {
    // Avatars
    avatarGrid.replaceChildren();
    for (const avatar of catalog.avatars) {
      const btn = el('button', 'mmo-choice-card');
      btn.type = 'button';
      if (avatar.id === state.activeAvatarId) btn.classList.add('is-selected');
      const title = el('span', 'mmo-choice-name', avatar.label);
      const meta = el('span', 'mmo-choice-meta', avatar.variant + ' · ' + avatar.rig);
      btn.append(title, meta);
      btn.addEventListener('click', () => handleSelectAvatar(avatar.id));
      avatarGrid.append(btn);
    }

    // Skins
    skinGrid.replaceChildren();
    for (const skin of catalog.skins) {
      const chip = el('button', 'mmo-skin-chip');
      chip.type = 'button';
      if (skin.id === state.activeSkinId) chip.classList.add('is-selected');

      const swatches = el('span', 'mmo-swatches');
      for (const hex of [skin.colors.base, skin.colors.secondary, skin.colors.trim, skin.colors.glow]) {
        const dot = el('i', 'mmo-swatch');
        dot.style.backgroundColor = hex;
        swatches.append(dot);
      }
      const name = el('span', 'mmo-skin-name', skin.name);
      const biome = el('span', 'mmo-skin-biome', skin.biome);
      chip.append(swatches, name, biome);
      chip.addEventListener('click', () => handleSelectSkin(skin.id));
      skinGrid.append(chip);
    }

    // Mounts
    mountGrid.replaceChildren();
    for (const m of catalog.mounts) {
      const card = el('button', 'mmo-choice-card');
      card.type = 'button';
      const isActive = state.mounted && state.selectedMountId === m.id;
      const isSelected = state.selectedMountId === m.id;
      if (isActive) card.classList.add('is-selected');
      else if (isSelected) card.classList.add('is-staged');

      const row = el('span', 'mmo-choice-head');
      const dot = el('i', 'mmo-swatch');
      dot.style.backgroundColor = m.colors[0] || '#5af0fc';
      row.append(dot, el('span', 'mmo-choice-name', m.name));

      const meta = el(
        'span',
        'mmo-choice-meta',
        m.element.toUpperCase() + ' · ' + m.groundSpeedMult.toFixed(2) + 'x / ' + m.flightSpeedMult.toFixed(2) + 'x'
      );
      card.append(row, meta);
      card.addEventListener('click', () => handleToggleMount(m.id));
      mountGrid.append(card);
    }

    // Companions
    compGrid.replaceChildren();
    dismissCompBtn.disabled = !state.activeCompanionId;
    for (const comp of catalog.companions) {
      const card = el('button', 'mmo-choice-card');
      card.type = 'button';
      if (state.activeCompanionId === comp.id) card.classList.add('is-selected');

      const row = el('span', 'mmo-choice-head');
      const dot = el('i', 'mmo-swatch');
      dot.style.backgroundColor = comp.colors[0] || '#5af0fc';
      row.append(dot, el('span', 'mmo-choice-name', comp.name));

      const meta = el('span', 'mmo-choice-meta', comp.title + ' · ' + comp.element);
      card.append(row, meta);
      card.addEventListener('click', () => handleSelectCompanion(comp.id));
      compGrid.append(card);
    }

    renderQuickBar();
  }

  function renderFeed() {
    const feed = state.feed;
    const sig = feed.party.map(m => m.id + ':' + m.hpPct + ':' + m.status).join('|')
      + '||' + feed.events.map(e => e.id).join(',');
    if (sig === lastFeedSignature) return;
    lastFeedSignature = sig;

    partyList.replaceChildren();
    for (const member of feed.party) {
      const row = el('div', 'mmo-party-row');
      const top = el('div', 'mmo-party-top');
      top.append(
        el('span', 'mmo-party-role', member.role),
        el('span', 'mmo-party-name', member.name),
        el('span', 'mmo-party-hp-txt', member.hpPct + '%')
      );
      const bar = el('div', 'mmo-hp-bar');
      const fill = el('div', 'mmo-hp-fill');
      fill.style.width = member.hpPct + '%';
      bar.append(fill);
      const status = el('div', 'mmo-party-status', member.status);
      row.append(top, bar, status);
      partyList.append(row);
    }

    eventList.replaceChildren();
    const recent = feed.events.slice(-4);
    for (const evt of recent) {
      const li = el('li', 'mmo-event-item');
      li.append(
        el('span', 'mmo-event-cat', evt.category.toUpperCase()),
        el('span', 'mmo-event-text', evt.text)
      );
      eventList.append(li);
    }
  }

  function renderFloating() {
    const items = state.feed.floatingTexts || [];
    const sig = items.map(i => i.id + ':' + Math.round(i.age * 10)).join('|');
    if (sig === lastFloatSignature) return;
    lastFloatSignature = sig;

    floatingLayer.replaceChildren();
    for (const item of items) {
      const node = el('div', 'mmo-float-item mmo-float-' + item.kind, item.text);
      const progress = Math.min(1, item.age / Math.max(0.1, item.duration));
      node.style.opacity = String(Math.max(0, 1 - progress * progress));
      node.style.transform = 'translateY(' + Math.round(-progress * 26) + 'px)';
      floatingLayer.append(node);
    }
  }

  wardrobeBtn.addEventListener('click', () => setDrawerOpen(!drawerOpen));
  drawerClose.addEventListener('click', () => setDrawerOpen(false));
  mountBtn.addEventListener('click', () => handleToggleMount());
  flightBtn.addEventListener('click', () => handleToggleFlight());
  drawerMountToggle.addEventListener('click', () => handleToggleMount());
  drawerFlightToggle.addEventListener('click', () => handleToggleFlight());
  dismissCompBtn.addEventListener('click', () => handleDismissCompanion());

  function onKeyDown(event) {
    if (document.body.classList.contains('photo-mode')) return;
    const tag = document.activeElement?.tagName;
    if (['INPUT', 'SELECT', 'TEXTAREA'].includes(tag) || document.activeElement?.isContentEditable) return;

    if (event.code === 'Escape' && drawerOpen) {
      setDrawerOpen(false);
      event.preventDefault();
      return;
    }
    if (event.repeat) return;
    if (event.code === 'KeyV') {
      setDrawerOpen(!drawerOpen);
      event.preventDefault();
      return;
    }
    if (event.code === 'KeyH') {
      handleToggleMount();
      event.preventDefault();
      return;
    }
    if (event.code === 'KeyF') {
      handleToggleFlight();
      event.preventDefault();
    }
  }

  document.addEventListener('keydown', onKeyDown);

  renderDrawer();
  renderFeed();
  renderFloating();

  return {
    getCatalog: () => catalog,
    getState: () => state,
    getActiveSkin: () => catalog.byId.skins.get(state.activeSkinId) || null,
    getMovementModifiers: () => getMovementModifiers(state, catalog),
    isDrawerOpen: () => drawerOpen,
    setDrawerOpen,
    syncAvatarSelection(avatarId) {
      const res = selectAvatar(state, catalog, avatarId);
      if (res.ok) {
        state = res.state;
        persist();
        renderDrawer();
      }
    },
    pushStatusText(text, kind = 'info') {
      state = pushFloatingText(state, { text, kind });
      renderFloating();
    },
    update(dtSeconds) {
      const stepped = stepWorldFeed(state, dtSeconds);
      state = stepped.state;
      renderFeed();
      renderFloating();
    },
    dispose() {
      document.removeEventListener('keydown', onKeyDown);
      root.remove();
    }
  };
}
