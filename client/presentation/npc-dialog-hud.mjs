/**
 * NexoMMORPG Slice N6 — Safe DOM NPC Interaction Prompt, Dialog, Quests & Merchant HUD.
 * Strictly uses createElement/textContent without raw HTML injection or emojis.
 */

import {
  getNpcById,
  getNpcDialogNode,
  getNpcQuestsSummary,
  getNpcShopCatalog,
  getItemSellPrice,
  getRepairCost,
  kNpcRoles
} from '../logic/world-npcs.mjs';
import { kRpgItemCatalog } from '../logic/progression-rpg.mjs';

function el(tag, className, text) {
  const node = document.createElement(tag);
  if (className) node.className = className;
  if (text !== undefined) node.textContent = text;
  return node;
}

export function createNpcDialogHud(options) {
  const {
    mount = document.body,
    getRpgState,
    onAcceptQuest,
    onCompleteQuest,
    onBuyItem,
    onSellItem,
    onRepairEquipment,
    onClose
  } = options;

  let activeNpcId = null;
  let currentNodeId = 'root';
  let activeTab = 'dialog';
  let feedbackText = '';
  let feedbackError = false;
  let lastPromptNpcId = null;

  // Floating proximity prompt above combat hotbar
  const promptEl = el('div', 'panel n6-npc-prompt');
  promptEl.hidden = true;
  const promptText = el('span', 'n6-prompt-text', '');
  const promptBtn = el('button', 'n6-btn n6-btn-primary', 'E · Sprechen');
  promptBtn.type = 'button';
  promptEl.append(promptText, promptBtn);
  mount.appendChild(promptEl);

  // Modal backdrop & dialog shell
  const backdrop = el('div', 'n6-dialog-backdrop');
  backdrop.hidden = true;
  const modal = el('section', 'panel n6-dialog-modal');
  modal.setAttribute('role', 'dialog');
  modal.setAttribute('aria-modal', 'true');
  modal.setAttribute('aria-label', 'NPC Dialog');

  const head = el('div', 'n6-dialog-head');
  const titleWrap = el('div', 'n6-title-wrap');
  const titleEl = el('h2', 'n6-dialog-title', '');
  const roleBadge = el('span', 'n6-role-badge', '');
  titleWrap.append(titleEl, roleBadge);

  const headRight = el('div', 'n6-head-right');
  const goldEl = el('span', 'n6-gold-pill', '0 Gold');
  const closeBtn = el('button', 'n6-btn', 'Schliessen · Esc');
  closeBtn.type = 'button';
  headRight.append(goldEl, closeBtn);
  head.append(titleWrap, headRight);

  const tabBar = el('div', 'n6-tabs');
  tabBar.setAttribute('role', 'tablist');
  const feedbackEl = el('div', 'n6-feedback');
  feedbackEl.hidden = true;
  const bodyEl = el('div', 'n6-dialog-body');

  modal.append(head, tabBar, feedbackEl, bodyEl);
  backdrop.appendChild(modal);
  mount.appendChild(backdrop);

  function setFeedback(message, isError = false) {
    feedbackText = message || '';
    feedbackError = Boolean(isError);
    if (!feedbackText) {
      feedbackEl.hidden = true;
      feedbackEl.textContent = '';
      feedbackEl.classList.remove('error');
    } else {
      feedbackEl.hidden = false;
      feedbackEl.textContent = feedbackText;
      feedbackEl.classList.toggle('error', feedbackError);
    }
  }

  function renderTabs(npc) {
    tabBar.replaceChildren();
    const tabs = [{ id: 'dialog', label: 'Dialog' }];
    if (npc.questIds.length > 0) tabs.push({ id: 'quests', label: 'Quests (' + npc.questIds.length + ')' });
    if (npc.canTrade) tabs.push({ id: 'shop', label: 'Handel' });
    if (!tabs.some((t) => t.id === activeTab)) activeTab = 'dialog';

    for (const tab of tabs) {
      const btn = el('button', 'n6-tab-btn', tab.label);
      btn.type = 'button';
      btn.setAttribute('role', 'tab');
      btn.setAttribute('aria-selected', String(activeTab === tab.id));
      btn.addEventListener('click', () => {
        activeTab = tab.id;
        setFeedback('');
        render();
      });
      tabBar.appendChild(btn);
    }
  }

  function renderDialogTab(npc, rpgState) {
    const node = getNpcDialogNode(npc.id, currentNodeId, rpgState);
    if (!node) return;
    const quoteBox = el('div', 'n6-quote-box');
    quoteBox.appendChild(el('p', 'n6-quote-text', node.text));
    bodyEl.appendChild(quoteBox);

    const choicesWrap = el('div', 'n6-choices');
    for (const choice of node.choices) {
      const btn = el('button', 'n6-choice-btn', choice.label);
      btn.type = 'button';
      btn.addEventListener('click', () => {
        currentNodeId = choice.next;
        render();
      });
      choicesWrap.appendChild(btn);
    }

    if (npc.questIds.length > 0) {
      const qBtn = el('button', 'n6-choice-btn n6-choice-accent', 'Auftraege & Quests ansehen');
      qBtn.type = 'button';
      qBtn.addEventListener('click', () => {
        activeTab = 'quests';
        render();
      });
      choicesWrap.appendChild(qBtn);
    }
    if (npc.canTrade) {
      const sBtn = el('button', 'n6-choice-btn n6-choice-accent', 'Waren & Schmiede oeffnen');
      sBtn.type = 'button';
      sBtn.addEventListener('click', () => {
        activeTab = 'shop';
        render();
      });
      choicesWrap.appendChild(sBtn);
    }
    bodyEl.appendChild(choicesWrap);
  }

  function renderQuestsTab(npc, rpgState) {
    const quests = getNpcQuestsSummary(npc.id, rpgState);
    if (!quests.length) {
      bodyEl.appendChild(el('p', 'n6-empty', 'Dieser Charakter bietet aktuell keine Quests an.'));
      return;
    }
    for (const q of quests) {
      const card = el('div', 'n6-card');
      const top = el('div', 'n6-card-row');
      top.append(
        el('strong', 'n6-card-title', q.title),
        el('span', 'n6-status-chip status-' + q.status,
          q.status === 'turnin' ? 'Bereit zur Abgabe'
            : q.status === 'available' ? 'Verfuegbar'
              : q.status === 'active' ? 'Aktiv'
                : 'Abgeschlossen')
      );
      card.appendChild(top);
      card.appendChild(el('p', 'n6-card-desc', q.description));

      const objList = el('ul', 'n6-obj-list');
      for (const obj of q.objectives) {
        objList.appendChild(el('li', 'n6-obj-item', obj.label + ': ' + obj.current + '/' + obj.target));
      }
      card.appendChild(objList);

      const foot = el('div', 'n6-card-row');
      foot.appendChild(el('span', 'n6-reward-text', 'Belohnung: +' + q.rewardXp + ' XP, +' + q.rewardGold + ' Gold'));
      if (q.status === 'available') {
        const btn = el('button', 'n6-btn n6-btn-primary', 'Annehmen');
        btn.type = 'button';
        btn.addEventListener('click', () => {
          const res = onAcceptQuest?.(npc.id, q.id);
          setFeedback(res?.message || res?.error || '', !res?.ok);
          render();
        });
        foot.appendChild(btn);
      } else if (q.status === 'turnin') {
        const btn = el('button', 'n6-btn n6-btn-primary', 'Abschliessen');
        btn.type = 'button';
        btn.addEventListener('click', () => {
          const res = onCompleteQuest?.(npc.id, q.id);
          setFeedback(res?.message || res?.error || '', !res?.ok);
          render();
        });
        foot.appendChild(btn);
      }
      card.appendChild(foot);
      bodyEl.appendChild(card);
    }
  }

  function renderShopTab(npc, rpgState) {
    if (npc.canRepair) {
      const repairBox = el('div', 'n6-card n6-repair-card');
      const row = el('div', 'n6-card-row');
      const repairCost = getRepairCost(rpgState);
      row.appendChild(el('span', 'n6-card-title', 'Schmiede-Reparatur & Schaerfen'));
      const repBtn = el('button', 'n6-btn n6-btn-primary', repairCost > 0 ? 'Reparieren (' + repairCost + ' Gold)' : 'Nichts ausgeruestet');
      repBtn.type = 'button';
      repBtn.disabled = repairCost <= 0 || (rpgState?.gold || 0) < repairCost;
      repBtn.addEventListener('click', () => {
        const res = onRepairEquipment?.(npc.id);
        setFeedback(res?.message || res?.error || '', !res?.ok);
        render();
      });
      row.appendChild(repBtn);
      repairBox.appendChild(row);
      bodyEl.appendChild(repairBox);
    }

    const buySection = el('div', 'n6-shop-section');
    buySection.appendChild(el('h3', 'n6-sub-title', 'Kaufen'));
    const buyGrid = el('div', 'n6-shop-grid');
    for (const item of getNpcShopCatalog(npc.id)) {
      const card = el('div', 'n6-card');
      const top = el('div', 'n6-card-row');
      top.append(
        el('strong', 'n6-card-title n3-rarity-' + item.rarity, item.name),
        el('span', 'n6-price', item.buyPrice + ' Gold')
      );
      card.appendChild(top);
      card.appendChild(el('p', 'n6-card-desc', item.description));
      const buyBtn = el('button', 'n6-btn n6-btn-primary', 'Kaufen');
      buyBtn.type = 'button';
      buyBtn.disabled = (rpgState?.gold || 0) < item.buyPrice;
      buyBtn.addEventListener('click', () => {
        const res = onBuyItem?.(npc.id, item.id, 1);
        setFeedback(res?.message || res?.error || '', !res?.ok);
        render();
      });
      card.appendChild(buyBtn);
      buyGrid.appendChild(card);
    }
    buySection.appendChild(buyGrid);
    bodyEl.appendChild(buySection);

    const sellSection = el('div', 'n6-shop-section');
    sellSection.appendChild(el('h3', 'n6-sub-title', 'Aus Inventar verkaufen'));
    const inv = rpgState?.inventory || [];
    if (!inv.length) {
      sellSection.appendChild(el('p', 'n6-empty', 'Dein Inventar ist leer.'));
    } else {
      const sellGrid = el('div', 'n6-shop-grid');
      for (const slot of inv) {
        const def = kRpgItemCatalog[slot.itemId];
        if (!def) continue;
        const sellPrice = getItemSellPrice(slot.itemId);
        const card = el('div', 'n6-card');
        const top = el('div', 'n6-card-row');
        top.append(
          el('strong', 'n6-card-title n3-rarity-' + def.rarity, def.name + (slot.quantity > 1 ? ' x' + slot.quantity : '')),
          el('span', 'n6-price', '+' + sellPrice + ' Gold')
        );
        card.appendChild(top);
        const sellBtn = el('button', 'n6-btn', '1x Verkaufen');
        sellBtn.type = 'button';
        sellBtn.addEventListener('click', () => {
          const res = onSellItem?.(npc.id, slot.itemId, 1);
          setFeedback(res?.message || res?.error || '', !res?.ok);
          render();
        });
        card.appendChild(sellBtn);
        sellGrid.appendChild(card);
      }
      sellSection.appendChild(sellGrid);
    }
    bodyEl.appendChild(sellSection);
  }

  function render() {
    if (!activeNpcId) return;
    const npc = getNpcById(activeNpcId);
    if (!npc) {
      close();
      return;
    }
    const rpgState = getRpgState?.() || { gold: 0, inventory: [], quests: { active: {}, completed: [] } };
    titleEl.textContent = npc.name;
    roleBadge.textContent = kNpcRoles[npc.role] || npc.role;
    goldEl.textContent = (rpgState.gold || 0) + ' Gold';
    renderTabs(npc);
    bodyEl.replaceChildren();
    if (activeTab === 'quests') renderQuestsTab(npc, rpgState);
    else if (activeTab === 'shop') renderShopTab(npc, rpgState);
    else renderDialogTab(npc, rpgState);
  }

  function open(npcId, initialTab = 'dialog') {
    const npc = getNpcById(npcId);
    if (!npc) return false;
    activeNpcId = npc.id;
    currentNodeId = 'root';
    activeTab = initialTab;
    setFeedback('');
    backdrop.hidden = false;
    promptEl.hidden = true;
    render();
    closeBtn.focus();
    return true;
  }

  function close() {
    if (!activeNpcId) return;
    activeNpcId = null;
    backdrop.hidden = true;
    setFeedback('');
    onClose?.();
  }

  function updateProximity(nearbyMatch) {
    if (activeNpcId) {
      promptEl.hidden = true;
      return;
    }
    if (!nearbyMatch || !nearbyMatch.npc) {
      if (lastPromptNpcId !== null) {
        promptEl.hidden = true;
        lastPromptNpcId = null;
      }
      return;
    }
    if (lastPromptNpcId !== nearbyMatch.npc.id) {
      lastPromptNpcId = nearbyMatch.npc.id;
      const roleLabel = kNpcRoles[nearbyMatch.npc.role] || nearbyMatch.npc.role;
      promptText.textContent = nearbyMatch.npc.name + ' (' + roleLabel + ')';
      promptEl.hidden = false;
    }
  }

  promptBtn.addEventListener('click', () => {
    if (lastPromptNpcId) open(lastPromptNpcId);
  });
  closeBtn.addEventListener('click', close);
  backdrop.addEventListener('click', (event) => {
    if (event.target === backdrop) close();
  });

  return {
    open,
    close,
    isOpen: () => activeNpcId !== null,
    getActiveNpcId: () => activeNpcId,
    updateProximity,
    refresh: () => { if (activeNpcId) render(); }
  };
}
