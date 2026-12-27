import {
  queryGallery,
  stepLightboxIndex,
  resolveAssetUrl,
  formatBytes,
  formatResolution,
} from './gallery-logic.mjs';

const PAGE_SIZE = 72;

const state = {
  allItems: [],
  categories: [],
  filtered: [],
  renderedCount: 0,
  category: 'all',
  format: 'all',
  sort: 'category',
  query: '',
  lightboxIndex: -1,
  zoomed: false,
  lastTrigger: null,
};

const els = {
  statTotal: document.getElementById('stat-total'),
  statCategories: document.getElementById('stat-categories'),
  statShowing: document.getElementById('stat-showing'),
  search: document.getElementById('gallery-search'),
  format: document.getElementById('gallery-format'),
  sort: document.getElementById('gallery-sort'),
  reset: document.getElementById('gallery-reset'),
  emptyReset: document.getElementById('empty-reset'),
  chips: document.getElementById('category-chips'),
  resultsSummary: document.getElementById('results-summary'),
  indexTimestamp: document.getElementById('index-timestamp'),
  grid: document.getElementById('gallery-grid'),
  empty: document.getElementById('gallery-empty'),
  error: document.getElementById('gallery-error'),
  errorMsg: document.getElementById('gallery-error-msg'),
  loadMoreWrap: document.getElementById('load-more-wrap'),
  btnLoadMore: document.getElementById('btn-load-more'),
  btnShowAll: document.getElementById('btn-show-all'),
  lightbox: document.getElementById('lightbox'),
  lbCounter: document.getElementById('lb-counter'),
  lbZoom: document.getElementById('lb-zoom'),
  lbClose: document.getElementById('lb-close'),
  lbViewport: document.getElementById('lb-viewport'),
  lbImg: document.getElementById('lb-img'),
  lbPrev: document.getElementById('lb-prev'),
  lbNext: document.getElementById('lb-next'),
  lbTitle: document.getElementById('lb-title'),
  lbCategory: document.getElementById('lb-category'),
  lbPath: document.getElementById('lb-path'),
  lbResolution: document.getElementById('lb-resolution'),
  lbSize: document.getElementById('lb-size'),
  lbFormat: document.getElementById('lb-format'),
  lbTags: document.getElementById('lb-tags'),
  lbRaw: document.getElementById('lb-raw'),
  lbCopy: document.getElementById('lb-copy'),
};

function clearChildren(node) {
  while (node.firstChild) node.removeChild(node.firstChild);
}

function renderCategoryChips() {
  clearChildren(els.chips);
  const allChip = createChip('all', 'All', state.allItems.length);
  els.chips.appendChild(allChip);
  for (const cat of state.categories) {
    els.chips.appendChild(createChip(cat.id, cat.label, cat.count));
  }
}

function createChip(id, label, count) {
  const btn = document.createElement('button');
  btn.type = 'button';
  btn.className = 'chip';
  btn.dataset.category = id;
  btn.setAttribute('aria-pressed', state.category === id ? 'true' : 'false');

  const labelSpan = document.createElement('span');
  labelSpan.textContent = label;
  const countSpan = document.createElement('span');
  countSpan.className = 'chip-count';
  countSpan.textContent = String(count);

  btn.appendChild(labelSpan);
  btn.appendChild(countSpan);
  btn.addEventListener('click', () => {
    state.category = id;
    updateChipPressedState();
    applyFilters();
  });
  return btn;
}

function updateChipPressedState() {
  for (const chip of els.chips.querySelectorAll('.chip')) {
    chip.setAttribute('aria-pressed', chip.dataset.category === state.category ? 'true' : 'false');
  }
}

