// Pure Node.js gallery indexer. Zero external dependencies.
import { readdirSync, readFileSync, statSync, writeFileSync, mkdirSync } from 'node:fs';
import { dirname, extname, relative, resolve, basename } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = fileURLToPath(new URL('../', import.meta.url));
const OUTPUT_PATH = resolve(ROOT, 'data/gallery-index.json');

const IMAGE_EXTENSIONS = new Set(['.png', '.jpg', '.jpeg', '.webp', '.svg']);

const SKIP_DIRS = new Set([
  '.git',
  'node_modules',
  'dist',
  'build',
  '.cache',
  '.next',
  '.godot',
  'Library',
  'Intermediate',
  'Saved',
  'Binaries',
  'DerivedDataCache',
  'Temp',
  'obj',
]);

const CATEGORIES = [
  { id: 'avatars-skins', label: 'Avatars & Skins' },
  { id: 'concept-art', label: 'Concept Art' },
  { id: '3d-previews', label: '3D Previews & Renders' },
  { id: 'world-maps', label: 'World & Biomes' },
  { id: 'qa-screenshots', label: 'Gameplay & QA Captures' },
  { id: 'textures-materials', label: 'Textures & Materials' },
  { id: 'ui-branding', label: 'UI & Branding' },
  { id: 'other', label: 'Other' },
];

const CATEGORY_ORDER = new Map(CATEGORIES.map((c, idx) => [c.id, idx]));
const CATEGORY_LABEL = new Map(CATEGORIES.map((c) => [c.id, c.label]));

export function classifyCategory(relPath) {
  const p = relPath.toLowerCase();
  if (p.startsWith('assets/characters/')) return 'avatars-skins';
  if (p.startsWith('assets/models/concepts/')) return 'concept-art';
  if (p.startsWith('assets/models/previews/')) return '3d-previews';
  if (p.startsWith('assets/previews/world/') || p.startsWith('assets/world/')) return 'world-maps';
  if (p.startsWith('assets/textures/')) return 'textures-materials';
  if (p.startsWith('docs/qa/')) return 'qa-screenshots';
  if (p.startsWith('godot/branding/') || p.includes('/icon.') || p.includes('/branding/') || p.startsWith('client/')) {
    return 'ui-branding';
  }
  return 'other';
}

function normalizeExt(ext) {
  const lower = ext.toLowerCase().replace(/^./, '');
  return lower === 'jpeg' ? 'jpg' : lower;
}

function humanizeSegment(str) {
  return str
    .replace(/.[^.]+$/, '')
    .replace(/[-_]+/g, ' ')
    .replace(/s+/g, ' ')
    .trim()
    .replace(/([a-z0-9])/g, (m) => m.toUpperCase());
}

export function buildTitle(relPath) {
  const parts = relPath.split('/');
  const fileBase = humanizeSegment(parts[parts.length - 1]);
  const genericNames = new Set(['After', 'Before', 'Android', 'Desktop', 'Preview', 'Icon', 'Background', 'Foreground', 'Monochrome']);
  if (parts.length >= 2 && (genericNames.has(fileBase) || fileBase.length <= 4)) {
    const parent = humanizeSegment(parts[parts.length - 2]);
    return `${parent} — ${fileBase}`;
  }
  return fileBase;
}

export function extractTags(relPath, categoryLabel) {
  const raw = `${relPath.replace(/.[^.]+$/, '')} ${categoryLabel}`.toLowerCase();
  const tokens = raw.split(/[^a-z0-9]+/).filter((t) => t.length >= 2 && t !== 'assets' && t !== 'docs');
  return [...new Set(tokens)];
}

export function parsePngDimensions(buf) {
  if (buf.length < 24) return null;
  if (
    buf[0] !== 0x89 || buf[1] !== 0x50 || buf[2] !== 0x4e || buf[3] !== 0x47 ||
    buf[4] !== 0x0d || buf[5] !== 0x0a || buf[6] !== 0x1a || buf[7] !== 0x0a
  ) return null;
  const width = buf.readUInt32BE(16);
  const height = buf.readUInt32BE(20);
  return width > 0 && height > 0 ? { width, height } : null;
}

