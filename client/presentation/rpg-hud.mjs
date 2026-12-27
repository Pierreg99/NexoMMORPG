/**
 * NexoMMORPG Slice N3 — Safe DOM RPG HUD (Inventory, Quests, Crafting, Talents, Save).
 * Uses createElement/textContent exclusively (safe DOM nodes only, no emojis, hidden in photo-mode).
 */

import {
  RPG_MAX_INVENTORY_SLOTS,
  RPG_MAX_UPGRADE_TIER,
  kRpgEquipmentSlots,
  kRpgItemCatalog,
  kRpgQuestCatalog,
  kRpgRecipes,
  kRpgTalentCatalog,
  xpForLevel,
  computeDerivedStats,
  computeItemEffectiveStats,
  countInventoryItem,
  getUpgradeCost,
  isQuestReadyToComplete,
  serializeRpgSave
} from '../logic/progression-rpg.mjs';

const TABS = Object.freeze([
  { id: 'inventory', label: 'Inventory & Gear', hotkey: 'I' },
  { id: 'quests', label: 'Quests & Bounties', hotkey: 'J' },
  { id: 'crafting', label: 'Crafting & Upgrade', hotkey: 'C' },
  { id: 'talents', label: 'Talents & Stats', hotkey: 'K' },
  { id: 'save', label: 'Save & Backup', hotkey: 'Save' }
]);

const SLOT_LABELS = Object.freeze({
  weapon: 'Weapon',
  armor: 'Armor',
  cloak: 'Cloak',
  ring: 'Ring',
  relic: 'Relic'
});

function el(tag, className, text) {
  const node = document.createElement(tag);
  if (className) node.className = className;
  if (text !== undefined && text !== null) node.textContent = String(text);
  return node;
}

function clearNode(node) {
  while (node.firstChild) node.removeChild(node.firstChild);
}

function formatStatsLine(stats) {
  const parts = [];
  if (stats.maxHp) parts.push('+' + stats.maxHp + ' HP');
  if (stats.attack) parts.push('+' + stats.attack + ' ATK');
  if (stats.defense) parts.push('+' + stats.defense + ' DEF');
  if (stats.critChance) parts.push('+' + Math.round(stats.critChance * 100) + '% CRIT');
  if (stats.speed) parts.push('+' + stats.speed + ' SPD');
  if (stats.overdriveGain) parts.push('+' + Math.round(stats.overdriveGain * 100) + '% OD');
  return parts.join(' | ');
}