function createCard(item, index) {
  const card = document.createElement('button');
  card.type = 'button';
  card.className = 'gallery-card';
  card.setAttribute('aria-label', `Open ${item.title} (${item.category})`);

  const media = document.createElement('div');
  media.className = 'card-media';

  const img = document.createElement('img');
  img.src = resolveAssetUrl(item.path, '../');
  img.alt = item.title;
  img.loading = 'lazy';
  img.decoding = 'async';
  img.addEventListener('error', () => {
    img.remove();
    media.classList.add('is-broken');
  });

  const extBadge = document.createElement('span');
  extBadge.className = 'card-ext';
  extBadge.textContent = String(item.ext ?? '').toUpperCase();

  media.appendChild(img);
  media.appendChild(extBadge);

  const body = document.createElement('div');
  body.className = 'card-body';

  const title = document.createElement('h3');
  title.className = 'card-title';
  title.textContent = item.title;

  const meta = document.createElement('div');
  meta.className = 'card-meta';

  const catPill = document.createElement('span');
  catPill.className = 'cat-pill';
  catPill.textContent = item.category;

  const sizeBadge = document.createElement('span');
  sizeBadge.className = 'size-badge';
  const resText = item.width && item.height ? `${item.width}x${item.height} · ` : '';
  sizeBadge.textContent = `${resText}${formatBytes(item.bytes)}`;

  meta.appendChild(catPill);
  meta.appendChild(sizeBadge);
  body.appendChild(title);
  body.appendChild(meta);
  card.appendChild(media);
  card.appendChild(body);

  card.addEventListener('click', () => openLightbox(index, card));
  return card;
}

function renderNextBatch(batchSize = PAGE_SIZE) {
  const start = state.renderedCount;
  const end = Math.min(state.filtered.length, start + batchSize);
  const frag = document.createDocumentFragment();
  for (let i = start; i < end; i++) {
    frag.appendChild(createCard(state.filtered[i], i));
  }
  els.grid.appendChild(frag);
  state.renderedCount = end;

  const remaining = state.filtered.length - state.renderedCount;
  if (remaining > 0) {
    els.loadMoreWrap.hidden = false;
    els.btnLoadMore.textContent = `Load more (${Math.min(PAGE_SIZE, remaining)} of ${remaining} remaining)`;
  } else {
    els.loadMoreWrap.hidden = true;
  }
}

function applyFilters() {
  state.filtered = queryGallery(state.allItems, {
    category: state.category,
    format: state.format,
    query: state.query,
    sort: state.sort,
  });

  state.renderedCount = 0;
  clearChildren(els.grid);

  els.statShowing.textContent = String(state.filtered.length);
  if (state.filtered.length === 0) {
    els.empty.hidden = false;
    els.loadMoreWrap.hidden = true;
    els.resultsSummary.textContent = '0 matching images.';
  } else {
    els.empty.hidden = true;
    els.resultsSummary.textContent = `Showing ${state.filtered.length} of ${state.allItems.length} indexed images.`;
    renderNextBatch(PAGE_SIZE);
  }
}

function resetFilters() {
  state.category = 'all';
  state.format = 'all';
  state.sort = 'category';
  state.query = '';
  els.search.value = '';
  els.format.value = 'all';
  els.sort.value = 'category';
  updateChipPressedState();
  applyFilters();
}

function setZoom(zoomed) {
  state.zoomed = Boolean(zoomed);
  els.lbViewport.classList.toggle('is-zoomed', state.zoomed);
  els.lbZoom.setAttribute('aria-pressed', state.zoomed ? 'true' : 'false');
  els.lbZoom.textContent = state.zoomed ? 'Fit to Screen' : 'Zoom 1:1';
}

function renderLightboxItem() {
  const item = state.filtered[state.lightboxIndex];
  if (!item) return;

  const url = resolveAssetUrl(item.path, '../');
  els.lbCounter.textContent = `${state.lightboxIndex + 1} / ${state.filtered.length}`;
  els.lbImg.src = url;
  els.lbImg.alt = item.title;
  els.lbTitle.textContent = item.title;
  els.lbCategory.textContent = item.category;
  els.lbPath.textContent = item.path;
  els.lbResolution.textContent = formatResolution(item.width, item.height);
  els.lbSize.textContent = formatBytes(item.bytes);
  els.lbFormat.textContent = String(item.ext ?? '').toUpperCase();
  els.lbRaw.href = url;
  els.lbCopy.textContent = 'Copy Path';

  clearChildren(els.lbTags);
  const tags = Array.isArray(item.tags) ? item.tags.slice(0, 14) : [];
  for (const tag of tags) {
    const span = document.createElement('span');
    span.className = 'tag-item';
    span.textContent = tag;
    els.lbTags.appendChild(span);
  }

  const single = state.filtered.length <= 1;
  els.lbPrev.hidden = single;
  els.lbNext.hidden = single;
}

