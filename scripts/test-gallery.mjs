import { test } from 'node:test';
import assert from 'node:assert/strict';
import { existsSync, readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import {
  filterGalleryItems,
  sortGalleryItems,
  queryGallery,
  stepLightboxIndex,
  resolveAssetUrl,
  formatBytes,
  formatResolution,
} from '../client/gallery-logic.mjs';

const ROOT = fileURLToPath(new URL('../', import.meta.url));
const indexPath = resolve(ROOT, 'data/gallery-index.json');

test('data/gallery-index.json exists and satisfies schema and filesystem integrity', () => {
  assert.ok(existsSync(indexPath), 'data/gallery-index.json must exist');
  const data = JSON.parse(readFileSync(indexPath, 'utf8'));
  assert.equal(typeof data.generatedAt, 'string');
  assert.ok(Number.isInteger(data.totalCount) && data.totalCount >= 400, `expected >= 400 images, got ${data.totalCount}`);
  assert.equal(data.items.length, data.totalCount);
  assert.ok(Array.isArray(data.categories) && data.categories.length > 0);

  const catSum = data.categories.reduce((acc, c) => acc + c.count, 0);
  assert.equal(catSum, data.totalCount, 'category counts must sum to totalCount');

  const seenIds = new Set();
  for (const item of data.items) {
    assert.ok(typeof item.id === 'string' && item.id.length > 0, 'item.id non-empty');
    assert.ok(!seenIds.has(item.id), `duplicate id: ${item.id}`);
    seenIds.add(item.id);

    assert.ok(typeof item.path === 'string' && item.path.length > 0);
    assert.ok(!item.path.startsWith('/') && !item.path.includes('..') && !item.path.includes('\\'), `unsafe path: ${item.path}`);
    assert.ok(existsSync(resolve(ROOT, item.path)), `missing image on disk: ${item.path}`);
    assert.ok(Number.isInteger(item.bytes) && item.bytes > 0, `invalid bytes for ${item.path}`);
    assert.ok(typeof item.title === 'string' && item.title.length > 0);
    assert.ok(typeof item.category === 'string' && item.category.length > 0);
    assert.ok(typeof item.categoryId === 'string' && item.categoryId.length > 0);
    assert.ok(['png', 'jpg', 'webp', 'svg'].includes(item.ext), `unexpected ext: ${item.ext}`);
    if (item.width !== null) assert.ok(Number.isInteger(item.width) && item.width > 0);
    if (item.height !== null) assert.ok(Number.isInteger(item.height) && item.height > 0);
    assert.ok(Array.isArray(item.tags));
  }
});

test('pure gallery-logic filtering, sorting, wrapping and formatting helpers work cleanly', () => {
  const sample = [
    { id: 'a', path: 'assets/models/previews/pyrax.png', title: 'Pyrax', category: '3D Previews & Renders', categoryId: '3d-previews', folder: 'assets/models/previews', ext: 'png', bytes: 2000, width: 800, height: 600, tags: ['pyrax', 'dragon'] },
    { id: 'b', path: 'assets/world/nexo-world-map.svg', title: 'Nexo World Map', category: 'World & Biomes', categoryId: 'world-maps', folder: 'assets/world', ext: 'svg', bytes: 5000, width: 1200, height: 720, tags: ['world', 'map'] },
    { id: 'c', path: 'assets/characters/skins/alpha.svg', title: 'Alpha Skin', category: 'Avatars & Skins', categoryId: 'avatars-skins', folder: 'assets/characters/skins', ext: 'svg', bytes: 1000, width: 512, height: 512, tags: ['alpha', 'skin'] },
  ];

  assert.equal(filterGalleryItems(sample, { category: 'world-maps' }).length, 1);
  assert.equal(filterGalleryItems(sample, { format: 'svg' }).length, 2);
  assert.equal(filterGalleryItems(sample, { query: 'dragon pyrax' }).length, 1);
  assert.equal(filterGalleryItems(sample, { query: 'nonexistent-token' }).length, 0);

  assert.deepEqual(sortGalleryItems(sample, 'name').map((x) => x.id), ['c', 'b', 'a']);
  assert.deepEqual(sortGalleryItems(sample, 'largest').map((x) => x.id), ['b', 'a', 'c']);
  assert.deepEqual(sortGalleryItems(sample, 'resolution').map((x) => x.id), ['b', 'a', 'c']);
  assert.equal(queryGallery(sample, { format: 'svg', sort: 'largest' })[0].id, 'b');

  assert.equal(stepLightboxIndex(0, -1, 3), 2);
  assert.equal(stepLightboxIndex(2, 1, 3), 0);
  assert.equal(stepLightboxIndex(1, 1, 3), 2);
  assert.equal(stepLightboxIndex(0, 1, 0), -1);

  assert.equal(resolveAssetUrl('assets/world/nexo world.svg', '../'), '../assets/world/nexo%20world.svg');
  assert.equal(formatBytes(512), '512 B');
  assert.equal(formatBytes(2048), '2.0 KB');
  assert.equal(formatResolution(1200, 720), '1200 x 720');
  assert.equal(formatResolution(null, null), 'Vector / Unknown');
});

test('HTML entry points and safe DOM usage are wired properly', () => {
  const galleryHtml = readFileSync(resolve(ROOT, 'client/gallery.html'), 'utf8');
  const galleryJs = readFileSync(resolve(ROOT, 'client/gallery.mjs'), 'utf8');
  const indexHtml = readFileSync(resolve(ROOT, 'index.html'), 'utf8');

  assert.match(galleryHtml, /href="\.\/gallery\.css"/);
  assert.match(galleryHtml, /src="\.\/gallery\.mjs"/);
  assert.match(galleryHtml, /role="dialog"/);
  assert.match(galleryHtml, /aria-modal="true"/);
  assert.doesNotMatch(galleryJs, /innerHTML\s*=/, 'gallery.mjs must not assign innerHTML');
  assert.match(indexHtml, /href="client\/gallery\.html"/);
});
