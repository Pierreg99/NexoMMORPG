/**
 * NexoMMORPG Slice N2 — Combat, Precision Overdrive & Dragon Boss HUD.
 * Safe DOM only (createElement + textContent; no raw HTML injection, no emojis).
 */

import {
  SKILL_HOTBAR,
  createCombatState,
  spawnEncounter,
  executeSkill,
  triggerDodge,
  triggerParry,
  activateOverdrive,
  setOverdriveStyle,
  resetPlayer,
  stepCombat,
} from '../logic/combat-overdrive.mjs';

function el(tag, className, text) {
  const node = document.createElement(tag);
  if (className) node.className = className;
  if (text !== undefined) node.textContent = text;
  return node;
}

function createBar(fillClass, labelText, slim) {
  const track = el('div', slim ? 'combat-bar-track slim' : 'combat-bar-track');
  const fill = el('div', 'combat-bar-fill ' + fillClass);
  track.appendChild(fill);
  let leftLabel = null;
  let rightLabel = null;
  if (!slim) {
    const label = el('div', 'combat-bar-label');
    leftLabel = el('span', '', labelText || '');
    rightLabel = el('span', '', '');
    label.appendChild(leftLabel);
    label.appendChild(rightLabel);
    track.appendChild(label);
  }
  return { track, fill, leftLabel, rightLabel };
}

function isTypingTarget(target) {
  if (!target) return false;
  if (['INPUT', 'SELECT', 'TEXTAREA'].includes(target.tagName)) return true;
  return Boolean(target.isContentEditable);
}