function openLightbox(index, triggerEl) {
  if (index < 0 || index >= state.filtered.length) return;
  state.lightboxIndex = index;
  state.lastTrigger = triggerEl ?? document.activeElement;
  setZoom(false);
  renderLightboxItem();
  els.lightbox.hidden = false;
  document.body.style.overflow = 'hidden';
  els.lbClose.focus();
}

function closeLightbox() {
  if (els.lightbox.hidden) return;
  els.lightbox.hidden = true;
  state.lightboxIndex = -1;
  document.body.style.overflow = '';
  if (state.lastTrigger && typeof state.lastTrigger.focus === 'function') {
    state.lastTrigger.focus();
  }
}

function stepLightbox(delta) {
  if (els.lightbox.hidden || state.filtered.length === 0) return;
  state.lightboxIndex = stepLightboxIndex(state.lightboxIndex, delta, state.filtered.length);
  setZoom(false);
  renderLightboxItem();
}

function bindEvents() {
  els.search.addEventListener('input', (e) => {
    state.query = e.target.value;
    applyFilters();
  });
  els.format.addEventListener('change', (e) => {
    state.format = e.target.value;
    applyFilters();
  });
  els.sort.addEventListener('change', (e) => {
    state.sort = e.target.value;
    applyFilters();
  });
  els.reset.addEventListener('click', resetFilters);
  els.emptyReset.addEventListener('click', resetFilters);
  els.btnLoadMore.addEventListener('click', () => renderNextBatch(PAGE_SIZE));
  els.btnShowAll.addEventListener('click', () => renderNextBatch(state.filtered.length));

  els.lbClose.addEventListener('click', closeLightbox);
  els.lbPrev.addEventListener('click', () => stepLightbox(-1));
  els.lbNext.addEventListener('click', () => stepLightbox(1));
  els.lbZoom.addEventListener('click', () => setZoom(!state.zoomed));
  els.lbImg.addEventListener('click', () => setZoom(!state.zoomed));

  els.lbCopy.addEventListener('click', async () => {
    const item = state.filtered[state.lightboxIndex];
    if (!item) return;
    try {
      if (navigator.clipboard && typeof navigator.clipboard.writeText === 'function') {
        await navigator.clipboard.writeText(item.path);
        els.lbCopy.textContent = 'Path Copied';
      } else {
        els.lbCopy.textContent = item.path;
      }
    } catch {
      els.lbCopy.textContent = 'Copy Failed';
    }
  });

  els.lightbox.addEventListener('click', (e) => {
    if (e.target === els.lightbox) closeLightbox();
  });

  document.addEventListener('keydown', (e) => {
    if (els.lightbox.hidden) return;
    if (e.key === 'Escape') {
      e.preventDefault();
      closeLightbox();
    } else if (e.key === 'ArrowLeft') {
      e.preventDefault();
      stepLightbox(-1);
    } else if (e.key === 'ArrowRight') {
      e.preventDefault();
      stepLightbox(1);
    } else if (e.key === 'Home') {
      e.preventDefault();
      state.lightboxIndex = 0;
      setZoom(false);
      renderLightboxItem();
    } else if (e.key === 'End') {
      e.preventDefault();
      state.lightboxIndex = Math.max(0, state.filtered.length - 1);
      setZoom(false);
      renderLightboxItem();
    }
  });
}

async function init() {
  bindEvents();
  try {
    const res = await fetch('../data/gallery-index.json', { cache: 'no-cache' });
    if (!res.ok) throw new Error(`HTTP ${res.status}`);
    const data = await res.json();
    if (!data || !Array.isArray(data.items)) {
      throw new Error('Malformed gallery index payload');
    }
    state.allItems = data.items;
    state.categories = Array.isArray(data.categories) ? data.categories : [];
    els.statTotal.textContent = String(data.totalCount ?? data.items.length);
    els.statCategories.textContent = String(state.categories.length);
    if (data.generatedAt) {
      els.indexTimestamp.textContent = `Index: ${data.generatedAt.slice(0, 10)}`;
    }
    renderCategoryChips();
    applyFilters();
  } catch (err) {
    els.error.hidden = false;
    els.resultsSummary.textContent = 'Failed to load gallery index.';
    els.errorMsg.textContent = `Could not load ../data/gallery-index.json (${err?.message ?? 'unknown error'}).`;
  }
}

init();
