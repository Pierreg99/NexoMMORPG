// Pure DOM-free gallery filtering, sorting, navigation and formatting helpers.

export function normalizeQuery(query) {
  return String(query ?? '').trim().toLowerCase();
}

export function matchesQuery(item, normalizedQuery) {
  if (!normalizedQuery) return true;
  const terms = normalizedQuery.split(/\s+/).filter(Boolean);
  if (terms.length === 0) return true;
  const haystack = [
    item.title ?? '',
    item.path ?? '',
    item.folder ?? '',
    item.category ?? '',
    item.ext ?? '',
    ...(Array.isArray(item.tags) ? item.tags : []),
  ].join(' ').toLowerCase();
  return terms.every((term) => haystack.includes(term));
}

export function filterGalleryItems(items, options = {}) {
  const { category = 'all', format = 'all', query = '' } = options;
  const normCategory = String(category ?? 'all').toLowerCase();
  const normFormat = String(format ?? 'all').toLowerCase();
  const normQuery = normalizeQuery(query);

  return (Array.isArray(items) ? items : []).filter((item) => {
    if (normCategory !== 'all') {
      const catId = String(item.categoryId ?? '').toLowerCase();
      const catLabel = String(item.category ?? '').toLowerCase();
      if (catId !== normCategory && catLabel !== normCategory) return false;
    }
    if (normFormat !== 'all') {
      if (String(item.ext ?? '').toLowerCase() !== normFormat) return false;
    }
    return matchesQuery(item, normQuery);
  });
}

export function sortGalleryItems(items, sortBy = 'category') {
  const copy = [...(Array.isArray(items) ? items : [])];
  if (sortBy === 'name') {
    copy.sort((a, b) => (a.title ?? '').localeCompare(b.title ?? '', 'en') || (a.path ?? '').localeCompare(b.path ?? '', 'en'));
  } else if (sortBy === 'largest') {
    copy.sort((a, b) => (b.bytes ?? 0) - (a.bytes ?? 0) || (a.path ?? '').localeCompare(b.path ?? '', 'en'));
  } else if (sortBy === 'resolution') {
    const area = (x) => (Number(x.width) > 0 && Number(x.height) > 0 ? Number(x.width) * Number(x.height) : -1);
    copy.sort((a, b) => area(b) - area(a) || (b.bytes ?? 0) - (a.bytes ?? 0) || (a.path ?? '').localeCompare(b.path ?? '', 'en'));
  } else {
    // 'category' preserves index order (already sorted by category then path)
    copy.sort((a, b) => (a.category ?? '').localeCompare(b.category ?? '', 'en') || (a.path ?? '').localeCompare(b.path ?? '', 'en'));
  }
  return copy;
}

export function queryGallery(items, options = {}) {
  const filtered = filterGalleryItems(items, options);
  return sortGalleryItems(filtered, options.sort ?? 'category');
}

export function stepLightboxIndex(currentIndex, delta, total) {
  if (!Number.isInteger(total) || total <= 0) return -1;
  const safeCurrent = Number.isInteger(currentIndex) && currentIndex >= 0 && currentIndex < total ? currentIndex : 0;
  return ((safeCurrent + delta) % total + total) % total;
}

export function resolveAssetUrl(repoRelativePath, basePrefix = '../') {
  const clean = String(repoRelativePath ?? '').replace(/^\/+/, '');
  const encoded = clean.split('/').map((seg) => encodeURIComponent(seg)).join('/');
  return `${basePrefix}${encoded}`;
}

export function formatBytes(bytes) {
  const n = Number(bytes);
  if (!Number.isFinite(n) || n < 0) return '0 B';
  if (n < 1024) return `${n} B`;
  if (n < 1024 * 1024) return `${(n / 1024).toFixed(1)} KB`;
  return `${(n / (1024 * 1024)).toFixed(2)} MB`;
}

export function formatResolution(width, height) {
  if (Number.isFinite(width) && Number.isFinite(height) && width > 0 && height > 0) {
    return `${width} x ${height}`;
  }
  return 'Vector / Unknown';
}
