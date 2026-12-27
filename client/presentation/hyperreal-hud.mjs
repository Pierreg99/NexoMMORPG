/**
 * NexoMMORPG Hyperrealism Graphics Studio HUD (G key / toggle button).
 * Uses safe DOM APIs only (createElement / textContent, no raw HTML string injection, no emojis).
 */

import {
  COLOR_GRADE_PRESETS,
  HYPERREAL_QUALITY_TIERS,
  QUALITY_TIER_ORDER,
  createDefaultHyperrealismSettings,
  validateHyperrealismSettings
} from '../logic/hyperrealism.mjs';

function el(tag, className, text) {
  const node = document.createElement(tag);
  if (className) node.className = className;
  if (text !== undefined) node.textContent = String(text);
  return node;
}

export function createHyperrealHud({
  getSettings,
  onChange,
  getStats = () => ({})
} = {}) {
  let open = false;

  const toggleBtn = el('button', 'hyperreal-toggle-btn', 'Grafikstudio [G]');
  toggleBtn.type = 'button';
  toggleBtn.setAttribute('aria-expanded', 'false');
  toggleBtn.setAttribute('aria-controls', 'hyperrealStudioDrawer');

  const drawer = el('aside', 'hyperreal-drawer');
  drawer.id = 'hyperrealStudioDrawer';
  drawer.setAttribute('aria-label', 'Hyperrealism Grafikstudio');
  drawer.hidden = true;

  const header = el('div', 'hyperreal-header');
  const titleWrap = el('div', 'hyperreal-title-wrap');
  titleWrap.append(
    el('strong', 'hyperreal-title', 'HYPERREAL STUDIO'),
    el('span', 'hyperreal-subtitle', 'PBR · PMREM IBL · RAYLEIGH/MIE · GERSTNER')
  );
  const closeBtn = el('button', 'hyperreal-close', 'Schliessen');
  closeBtn.type = 'button';
  header.append(titleWrap, closeBtn);
  drawer.append(header);

  // Live Render Stats Strip
  const statsGrid = el('div', 'hyperreal-stats');
  const statNodes = {};
  for (const [key, label] of [
    ['tier', 'Tier'],
    ['shadow', 'Shadows'],
    ['ibl', 'IBL'],
    ['exposure', 'Exposure'],
    ['weather', 'Wetter'],
    ['grade', 'Grade']
  ]) {
    const cell = el('div', 'hyperreal-stat-cell');
    const lbl = el('span', 'hyperreal-stat-label', label);
    const val = el('strong', 'hyperreal-stat-value', '--');
    cell.append(lbl, val);
    statsGrid.append(cell);
    statNodes[key] = val;
  }
  drawer.append(statsGrid);

  const body = el('div', 'hyperreal-body');

  // Quality tier selector
  const qualityRow = el('label', 'hyperreal-field');
  qualityRow.append(el('span', 'hyperreal-label', 'Grafikstufe'));
  const qualitySelect = document.createElement('select');
  qualitySelect.className = 'hyperreal-select';
  for (const id of QUALITY_TIER_ORDER) {
    const opt = document.createElement('option');
    opt.value = id;
    opt.textContent = HYPERREAL_QUALITY_TIERS[id].label;
    qualitySelect.append(opt);
  }
  qualityRow.append(qualitySelect);
  body.append(qualityRow);

  // Color Grade preset selector
  const gradeRow = el('label', 'hyperreal-field');
  gradeRow.append(el('span', 'hyperreal-label', 'Color Grade'));
  const gradeSelect = document.createElement('select');
  gradeSelect.className = 'hyperreal-select';
  for (const preset of Object.values(COLOR_GRADE_PRESETS)) {
    const opt = document.createElement('option');
    opt.value = preset.id;
    opt.textContent = preset.label;
    gradeSelect.append(opt);
  }
  gradeRow.append(gradeSelect);
  body.append(gradeRow);

  // Helper for range sliders
  function makeSlider(labelText, min, max, step) {
    const wrap = el('label', 'hyperreal-slider-field');
    const top = el('div', 'hyperreal-slider-top');
    const lbl = el('span', 'hyperreal-label', labelText);
    const readout = el('span', 'hyperreal-readout', '0.00');
    top.append(lbl, readout);
    const input = document.createElement('input');
    input.type = 'range';
    input.className = 'hyperreal-range';
    input.min = String(min);
    input.max = String(max);
    input.step = String(step);
    wrap.append(top, input);
    body.append(wrap);
    return { input, readout };
  }

  const exposureSlider = makeSlider('Belichtung (Exposure)', 0.6, 1.65, 0.02);
  const bloomSlider = makeSlider('HDR Bloom', 0, 0.6, 0.01);
  const godRaysSlider = makeSlider('Volumetrische God-Rays', 0, 1.1, 0.02);

  // Helper for checkboxes
  function makeToggle(labelText) {
    const wrap = el('label', 'hyperreal-check');
    const input = document.createElement('input');
    input.type = 'checkbox';
    const span = el('span', null, labelText);
    wrap.append(input, span);
    body.append(wrap);
    return input;
  }

  const autoExposureToggle = makeToggle('Auto-Exposure (Retina-Adaption)');
  const cloudsToggle = makeToggle('Volumetrische Wolken');
  const waterToggle = makeToggle('Gerstner Hyperreal-Wasser');
  const iblToggle = makeToggle('Prozedurales PMREM IBL');

  const actions = el('div', 'hyperreal-actions');
  const ultraBtn = el('button', 'hyperreal-btn hyperreal-btn-primary', 'Hyperreal Ultra');
  ultraBtn.type = 'button';
  const resetBtn = el('button', 'hyperreal-btn', 'Standardwerte');
  resetBtn.type = 'button';
  actions.append(ultraBtn, resetBtn);
  body.append(actions);

  drawer.append(body);
  document.body.append(toggleBtn, drawer);

  function emitPatch(patch) {
    const current = validateHyperrealismSettings(getSettings ? getSettings() : {});
    const next = validateHyperrealismSettings({ ...current, ...patch }, patch.quality || current.quality);
    onChange?.(next);
    syncControls(next);
  }

  function syncControls(settings) {
    const s = validateHyperrealismSettings(settings || (getSettings ? getSettings() : {}));
    qualitySelect.value = s.quality;
    gradeSelect.value = s.colorGrade;
    exposureSlider.input.value = String(s.exposure);
    exposureSlider.readout.textContent = s.exposure.toFixed(2);
    bloomSlider.input.value = String(s.bloomStrength);
    bloomSlider.readout.textContent = s.bloomStrength.toFixed(2);
    godRaysSlider.input.value = String(s.godRaysIntensity);
    godRaysSlider.readout.textContent = s.godRaysIntensity.toFixed(2);
    autoExposureToggle.checked = s.autoExposure;
    cloudsToggle.checked = s.cloudsEnabled;
    waterToggle.checked = s.waterEnabled;
    iblToggle.checked = s.iblEnabled;
  }

  function updateStats() {
    const stats = getStats ? getStats() : {};
    const s = validateHyperrealismSettings(getSettings ? getSettings() : {});
    const tier = HYPERREAL_QUALITY_TIERS[s.quality];
    const grade = COLOR_GRADE_PRESETS[s.colorGrade];
    statNodes.tier.textContent = tier ? tier.label : s.quality;
    statNodes.shadow.textContent = stats.shadowMapSize ? stats.shadowMapSize + 'px' : (tier.shadowMapSize + 'px');
    statNodes.ibl.textContent = s.iblEnabled && tier.iblResolution > 0 ? ('PMREM ' + tier.iblResolution) : 'Aus';
    statNodes.exposure.textContent = Number.isFinite(stats.exposure) ? stats.exposure.toFixed(2) : s.exposure.toFixed(2);
    statNodes.weather.textContent = stats.weather || 'clear';
    statNodes.grade.textContent = grade ? grade.label : s.colorGrade;
  }

  function setOpen(nextOpen) {
    open = Boolean(nextOpen);
    drawer.hidden = !open;
    toggleBtn.setAttribute('aria-expanded', open ? 'true' : 'false');
    if (open) {
      syncControls();
      updateStats();
    }
  }

  toggleBtn.addEventListener('click', () => setOpen(!open));
  closeBtn.addEventListener('click', () => setOpen(false));

  qualitySelect.addEventListener('change', () => {
    const nextDefaults = createDefaultHyperrealismSettings(qualitySelect.value);
    const current = validateHyperrealismSettings(getSettings ? getSettings() : {});
    emitPatch({ ...nextDefaults, colorGrade: current.colorGrade });
  });
  gradeSelect.addEventListener('change', () => emitPatch({ colorGrade: gradeSelect.value }));
  exposureSlider.input.addEventListener('input', () => {
    const v = Number(exposureSlider.input.value);
    exposureSlider.readout.textContent = v.toFixed(2);
    emitPatch({ exposure: v, autoExposure: false });
  });
  bloomSlider.input.addEventListener('input', () => {
    const v = Number(bloomSlider.input.value);
    bloomSlider.readout.textContent = v.toFixed(2);
    emitPatch({ bloomStrength: v });
  });
  godRaysSlider.input.addEventListener('input', () => {
    const v = Number(godRaysSlider.input.value);
    godRaysSlider.readout.textContent = v.toFixed(2);
    emitPatch({ godRaysIntensity: v });
  });
  autoExposureToggle.addEventListener('change', () => emitPatch({ autoExposure: autoExposureToggle.checked }));
  cloudsToggle.addEventListener('change', () => emitPatch({ cloudsEnabled: cloudsToggle.checked }));
  waterToggle.addEventListener('change', () => emitPatch({ waterEnabled: waterToggle.checked }));
  iblToggle.addEventListener('change', () => emitPatch({ iblEnabled: iblToggle.checked }));

  ultraBtn.addEventListener('click', () => {
    const ultra = createDefaultHyperrealismSettings('hyperreal');
    onChange?.(ultra);
    syncControls(ultra);
    updateStats();
  });
  resetBtn.addEventListener('click', () => {
    const current = validateHyperrealismSettings(getSettings ? getSettings() : {});
    const reset = createDefaultHyperrealismSettings(current.quality);
    onChange?.(reset);
    syncControls(reset);
    updateStats();
  });

  function onKeyDown(e) {
    if (['SELECT', 'INPUT', 'TEXTAREA'].includes(document.activeElement?.tagName) || document.activeElement?.isContentEditable) return;
    if (e.code === 'KeyG' && !e.ctrlKey && !e.metaKey && !e.altKey) {
      e.preventDefault();
      setOpen(!open);
    } else if (e.code === 'Escape' && open) {
      setOpen(false);
    }
  }
  document.addEventListener('keydown', onKeyDown);

  syncControls();
  updateStats();

  return {
    setOpen,
    isOpen: () => open,
    syncControls,
    updateStats,
    dispose() {
      document.removeEventListener('keydown', onKeyDown);
      toggleBtn.remove();
      drawer.remove();
    }
  };
}