export function createRpgHud(options) {
  const {
    getRpgState,
    onEquipItem,
    onUnequipSlot,
    onUseConsumable,
    onAcceptQuest,
    onCompleteQuest,
    onCraftRecipe,
    onUpgradeSlot,
    onUnlockTalent,
    onSaveNow,
    onImportJson,
    onResetRpg
  } = options;

  let isOpen = false;
  let activeTab = 'inventory';
  let feedbackText = '';
  let feedbackError = false;

  // Compact top RPG bar
  const bar = el('div', 'panel n3-rpg-bar');
  bar.setAttribute('role', 'region');
  bar.setAttribute('aria-label', 'RPG Progression Bar');

  const strip = el('div', 'n3-strip');
  const levelBadge = el('span', 'n3-level-badge', 'Lv. 1');
  const xpWrap = el('div', 'n3-xp-wrap');
  const xpTrack = el('div', 'n3-xp-track');
  const xpFill = el('div', 'n3-xp-fill');
  xpTrack.appendChild(xpFill);
  const xpText = el('span', 'n3-meta-text', '0/100 XP');
  xpWrap.append(xpTrack, xpText);

  const goldText = el('span', 'n3-gold-text', '100 Gold');
  const tpText = el('span', 'n3-meta-text', '1 TP');
  strip.append(levelBadge, xpWrap, goldText, tpText);

  const actions = el('div', 'n3-bar-actions');
  const barButtons = new Map();
  for (const tab of TABS) {
    const btn = el('button', 'n3-bar-btn', tab.hotkey);
    btn.type = 'button';
    btn.title = tab.label;
    btn.addEventListener('click', () => {
      if (isOpen && activeTab === tab.id) {
        setOpen(false);
      } else {
        openTab(tab.id);
      }
    });
    actions.appendChild(btn);
    barButtons.set(tab.id, btn);
  }
  bar.append(strip, actions);
  document.body.appendChild(bar);

  // Modal Character Drawer
  const backdrop = el('div', 'n3-drawer-backdrop');
  backdrop.hidden = true;
  backdrop.addEventListener('click', event => {
    if (event.target === backdrop) setOpen(false);
  });

  const drawer = el('div', 'panel n3-drawer');
  drawer.setAttribute('role', 'dialog');
  drawer.setAttribute('aria-modal', 'true');
  drawer.setAttribute('aria-label', 'NEXO Character Progression');

  const header = el('div', 'n3-drawer-header');
  const title = el('h2', 'n3-drawer-title', 'Auralis Character Ledger');
  const closeBtn = el('button', 'n3-btn-sm', 'Close (Esc)');
  closeBtn.type = 'button';
  closeBtn.addEventListener('click', () => setOpen(false));
  header.append(title, closeBtn);

  const tabsRow = el('div', 'n3-tabs');
  tabsRow.setAttribute('role', 'tablist');
  const tabButtons = new Map();
  for (const tab of TABS) {
    const btn = el('button', 'n3-tab-btn', tab.label);
    btn.type = 'button';
    btn.setAttribute('role', 'tab');
    btn.addEventListener('click', () => {
      activeTab = tab.id;
      render();
    });
    tabsRow.appendChild(btn);
    tabButtons.set(tab.id, btn);
  }

  const feedbackBox = el('div', 'n3-feedback');
  feedbackBox.hidden = true;

  const body = el('div', 'n3-drawer-body');

  drawer.append(header, tabsRow, feedbackBox, body);
  backdrop.appendChild(drawer);
  document.body.appendChild(backdrop);

  function setFeedback(message, isErr = false) {
    feedbackText = message || '';
    feedbackError = Boolean(isErr);
    if (!feedbackText) {
      feedbackBox.hidden = true;
      return;
    }
    feedbackBox.hidden = false;
    feedbackBox.className = feedbackError ? 'n3-feedback error' : 'n3-feedback';
    feedbackBox.textContent = feedbackText;
  }

  function runAction(fn) {
    const res = fn();
    if (res && res.ok === false) {
      setFeedback(res.error || 'Action failed.', true);
    } else if (res && res.message) {
      setFeedback(res.message, false);
    }
    render();
  }

  function renderInventoryTab(state) {
    const grid = el('div', 'n3-grid-2');

    // Equipped gear section
    const eqSection = el('section', 'n3-section');
    eqSection.appendChild(el('h3', 'n3-section-title', 'Equipped Gear'));
    for (const slot of kRpgEquipmentSlots) {
      const card = el('div', 'n3-card');
      const eq = state.equipment[slot];
      const top = el('div', 'n3-card-row');
      if (eq) {
        const def = kRpgItemCatalog[eq.itemId];
        const tierSuffix = eq.upgradeTier > 0 ? ' +' + eq.upgradeTier : '';
        const nameNode = el('span', 'n3-item-name n3-rarity-' + (def?.rarity || 'common'), (def?.name || eq.itemId) + tierSuffix);
        const unequipBtn = el('button', 'n3-btn-sm', 'Unequip');
        unequipBtn.type = 'button';
        unequipBtn.addEventListener('click', () => runAction(() => onUnequipSlot(slot)));
        top.append(nameNode, unequipBtn);
        card.appendChild(top);
        const stats = computeItemEffectiveStats(eq);
        card.appendChild(el('div', 'n3-sub', SLOT_LABELS[slot] + ' · ' + formatStatsLine(stats)));
      } else {
        top.append(el('span', 'n3-sub', SLOT_LABELS[slot] + ': Empty'));
        card.appendChild(top);
      }
      eqSection.appendChild(card);
    }

    // Inventory section
    const invSection = el('section', 'n3-section');
    invSection.appendChild(
      el('h3', 'n3-section-title', 'Inventory (' + state.inventory.length + '/' + RPG_MAX_INVENTORY_SLOTS + ')')
    );

    if (state.inventory.length === 0) {
      invSection.appendChild(el('div', 'n3-sub', 'Inventory is empty.'));
    } else {
      for (const entry of state.inventory) {
        const def = kRpgItemCatalog[entry.itemId];
        const card = el('div', 'n3-card');
        const top = el('div', 'n3-card-row');
        const tierSuffix = entry.upgradeTier > 0 ? ' +' + entry.upgradeTier : '';
        const qtySuffix = def?.stackable ? ' x' + entry.quantity : '';
        const label = (def?.name || entry.itemId) + tierSuffix + qtySuffix;
        top.appendChild(el('span', 'n3-item-name n3-rarity-' + (def?.rarity || 'common'), label));

        if (def?.category === 'equipment') {
          const btn = el('button', 'n3-btn-sm', 'Equip');
          btn.type = 'button';
          btn.addEventListener('click', () => runAction(() => onEquipItem(entry.instanceId)));
          top.appendChild(btn);
        } else if (def?.category === 'consumable') {
          const btn = el('button', 'n3-btn-sm', 'Use');
          btn.type = 'button';
          btn.addEventListener('click', () => runAction(() => onUseConsumable(entry.itemId)));
          top.appendChild(btn);
        } else {
          top.appendChild(el('span', 'n3-sub', 'Material'));
        }
        card.appendChild(top);
        const detail = def?.category === 'equipment'
          ? SLOT_LABELS[def.slot] + ' · ' + formatStatsLine(computeItemEffectiveStats(entry))
          : (def?.description || '');
        card.appendChild(el('div', 'n3-sub', detail));
        invSection.appendChild(card);
      }
    }

    grid.append(eqSection, invSection);
    body.appendChild(grid);
  }

  function renderQuestsTab(state) {
    const activeIds = Object.keys(state.quests.active);
    const completedSet = new Set(state.quests.completed);

    const activeSection = el('section', 'n3-section');
    activeSection.appendChild(el('h3', 'n3-section-title', 'Active Quests (' + activeIds.length + ')'));
    if (activeIds.length === 0) {
      activeSection.appendChild(el('div', 'n3-sub', 'No active quests. Accept one from the ledger below.'));
    } else {
      for (const qid of activeIds) {
        const def = kRpgQuestCatalog[qid];
        const prog = state.quests.active[qid];
        if (!def) continue;
        const card = el('div', 'n3-card');
        const top = el('div', 'n3-card-row');
        top.appendChild(el('span', 'n3-item-name', '[' + def.kind.toUpperCase() + '] ' + def.title));
        const ready = isQuestReadyToComplete(state, qid);
        const btn = el('button', 'n3-btn-sm', ready ? 'Claim Rewards' : 'In Progress');
        btn.type = 'button';
        btn.disabled = !ready;
        btn.addEventListener('click', () => runAction(() => onCompleteQuest(qid)));
        top.appendChild(btn);
        card.appendChild(top);
        card.appendChild(el('div', 'n3-sub', 'NPC: ' + def.giverNpc + ' · Region: ' + def.regionId));
        for (const obj of def.objectives) {
          const cur = prog.progress[obj.id] || 0;
          card.appendChild(el('div', 'n3-sub', '- ' + obj.label + ': ' + cur + ' / ' + obj.target));
        }
        activeSection.appendChild(card);
      }
    }

    const availSection = el('section', 'n3-section');
    availSection.appendChild(el('h3', 'n3-section-title', 'Available Quests & Dragon Bounties'));
    let availCount = 0;
    for (const def of Object.values(kRpgQuestCatalog)) {
      if (state.quests.active[def.id] || completedSet.has(def.id)) continue;
      availCount++;
      const card = el('div', 'n3-card');
      const top = el('div', 'n3-card-row');
      top.appendChild(el('span', 'n3-item-name', '[' + def.kind.toUpperCase() + '] ' + def.title));
      const btn = el('button', 'n3-btn-sm', 'Accept');
      btn.type = 'button';
      btn.addEventListener('click', () => runAction(() => onAcceptQuest(def.id)));
      top.appendChild(btn);
      card.appendChild(top);
      card.appendChild(el('div', 'n3-sub', def.description));
      card.appendChild(
        el('div', 'n3-sub', 'Giver: ' + def.giverNpc + ' · Reward: ' + def.rewards.xp + ' XP, ' + def.rewards.gold + ' Gold')
      );
      availSection.appendChild(card);
    }
    if (availCount === 0) {
      availSection.appendChild(el('div', 'n3-sub', 'All quests accepted or completed.'));
    }

    const doneSection = el('section', 'n3-section');
    doneSection.appendChild(el('h3', 'n3-section-title', 'Completed (' + state.quests.completed.length + ')'));
    if (state.quests.completed.length === 0) {
      doneSection.appendChild(el('div', 'n3-sub', 'None completed yet.'));
    } else {
      for (const qid of state.quests.completed) {
        const def = kRpgQuestCatalog[qid];
        doneSection.appendChild(el('div', 'n3-sub', '- ' + (def ? def.title : qid)));
      }
    }

    body.append(activeSection, availSection, doneSection);
  }

  function renderCraftingTab(state) {
    const grid = el('div', 'n3-grid-2');

    const craftSection = el('section', 'n3-section');
    craftSection.appendChild(el('h3', 'n3-section-title', 'Crafting Workbench'));
    for (const recipe of Object.values(kRpgRecipes)) {
      const outDef = kRpgItemCatalog[recipe.outputItemId];
      const card = el('div', 'n3-card');
      const top = el('div', 'n3-card-row');
      top.appendChild(el('span', 'n3-item-name n3-rarity-' + (outDef?.rarity || 'common'), recipe.name));
      const canGold = state.gold >= recipe.goldCost;
      const canMats = recipe.materials.every(m => countInventoryItem(state, m.itemId) >= m.quantity);
      const btn = el('button', 'n3-btn-sm', 'Craft');
      btn.type = 'button';
      btn.disabled = !(canGold && canMats);
      btn.addEventListener('click', () => runAction(() => onCraftRecipe(recipe.id)));
      top.appendChild(btn);
      card.appendChild(top);

      const costParts = [recipe.goldCost + ' Gold'];
      for (const m of recipe.materials) {
        const mDef = kRpgItemCatalog[m.itemId];
        const have = countInventoryItem(state, m.itemId);
        costParts.push((mDef?.name || m.itemId) + ' ' + have + '/' + m.quantity);
      }
      card.appendChild(el('div', 'n3-sub', 'Cost: ' + costParts.join(' · ')));
      craftSection.appendChild(card);
    }

    const upgSection = el('section', 'n3-section');
    upgSection.appendChild(el('h3', 'n3-section-title', 'Upgrade Equipped Gear (+1 to +' + RPG_MAX_UPGRADE_TIER + ')'));
    for (const slot of kRpgEquipmentSlots) {
      const eq = state.equipment[slot];
      const card = el('div', 'n3-card');
      if (!eq) {
        card.appendChild(el('div', 'n3-sub', SLOT_LABELS[slot] + ': No item equipped'));
        upgSection.appendChild(card);
        continue;
      }
      const def = kRpgItemCatalog[eq.itemId];
      const cost = getUpgradeCost(eq);
      const top = el('div', 'n3-card-row');
      top.appendChild(
        el('span', 'n3-item-name n3-rarity-' + (def?.rarity || 'common'), (def?.name || eq.itemId) + ' +' + (eq.upgradeTier || 0))
      );
      if (!cost) {
        top.appendChild(el('span', 'n3-sub', 'MAX'));
        card.appendChild(top);
      } else {
        const canGold = state.gold >= cost.goldCost;
        const canMats = cost.materials.every(m => countInventoryItem(state, m.itemId) >= m.quantity);
        const btn = el('button', 'n3-btn-sm', 'Upgrade -> +' + cost.nextTier);
        btn.type = 'button';
        btn.disabled = !(canGold && canMats);
        btn.addEventListener('click', () => runAction(() => onUpgradeSlot(slot)));
        top.appendChild(btn);
        card.appendChild(top);
        const parts = [cost.goldCost + ' Gold'];
        for (const m of cost.materials) {
          const mDef = kRpgItemCatalog[m.itemId];
          const have = countInventoryItem(state, m.itemId);
          parts.push((mDef?.name || m.itemId) + ' ' + have + '/' + m.quantity);
        }
        card.appendChild(el('div', 'n3-sub', 'Cost: ' + parts.join(' · ')));
      }
      upgSection.appendChild(card);
    }

    grid.append(craftSection, upgSection);
    body.appendChild(grid);
  }

  function renderTalentsTab(state) {
    const derived = computeDerivedStats(state);
    const statsSection = el('section', 'n3-section');
    statsSection.appendChild(
      el('h3', 'n3-section-title', 'Derived Character Stats (Talent Points: ' + state.talentPoints + ')')
    );

    const statsGrid = el('div', 'n3-stats-grid');
    const statItems = [
      ['HP', state.hp + ' / ' + derived.maxHp],
      ['Attack', String(derived.attack)],
      ['Defense', String(derived.defense)],
      ['Crit Chance', Math.round(derived.critChance * 100) + '%'],
      ['Speed', derived.speed.toFixed(2)],
      ['Overdrive Gain', Math.round(derived.overdriveGain * 100) + '%'],
      ['Stamina', state.stamina + ' / 100'],
      ['Overdrive', state.overdrive + '%']
    ];
    for (const [label, val] of statItems) {
      const box = el('div', 'n3-stat-box');
      box.append(el('span', 'n3-stat-label', label), el('span', 'n3-stat-val', val));
      statsGrid.appendChild(box);
    }
    statsSection.appendChild(statsGrid);

    const pathsGrid = el('div', 'n3-grid-3');
    for (const path of ['vanguard', 'arcanist', 'scout']) {
      const col = el('section', 'n3-section');
      col.appendChild(el('h3', 'n3-section-title', path + ' Path'));
      for (const talent of Object.values(kRpgTalentCatalog)) {
        if (talent.path !== path) continue;
        const rank = state.talents[talent.id] || 0;
        const reqMet = talent.requires.every(r => (state.talents[r.talentId] || 0) >= r.minRank);
        const canUnlock = state.talentPoints > 0 && rank < talent.maxRank && reqMet;

        const card = el('div', 'n3-card');
        const top = el('div', 'n3-card-row');
        top.appendChild(el('span', 'n3-item-name', talent.name + ' (' + rank + '/' + talent.maxRank + ')'));
        const btn = el('button', 'n3-btn-sm', rank >= talent.maxRank ? 'Max' : 'Unlock');
        btn.type = 'button';
        btn.disabled = !canUnlock;
        btn.addEventListener('click', () => runAction(() => onUnlockTalent(talent.id)));
        top.appendChild(btn);
        card.appendChild(top);
        card.appendChild(el('div', 'n3-sub', talent.description));
        card.appendChild(el('div', 'n3-sub', 'Per Rank: ' + formatStatsLine(talent.bonusesPerRank)));
        if (talent.requires.length > 0) {
          const reqStr = talent.requires
            .map(r => (kRpgTalentCatalog[r.talentId]?.name || r.talentId) + ' R' + r.minRank)
            .join(', ');
          card.appendChild(el('div', 'n3-sub', 'Requires: ' + reqStr));
        }
        col.appendChild(card);
      }
      pathsGrid.appendChild(col);
    }

    body.append(statsSection, pathsGrid);
  }

  function renderSaveTab(state) {
    const saveSection = el('section', 'n3-section');
    saveSection.appendChild(el('h3', 'n3-section-title', 'Versioned Local Save (schemaVersion: 1)'));
    saveSection.appendChild(
      el('div', 'n3-sub', 'Changes auto-save locally in browser storage. Export JSON for offline backup or transfer.')
    );

    const row = el('div', 'n3-row-wrap');
    const saveBtn = el('button', 'n3-btn-sm', 'Save Now');
    saveBtn.type = 'button';
    saveBtn.addEventListener('click', () => runAction(() => onSaveNow()));

    const exportBtn = el('button', 'n3-btn-sm', 'Export JSON');
    exportBtn.type = 'button';
    exportBtn.addEventListener('click', () => {
      try {
        const payload = serializeRpgSave(getRpgState());
        const blob = new Blob([payload], { type: 'application/json' });
        const url = URL.createObjectURL(blob);
        const a = document.createElement('a');
        a.href = url;
        a.download = 'nexommorpg-rpg-save-v1.json';
        document.body.appendChild(a);
        a.click();
        a.remove();
        URL.revokeObjectURL(url);
        setFeedback('Exported nexommorpg-rpg-save-v1.json.', false);
      } catch (err) {
        setFeedback('Export failed: ' + (err?.message || 'Unknown error'), true);
      }
    });

    const fileInput = document.createElement('input');
    fileInput.type = 'file';
    fileInput.accept = 'application/json,.json';
    fileInput.hidden = true;
    fileInput.addEventListener('change', async () => {
      const file = fileInput.files?.[0];
      if (!file) return;
      try {
        const text = await file.text();
        runAction(() => onImportJson(text));
      } catch {
        setFeedback('Could not read selected file.', true);
      }
      fileInput.value = '';
    });

    const importFileBtn = el('button', 'n3-btn-sm', 'Import File');
    importFileBtn.type = 'button';
    importFileBtn.addEventListener('click', () => fileInput.click());

    const resetBtn = el('button', 'n3-btn-sm', 'Reset RPG State');
    resetBtn.type = 'button';
    resetBtn.addEventListener('click', () => {
      if (!window.confirm('Reset RPG progression, inventory, quests and talents?')) return;
      runAction(() => onResetRpg());
    });

    row.append(saveBtn, exportBtn, importFileBtn, resetBtn, fileInput);
    saveSection.appendChild(row);

    const pasteLabel = el('div', 'n3-sub', 'Paste JSON Save Envelope to Import:');
    const textarea = el('textarea', 'n3-textarea');
    textarea.placeholder = '{"schemaVersion":1,"state":{...}}';

    const importPasteBtn = el('button', 'n3-btn-sm', 'Import Pasted JSON');
    importPasteBtn.type = 'button';
    importPasteBtn.addEventListener('click', () => {
      runAction(() => onImportJson(textarea.value.trim()));
    });

    saveSection.append(pasteLabel, textarea, importPasteBtn);
    body.appendChild(saveSection);
  }

  function render() {
    const state = getRpgState();
    if (!state) return;

    const needed = xpForLevel(state.level);
    const pct = Math.min(100, Math.round((state.xp / Math.max(1, needed)) * 100));
    levelBadge.textContent = 'Lv. ' + state.level;
    xpFill.style.width = pct + '%';
    xpText.textContent = state.xp + '/' + needed + ' XP';
    goldText.textContent = state.gold + ' Gold';
    tpText.textContent = state.talentPoints + ' TP';

    for (const [id, btn] of barButtons.entries()) {
      btn.classList.toggle('active', isOpen && activeTab === id);
    }

    if (!isOpen) return;

    for (const [id, btn] of tabButtons.entries()) {
      btn.setAttribute('aria-selected', String(id === activeTab));
    }

    clearNode(body);
    if (activeTab === 'inventory') renderInventoryTab(state);
    else if (activeTab === 'quests') renderQuestsTab(state);
    else if (activeTab === 'crafting') renderCraftingTab(state);
    else if (activeTab === 'talents') renderTalentsTab(state);
    else if (activeTab === 'save') renderSaveTab(state);
  }

  function setOpen(nextOpen) {
    isOpen = Boolean(nextOpen);
    backdrop.hidden = !isOpen;
    if (!isOpen) {
      setFeedback('', false);
    }
    render();
  }

  function openTab(tabId) {
    if (TABS.some(t => t.id === tabId)) {
      activeTab = tabId;
    }
    setOpen(true);
  }

  function toggleTab(tabId) {
    if (isOpen && activeTab === tabId) {
      setOpen(false);
    } else {
      openTab(tabId);
    }
  }

  render();

  return {
    update: render,
    setOpen,
    openTab,
    toggleTab,
    isOpen: () => isOpen,
    setFeedback
  };
}