export function createCombatHud(options = {}) {
  const mount = options.mount || document.body;
  const getPlayerPosition = options.getPlayerPosition || (() => ({ x: 0, z: 0 }));
  const state = createCombatState({
    overdriveData: options.overdriveData,
    dragonsData: options.dragonsData,
    position: getPlayerPosition(),
  });

  const root = el('div', 'combat-hud-root');
  root.id = 'combatHudRoot';
  root.setAttribute('aria-label', 'Kampf- und Boss-HUD');

  // --- Top-Center Dragon / World Boss Frame ---
  const bossFrame = el('section', 'combat-panel combat-boss-frame');
  bossFrame.id = 'combatBossFrame';

  const bossControls = el('div', 'combat-boss-controls');
  const bossSelect = el('select');
  bossSelect.id = 'combatBossSelect';
  bossSelect.setAttribute('aria-label', 'Drachen-Boss waehlen');

  for (const creature of state.catalog) {
    const opt = document.createElement('option');
    opt.value = creature.id;
    const prefix = creature.isBoss ? '[BOSS] ' : '[WILD] ';
    opt.textContent =
      prefix +
      creature.name +
      ' · ' +
      creature.title +
      ' (' +
      creature.element.toUpperCase() +
      ')';
    bossSelect.appendChild(opt);
  }

  const challengeBtn = el('button', 'combat-mini-btn', 'Herausfordern');
  challengeBtn.type = 'button';
  challengeBtn.id = 'combatChallengeBtn';

  const reviveBtn = el('button', 'combat-mini-btn', 'Reset');
  reviveBtn.type = 'button';
  reviveBtn.id = 'combatResetBtn';

  bossControls.appendChild(bossSelect);
  bossControls.appendChild(challengeBtn);
  bossControls.appendChild(reviveBtn);
  bossFrame.appendChild(bossControls);

  const bossHeader = el('div', 'combat-boss-header');
  const bossTitle = el('div', 'combat-boss-title', 'Kein aktives Ziel');
  const bossMeta = el('div', 'combat-boss-meta');
  const bossElementBadge = el('span', 'combat-badge', 'BEREIT');
  const bossPhaseBadge = el('span', 'combat-badge', 'PHASE I');
  const bossStateBadge = el('span', 'combat-badge', 'PATROL');
  bossMeta.appendChild(bossElementBadge);
  bossMeta.appendChild(bossPhaseBadge);
  bossMeta.appendChild(bossStateBadge);
  bossHeader.appendChild(bossTitle);
  bossHeader.appendChild(bossMeta);
  bossFrame.appendChild(bossHeader);

  const bossHpBar = createBar('boss-hp', 'HP', false);
  const bossStaggerBar = createBar('boss-stagger', 'STAGGER', true);
  bossFrame.appendChild(bossHpBar.track);
  bossFrame.appendChild(bossStaggerBar.track);

  const telegraphBox = el('div', 'combat-telegraph-box');
  telegraphBox.hidden = true;
  const telegraphTextRow = el('div', 'combat-telegraph-text');
  const telegraphLabel = el('span', '', 'TELEGRAPH');
  const telegraphCountdown = el('span', '', '0.0s');
  telegraphTextRow.appendChild(telegraphLabel);
  telegraphTextRow.appendChild(telegraphCountdown);
  const telegraphBar = createBar('telegraph', '', true);
  telegraphBox.appendChild(telegraphTextRow);
  telegraphBox.appendChild(telegraphBar.track);
  bossFrame.appendChild(telegraphBox);

  root.appendChild(bossFrame);

  // --- Bottom-Center Player Vitals, Overdrive & 6-Slot Hotbar ---
  const playerDock = el('section', 'combat-player-dock');
  playerDock.id = 'combatPlayerDock';

  const feedPanel = el('div', 'combat-panel combat-feed');
  feedPanel.id = 'combatFeed';
  feedPanel.setAttribute('aria-live', 'polite');
  playerDock.appendChild(feedPanel);

  const vitalsPanel = el('div', 'combat-panel combat-vitals');
  const vitalsGrid = el('div', 'combat-vitals-grid');
  const playerHpBar = createBar('player-hp', 'HP', false);
  const playerStaminaBar = createBar('player-stamina', 'AUSDAUER', false);
  const playerEnergyBar = createBar('player-energy', 'ENERGIE', false);
  vitalsGrid.appendChild(playerHpBar.track);
  vitalsGrid.appendChild(playerStaminaBar.track);
  vitalsGrid.appendChild(playerEnergyBar.track);
  vitalsPanel.appendChild(vitalsGrid);

  const overdriveRow = el('div', 'combat-overdrive-row');
  const overdriveBar = createBar('overdrive', 'PRECISION OVERDRIVE', false);
  const styleSelect = el('select');
  styleSelect.id = 'combatStyleSelect';
  styleSelect.setAttribute('aria-label', 'Overdrive-Klassenstil');
  for (const cls of state.profiles.classes) {
    const opt = document.createElement('option');
    opt.value = cls.id;
    opt.textContent = cls.name;
    if (cls.id === state.overdrive.styleId) opt.selected = true;
    styleSelect.appendChild(opt);
  }
  overdriveRow.appendChild(overdriveBar.track);
  overdriveRow.appendChild(styleSelect);
  vitalsPanel.appendChild(overdriveRow);
  playerDock.appendChild(vitalsPanel);

  const hotbarPanel = el('div', 'combat-panel combat-hotbar');
  hotbarPanel.id = 'combatHotbar';
  const skillButtons = new Map();

  for (const skill of SKILL_HOTBAR) {
    const btn = el('button', 'combat-skill-btn');
    btn.type = 'button';
    btn.dataset.slot = String(skill.slot);
    const keyEl = el('span', 'combat-skill-key', '[' + skill.key + ']');
    const nameEl = el('span', 'combat-skill-name', skill.name);
    const costParts = [];
    if (skill.staminaCost > 0) costParts.push('ST ' + skill.staminaCost);
    if (skill.energyCost > 0) costParts.push('EN ' + skill.energyCost);
    if (skill.requiresOverdrive) costParts.push('OD 100%');
    const costEl = el('span', 'combat-skill-cost', costParts.join(' · ') || 'FREI');
    const cdOverlay = el('span', 'combat-skill-cd', '');
    cdOverlay.hidden = true;
    btn.appendChild(keyEl);
    btn.appendChild(nameEl);
    btn.appendChild(costEl);
    btn.appendChild(cdOverlay);
    btn.addEventListener('click', () => {
      executeSkill(state, skill.slot);
      render();
    });
    hotbarPanel.appendChild(btn);
    skillButtons.set(skill.slot, { btn, cdOverlay, skill });
  }
  playerDock.appendChild(hotbarPanel);

  const actionsRow = el('div', 'combat-actions-row');
  const dodgeBtn = el('button', 'combat-action-btn', 'Ausweichen [SPACE]');
  dodgeBtn.type = 'button';
  const parryBtn = el('button', 'combat-action-btn', 'Parade [Q]');
  parryBtn.type = 'button';
  const overdriveBtn = el('button', 'combat-action-btn', 'Overdrive [R]');
  overdriveBtn.type = 'button';
  actionsRow.appendChild(dodgeBtn);
  actionsRow.appendChild(parryBtn);
  actionsRow.appendChild(overdriveBtn);
  playerDock.appendChild(actionsRow);

  root.appendChild(playerDock);
  mount.appendChild(root);

  function startSelectedEncounter() {
    const id = bossSelect.value || state.catalog[0]?.id;
    if (!id) return;
    const pos = getPlayerPosition();
    state.player.position = { x: Number(pos.x) || 0, z: Number(pos.z) || 0 };
    spawnEncounter(state, id, {
      position: { x: state.player.position.x, z: state.player.position.z - 4.0 },
      initialAiState: 'aggro',
    });
    render();
  }

  challengeBtn.addEventListener('click', startSelectedEncounter);
  reviveBtn.addEventListener('click', () => {
    resetPlayer(state);
    startSelectedEncounter();
  });
  styleSelect.addEventListener('change', () => {
    setOverdriveStyle(state, styleSelect.value);
    render();
  });
  dodgeBtn.addEventListener('click', () => {
    triggerDodge(state);
    render();
  });
  parryBtn.addEventListener('click', () => {
    triggerParry(state);
    render();
  });
  overdriveBtn.addEventListener('click', () => {
    activateOverdrive(state);
    render();
  });

  function onKeyDown(event) {
    if (isTypingTarget(document.activeElement)) return;
    if (document.body.classList.contains('photo-mode')) return;
    if (event.repeat) return;

    if (event.code >= 'Digit1' && event.code <= 'Digit6') {
      const slot = Number(event.code.slice(5));
      executeSkill(state, slot);
      render();
      event.preventDefault();
      return;
    }
    if (event.code === 'Space') {
      triggerDodge(state);
      render();
      event.preventDefault();
      return;
    }
    if (event.code === 'KeyQ') {
      triggerParry(state);
      render();
      event.preventDefault();
      return;
    }
    if (event.code === 'KeyR') {
      activateOverdrive(state);
      render();
      event.preventDefault();
    }
  }
  document.addEventListener('keydown', onKeyDown);

  // Auto-select a regional boss candidate if available
  const regionId = options.getRegionId ? options.getRegionId() : null;
  const defaultBoss =
    state.catalog.find((c) => c.biome === regionId && c.isBoss) ||
    state.catalog.find((c) => c.isBoss) ||
    state.catalog[0];
  if (defaultBoss) {
    bossSelect.value = defaultBoss.id;
    spawnEncounter(state, defaultBoss.id, {
      position: { x: state.player.position.x, z: state.player.position.z - 4.0 },
      initialAiState: 'patrol',
    });
  }

  let lastRenderedEventId = -1;

  function render() {
    const p = state.player;
    const od = state.overdrive;
    const enc = state.encounter;

    // Player bars
    playerHpBar.fill.style.width = Math.round((p.hp / p.maxHp) * 100) + '%';
    playerHpBar.rightLabel.textContent = Math.round(p.hp) + ' / ' + p.maxHp;

    playerStaminaBar.fill.style.width = Math.round((p.stamina / p.maxStamina) * 100) + '%';
    playerStaminaBar.rightLabel.textContent = Math.round(p.stamina) + '';

    playerEnergyBar.fill.style.width = Math.round((p.energy / p.maxEnergy) * 100) + '%';
    playerEnergyBar.rightLabel.textContent = Math.round(p.energy) + '';

    // Overdrive gauge
    const odPct = Math.round((od.gauge / od.maxGauge) * 100);
    overdriveBar.fill.style.width = odPct + '%';
    overdriveBar.fill.classList.toggle('active', od.active);
    overdriveBar.leftLabel.textContent = od.active
      ? 'OVERDRIVE AKTIV · ' + od.styleName.toUpperCase()
      : 'PRECISION OVERDRIVE · ' + od.styleName.toUpperCase();
    overdriveBar.rightLabel.textContent = od.active
      ? od.remaining.toFixed(1) + 's'
      : odPct + '%';

    const odReady = !od.active && od.gauge >= od.maxGauge;
    overdriveBtn.classList.toggle('overdrive-ready', odReady);
    overdriveBtn.disabled = !p.alive || (!odReady && !od.active);
    overdriveBtn.textContent = od.active
      ? 'Overdrive (' + od.remaining.toFixed(1) + 's)'
      : odReady
        ? 'Overdrive BEREIT [R]'
        : 'Overdrive ' + odPct + '% [R]';

    dodgeBtn.disabled = !p.alive || p.cooldowns.dodge > 0 || p.stamina < 20;
    dodgeBtn.textContent =
      p.cooldowns.dodge > 0
        ? 'Ausweichen (' + p.cooldowns.dodge.toFixed(1) + 's)'
        : 'Ausweichen [SPACE]';

    parryBtn.disabled = !p.alive || p.cooldowns.parry > 0 || p.stamina < 10;
    parryBtn.textContent =
      p.cooldowns.parry > 0
        ? 'Parade (' + p.cooldowns.parry.toFixed(1) + 's)'
        : 'Parade [Q]';

    // 6-slot hotbar
    for (const [slot, item] of skillButtons.entries()) {
      const cd = p.cooldowns[slot] || 0;
      const lacksResource =
        p.stamina < item.skill.staminaCost || p.energy < item.skill.energyCost;
      const lacksOd =
        Boolean(item.skill.requiresOverdrive) && !od.active && od.gauge < od.maxGauge;
      item.btn.disabled = !p.alive || cd > 0 || lacksResource || lacksOd;
      item.btn.classList.toggle(
        'ready-ultimate',
        Boolean(item.skill.requiresOverdrive) && (od.active || odReady),
      );
      item.cdOverlay.hidden = cd <= 0;
      if (cd > 0) item.cdOverlay.textContent = cd.toFixed(1) + 's';
    }

    // Boss target frame
    if (enc) {
      bossTitle.textContent = enc.name + ' · ' + enc.title;
      bossElementBadge.textContent = enc.element.toUpperCase() + ' · ' + enc.rarity.toUpperCase();
      bossPhaseBadge.textContent = 'PHASE ' + (enc.phase === 3 ? 'III' : enc.phase === 2 ? 'II' : 'I');
      bossPhaseBadge.className = 'combat-badge phase-' + enc.phase;
      bossStateBadge.textContent = enc.aiState.toUpperCase();

      const hpPct = enc.maxHp > 0 ? Math.round((enc.hp / enc.maxHp) * 100) : 0;
      bossHpBar.fill.style.width = hpPct + '%';
      bossHpBar.rightLabel.textContent = enc.hp + ' / ' + enc.maxHp + ' (' + hpPct + '%)';

      const stagPct = enc.maxStagger > 0 ? Math.round((enc.stagger / enc.maxStagger) * 100) : 0;
      bossStaggerBar.fill.style.width = stagPct + '%';

      if (enc.telegraph) {
        telegraphBox.hidden = false;
        telegraphLabel.textContent = 'TELEGRAPH: ' + enc.telegraph.label;
        telegraphCountdown.textContent = enc.telegraph.remaining.toFixed(1) + 's';
        const progress = 1 - enc.telegraph.remaining / Math.max(0.01, enc.telegraph.duration);
        telegraphBar.fill.style.width = Math.round(progress * 100) + '%';
      } else {
        telegraphBox.hidden = true;
      }
    }

    // Combat feed (last 3 events)
    const latest = state.events[state.events.length - 1];
    const latestId = latest ? latest.id : 0;
    if (latestId !== lastRenderedEventId) {
      lastRenderedEventId = latestId;
      while (feedPanel.firstChild) feedPanel.removeChild(feedPanel.firstChild);
      const recent = state.events.slice(-3);
      if (!recent.length) {
        feedPanel.appendChild(
          el('div', 'combat-feed-line', 'Kampf bereit: Tasten 1-6, SPACE Ausweichen, Q Parade, R Overdrive.'),
        );
      } else {
        for (const ev of recent) {
          feedPanel.appendChild(el('div', 'combat-feed-line type-' + ev.type, ev.message));
        }
      }
    }
  }

  render();

  return {
    state,
    update(dt, playerPosition) {
      stepCombat(state, dt, { playerPosition });
      render();
    },
    destroy() {
      document.removeEventListener('keydown', onKeyDown);
      root.remove();
    },
  };
}