export function parseJpegDimensions(buf) {
  if (buf.length < 4 || buf[0] !== 0xff || buf[1] !== 0xd8) return null;
  let offset = 2;
  while (offset + 4 < buf.length) {
    if (buf[offset] !== 0xff) {
      offset += 1;
      continue;
    }
    while (offset < buf.length && buf[offset] === 0xff) offset += 1;
    if (offset >= buf.length) break;
    const marker = buf[offset];
    offset += 1;
    if (marker === 0xd8 || marker === 0xd9 || (marker >= 0xd0 && marker <= 0xd7) || marker === 0x01) {
      continue;
    }
    if (offset + 2 > buf.length) break;
    const segLen = buf.readUInt16BE(offset);
    if (segLen < 2 || offset + segLen > buf.length) break;
    const isSof =
      (marker >= 0xc0 && marker <= 0xc3) ||
      (marker >= 0xc5 && marker <= 0xc7) ||
      (marker >= 0xc9 && marker <= 0xcb) ||
      (marker >= 0xcd && marker <= 0xcf);
    if (isSof && offset + 9 <= buf.length) {
      const height = buf.readUInt16BE(offset + 3);
      const width = buf.readUInt16BE(offset + 5);
      if (width > 0 && height > 0) return { width, height };
    }
    offset += segLen;
  }
  return null;
}

export function parseWebpDimensions(buf) {
  if (buf.length < 30) return null;
  if (buf.toString('ascii', 0, 4) !== 'RIFF' || buf.toString('ascii', 8, 12) !== 'WEBP') return null;
  const chunk = buf.toString('ascii', 12, 16);
  if (chunk === 'VP8 ' && buf.length >= 30) {
    const width = buf.readUInt16LE(26) & 0x3fff;
    const height = buf.readUInt16LE(28) & 0x3fff;
    return width > 0 && height > 0 ? { width, height } : null;
  }
  if (chunk === 'VP8L' && buf.length >= 25) {
    const b0 = buf[21], b1 = buf[22], b2 = buf[23], b3 = buf[24];
    const width = (b0 | ((b1 & 0x3f) << 8)) + 1;
    const height = (((b1 & 0xc0) >> 6) | (b2 << 2) | ((b3 & 0x0f) << 10)) + 1;
    return width > 0 && height > 0 ? { width, height } : null;
  }
  if (chunk === 'VP8X' && buf.length >= 30) {
    const width = (buf[24] | (buf[25] << 8) | (buf[26] << 16)) + 1;
    const height = (buf[27] | (buf[28] << 8) | (buf[29] << 16)) + 1;
    return width > 0 && height > 0 ? { width, height } : null;
  }
  return null;
}

export function parseSvgDimensions(buf) {
  const head = buf.subarray(0, 4096).toString('utf8');
  const svgTag = head.match(/<svg\b[^>]*>/i);
  if (!svgTag) return null;
  const tag = svgTag[0];
  const viewBox = tag.match(/\bviewBox\s*=\s*["']\s*[-+\d.eE]+[,\s]+[-+\d.eE]+[,\s]+([\d.eE]+)[,\s]+([\d.eE]+)\s*["']/i);
  if (viewBox) {
    const width = Math.round(Number(viewBox[1]));
    const height = Math.round(Number(viewBox[2]));
    if (Number.isFinite(width) && Number.isFinite(height) && width > 0 && height > 0) {
      return { width, height };
    }
  }
  const wMatch = tag.match(/\bwidth\s*=\s*["']\s*([\d.]+)(?:px)?\s*["']/i);
  const hMatch = tag.match(/\bheight\s*=\s*["']\s*([\d.]+)(?:px)?\s*["']/i);
  if (wMatch && hMatch) {
    const width = Math.round(Number(wMatch[1]));
    const height = Math.round(Number(hMatch[1]));
    if (Number.isFinite(width) && Number.isFinite(height) && width > 0 && height > 0) {
      return { width, height };
    }
  }
  return null;
}

export function parseDimensions(buf, ext) {
  if (ext === 'png') return parsePngDimensions(buf);
  if (ext === 'jpg') return parseJpegDimensions(buf);
  if (ext === 'webp') return parseWebpDimensions(buf);
  if (ext === 'svg') return parseSvgDimensions(buf);
  return null;
}

function walkImages(dir, out = []) {
  const entries = readdirSync(dir, { withFileTypes: true });
  for (const entry of entries) {
    if (entry.isSymbolicLink()) continue;
    const full = resolve(dir, entry.name);
    if (entry.isDirectory()) {
      if (SKIP_DIRS.has(entry.name)) continue;
      walkImages(full, out);
    } else if (entry.isFile()) {
      const ext = extname(entry.name).toLowerCase();
      if (IMAGE_EXTENSIONS.has(ext)) {
        out.push(full);
      }
    }
  }
  return out;
}

function toSlug(relPath, seen) {
  const base = relPath
    .toLowerCase()
    .replace(/\.[^.]+$/, '')
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-+|-+$/g, '');
  let id = base || 'image';
  let suffix = 2;
  while (seen.has(id)) {
    id = `${base}-${suffix++}`;
  }
  seen.add(id);
  return id;
}

export function buildGalleryIndex(rootDir = ROOT) {
  const files = walkImages(rootDir);
  const seenIds = new Set();
  const rawItems = [];

  for (const absPath of files) {
    const relPath = relative(rootDir, absPath).split('\\').join('/');
    const stat = statSync(absPath);
    if (stat.size <= 0) continue;
    const ext = normalizeExt(extname(absPath));
    const categoryId = classifyCategory(relPath);
    const category = CATEGORY_LABEL.get(categoryId) ?? 'Other';
    const dir = dirname(relPath).split('\\').join('/');
    const folder = dir === '.' ? '' : dir;
    const buf = readFileSync(absPath);
    const dims = parseDimensions(buf, ext);

    rawItems.push({
      id: '',
      path: relPath,
      title: buildTitle(relPath),
      category,
      categoryId,
      folder,
      ext,
      bytes: stat.size,
      width: dims?.width ?? null,
      height: dims?.height ?? null,
      tags: extractTags(relPath, category),
    });
  }

  rawItems.sort((a, b) => {
    const ca = CATEGORY_ORDER.get(a.categoryId) ?? 99;
    const cb = CATEGORY_ORDER.get(b.categoryId) ?? 99;
    if (ca !== cb) return ca - cb;
    return a.path.localeCompare(b.path, 'en');
  });

  const items = rawItems.map((item) => ({
    ...item,
    id: toSlug(item.path, seenIds),
  }));

  const countByCat = new Map();
  for (const item of items) {
    countByCat.set(item.categoryId, (countByCat.get(item.categoryId) ?? 0) + 1);
  }

  const categories = CATEGORIES
    .filter((c) => (countByCat.get(c.id) ?? 0) > 0)
    .map((c) => ({ id: c.id, label: c.label, count: countByCat.get(c.id) ?? 0 }));

  return {
    generatedAt: new Date().toISOString(),
    totalCount: items.length,
    categories,
    items,
  };
}

const isMain = process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url);
if (isMain) {
  const index = buildGalleryIndex(ROOT);
  mkdirSync(dirname(OUTPUT_PATH), { recursive: true });
  writeFileSync(OUTPUT_PATH, JSON.stringify(index, null, 2) + '\n', 'utf8');
  console.log(`Indexed ${index.totalCount} images across ${index.categories.length} categories -> data/gallery-index.json`);
  for (const cat of index.categories) {
    console.log(`  ${String(cat.count).padStart(4)}  ${cat.label} (${cat.id})`);
  }
}
