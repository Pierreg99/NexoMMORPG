#!/usr/bin/env node
// Validates the concept-art contract described in docs/CONCEPT_ART_STYLE.md.
//
//   node scripts/check-concept-art.mjs                 # all groups
//   node scripts/check-concept-art.mjs --group <id>    # a single group
//
// Every violation is printed as "FAIL <path>: <reason>". The script exits with
// code 1 when at least one violation was found, 0 otherwise. Warnings (soft
// style rules) are printed after the violation list and never change the exit
// code. Only Node built-ins are used; SVGs are parsed as text.

import { existsSync, readFileSync, readdirSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const scriptDir = path.dirname(fileURLToPath(import.meta.url));
const repoRoot = path.resolve(scriptDir, '..');
const briefDir = path.join(repoRoot, 'data', 'concept-art');
const conceptsDir = path.join(repoRoot, 'assets', 'models', 'concepts');

const PNG_SIGNATURE = '89504e470d0a1a0a';
const KEBAB = /^[a-z0-9]+(-[a-z0-9]+)*$/;
const HEX = /^#[0-9a-fA-F]{6}$/;
const PALETTE_KEYS = ['base', 'secondary', 'trim', 'glow'];
const KINDS = { 'region-batch': 8, 'creature-pack': 10 };
const SHEET_VIEWBOX = '0 0 420 620';
const CONTACT_VIEWBOX = '0 0 1600 740';

const USAGE = [
  'usage:',
  '  node scripts/check-concept-art.mjs',
  '  node scripts/check-concept-art.mjs --group <groupId>',
].join('\n');

const violations = [];
const warnings = [];

function fail(file, reason) {
  violations.push({ file, reason });
}

function warn(file, reason) {
  warnings.push({ file, reason });
}

function relPath(target) {
  const rel = path.relative(repoRoot, target);
  return rel.startsWith('..') ? target : rel;
}

function escapeRegExp(text) {
  return text.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}

function isPlainObject(value) {
  return typeof value === 'object' && value !== null && !Array.isArray(value);
}

function isNonEmptyString(value) {
  return typeof value === 'string' && value.trim().length > 0;
}

// --- SVG text helpers -------------------------------------------------------

function rootTag(svg) {
  const head = svg
    .replace(/^\s*/, '')
    .replace(/^<\?xml[^>]*\?>\s*/i, '')
    .replace(/^<!--[\s\S]*?-->\s*/, '');
  const match = head.match(/^<svg\b[^>]*>/i);
  return match ? match[0] : null;
}

function rootAttr(root, name) {
  const match = root.match(new RegExp(`(?:^|\\s)${name}\\s*=\\s*["']([^"']*)["']`, 'i'));
  return match ? match[1] : null;
}

function hasAttr(svg, name, value) {
  const escaped = escapeRegExp(value);
  return (
    new RegExp(`(?:^|\\s)${name}\\s*=\\s*"${escaped}"`).test(svg) ||
    new RegExp(`(?:^|\\s)${name}\\s*=\\s*'${escaped}'`).test(svg)
  );
}

function hasElementWithContent(svg, tag) {
  const match = svg.match(new RegExp(`<${tag}(?:\\s[^>]*)?>([\\s\\S]*?)</${tag}\\s*>`, 'i'));
  return Boolean(match) && match[1].trim().length > 0;
}

function decodeEntities(text) {
  return text
    .replace(/&#x([0-9a-f]+);/gi, (_, hex) => String.fromCodePoint(parseInt(hex, 16)))
    .replace(/&#(\d+);/g, (_, dec) => String.fromCodePoint(Number(dec)))
    .replace(/&lt;/g, '<')
    .replace(/&gt;/g, '>')
    .replace(/&quot;/g, '"')
    .replace(/&apos;/g, "'")
    .replace(/&amp;/g, '&');
}

function textContent(svg) {
  return decodeEntities(svg.replace(/<[^>]*>/g, ' '))
    .replace(/\s+/g, ' ')
    .trim();
}

function containsColour(svg, colour) {
  return svg.toLowerCase().includes(String(colour).toLowerCase());
}

// --- warnings ---------------------------------------------------------------

const FORBIDDEN = [
  [/<filter\b/i, 'uses <filter>'],
  [/<mask\b/i, 'uses <mask>'],
  [/<clipPath\b/i, 'uses <clipPath>'],
  [/<linearGradient\b/i, 'uses <linearGradient>'],
  [/<radialGradient\b/i, 'uses <radialGradient>'],
  [/url\(\s*['"]?#/, 'uses a url(#…) reference'],
];

function collectWarnings(rel, svg) {
  for (const [pattern, reason] of FORBIDDEN) {
    if (pattern.test(svg)) {
      warn(rel, reason);
    }
  }
  for (const match of svg.matchAll(/font-size\s*=\s*["']?\s*([\d.]+)/gi)) {
    const value = Number(match[1]);
    if (Number.isFinite(value) && value < 10) {
      warn(rel, `font-size ${match[1]} is below the 10px minimum`);
    }
  }
}

// --- PNG helpers ------------------------------------------------------------

function checkPng(rel, expectedWidth, expectedHeight) {
  const absolute = path.join(conceptsDir, path.basename(rel));
  if (!existsSync(absolute)) {
    fail(rel, 'missing PNG preview');
    return;
  }
  const buffer = readFileSync(absolute);
  if (buffer.length < 24 || buffer.subarray(0, 8).toString('hex') !== PNG_SIGNATURE) {
    fail(rel, 'is not a valid PNG file');
    return;
  }
  if (buffer.toString('ascii', 12, 16) !== 'IHDR') {
    fail(rel, 'has no PNG IHDR chunk');
    return;
  }
  const width = buffer.readUInt32BE(16);
  const height = buffer.readUInt32BE(20);
  if (width !== expectedWidth || height !== expectedHeight) {
    fail(rel, `PNG is ${width}x${height}, expected ${expectedWidth}x${expectedHeight}`);
  }
}

// --- brief validation -------------------------------------------------------

function checkPalette(owner, label, palette) {
  if (!isPlainObject(palette)) {
    fail(owner, `${label} must be an object with the keys ${PALETTE_KEYS.join(', ')}`);
    return;
  }
  const keys = Object.keys(palette);
  for (const key of PALETTE_KEYS) {
    if (!Object.hasOwn(palette, key)) {
      fail(owner, `${label} is missing the "${key}" colour`);
    } else if (!HEX.test(palette[key])) {
      fail(owner, `${label}.${key} must be a #RRGGBB hex colour, found ${JSON.stringify(palette[key])}`);
    }
  }
  for (const key of keys) {
    if (!PALETTE_KEYS.includes(key)) {
      fail(owner, `${label} has the unexpected key "${key}"`);
    }
  }
}

function checkBriefShape(brief, rel) {
  if (!isPlainObject(brief)) {
    fail(rel, 'brief must be a JSON object');
    return false;
  }
  let ok = true;
  if (brief.version !== 1) {
    fail(rel, `version must be 1, found ${JSON.stringify(brief.version)}`);
    ok = false;
  }
  if (!Object.hasOwn(KINDS, brief.kind)) {
    fail(rel, `kind must be "region-batch" or "creature-pack", found ${JSON.stringify(brief.kind)}`);
    ok = false;
  }
  if (!isNonEmptyString(brief.groupId)) {
    fail(rel, 'groupId must be a non-empty string');
    ok = false;
  } else if (!KEBAB.test(brief.groupId)) {
    fail(rel, `groupId "${brief.groupId}" is not kebab-case`);
    ok = false;
  }
  if (!isNonEmptyString(brief.region)) {
    fail(rel, 'region must be a non-empty string');
    ok = false;
  }
  if (!isNonEmptyString(brief.element)) {
    fail(rel, 'element must be a non-empty string');
    ok = false;
  }
  checkPalette(rel, 'palette', brief.palette);
  if (!isPlainObject(brief.contactSheet)) {
    fail(rel, 'contactSheet must be an object with "file" and "title"');
    ok = false;
  } else {
    if (!isNonEmptyString(brief.contactSheet.file)) {
      fail(rel, 'contactSheet.file must be a non-empty string');
      ok = false;
    } else if (!KEBAB.test(brief.contactSheet.file)) {
      fail(rel, `contactSheet.file "${brief.contactSheet.file}" is not kebab-case`);
      ok = false;
    }
    if (!isNonEmptyString(brief.contactSheet.title)) {
      fail(rel, 'contactSheet.title must be a non-empty string');
      ok = false;
    }
  }
  if (!Array.isArray(brief.entries)) {
    fail(rel, 'entries must be an array');
    return false;
  }
  const expected = KINDS[brief.kind];
  if (expected !== undefined && brief.entries.length !== expected) {
    fail(rel, `entries must hold ${expected} items for kind "${brief.kind}", found ${brief.entries.length}`);
    ok = false;
  }
  return ok;
}

function checkEntryShape(entry, rel, index) {
  const label = `entries[${index}]`;
  if (!isPlainObject(entry)) {
    fail(rel, `${label} must be an object`);
    return;
  }
  if (!isNonEmptyString(entry.file)) {
    fail(rel, `${label}.file must be a non-empty string`);
  } else if (!KEBAB.test(entry.file)) {
    fail(rel, `${label}.file "${entry.file}" is not kebab-case (expected /^[a-z0-9]+(-[a-z0-9]+)*$/)`);
  }
  if (!isNonEmptyString(entry.name)) {
    fail(rel, `${label}.name must be a non-empty string`);
  }
  if (!isNonEmptyString(entry.role)) {
    fail(rel, `${label}.role must be a non-empty string`);
  }
  if (!isNonEmptyString(entry.element)) {
    fail(rel, `${label}.element must be a non-empty string`);
  }
  if (!isNonEmptyString(entry.silhouette)) {
    fail(rel, `${label}.silhouette must be a non-empty string`);
  }
  if (!isNonEmptyString(entry.description)) {
    fail(rel, `${label}.description must be a non-empty string`);
  }
  checkPalette(rel, `${label}.palette`, entry.palette);
  if (!Array.isArray(entry.clips)) {
    fail(rel, `${label}.clips must be an array of non-empty strings`);
    return;
  }
  if (entry.clips.length === 0) {
    fail(rel, `${label}.clips must list at least one clip`);
  }
  entry.clips.forEach((clip, clipIndex) => {
    if (!isNonEmptyString(clip)) {
      fail(rel, `${label}.clips[${clipIndex}] must be a non-empty string`);
    }
  });
}

// --- art validation ---------------------------------------------------------

function checkConceptSheet(brief, entry, briefRel) {
  const svgRel = `assets/models/concepts/${entry.file}.svg`;
  const pngRel = `assets/models/concepts/${entry.file}.png`;
  const svgAbs = path.join(conceptsDir, `${entry.file}.svg`);

  if (!existsSync(svgAbs)) {
    fail(svgRel, `missing concept sheet (required by ${briefRel})`);
  } else {
    const svg = readFileSync(svgAbs, 'utf8');
    const root = rootTag(svg);
    if (!root) {
      fail(svgRel, 'does not start with an <svg> root element');
    } else {
      const viewBox = rootAttr(root, 'viewBox');
      if (viewBox === null) {
        fail(svgRel, 'root <svg> has no viewBox attribute');
      } else if (viewBox.trim().split(/[\s,]+/).join(' ') !== SHEET_VIEWBOX) {
        fail(svgRel, `viewBox must be "${SHEET_VIEWBOX}", found "${viewBox}"`);
      }
      const required = [
        ['data-concept-name', entry.name],
        ['data-concept-file', entry.file],
        ['data-group', brief.groupId],
        ['data-region', brief.region],
      ];
      for (const [name, value] of required) {
        if (isNonEmptyString(value) && !hasAttr(svg, name, value)) {
          fail(svgRel, `root <svg> is missing ${name}="${value}"`);
        }
      }
      const elementValues = [entry.element, brief.element].filter(isNonEmptyString);
      if (elementValues.length > 0 && !elementValues.some((value) => hasAttr(svg, 'data-element', value))) {
        fail(svgRel, `root <svg> is missing data-element="${elementValues[0]}"`);
      }
    }
    if (!hasElementWithContent(svg, 'title')) {
      fail(svgRel, 'has no <title> element with content');
    }
    if (!hasElementWithContent(svg, 'desc')) {
      fail(svgRel, 'has no <desc> element with content');
    }
    if (!hasAttr(svg, 'data-figure', 'main')) {
      fail(svgRel, 'has no element with data-figure="main"');
    }
    for (const label of ['name', 'subtitle', 'footer']) {
      if (!hasAttr(svg, 'data-label', label)) {
        fail(svgRel, `has no element with data-label="${label}"`);
      }
    }
    if (isPlainObject(entry.palette)) {
      for (const key of PALETTE_KEYS) {
        const colour = entry.palette[key];
        if (typeof colour === 'string' && !containsColour(svg, colour)) {
          fail(svgRel, `does not use the palette colour ${key} ${colour}`);
        }
      }
    }
    collectWarnings(svgRel, svg);
  }

  checkPng(pngRel, 420, 620);
}

function checkContactSheet(brief, briefRel) {
  const file = brief.contactSheet?.file;
  if (!isNonEmptyString(file)) {
    return;
  }
  const svgRel = `assets/models/concepts/${file}.svg`;
  const pngRel = `assets/models/concepts/${file}.png`;
  const svgAbs = path.join(conceptsDir, `${file}.svg`);

  if (!existsSync(svgAbs)) {
    fail(svgRel, `missing contact sheet (required by ${briefRel})`);
  } else {
    const svg = readFileSync(svgAbs, 'utf8');
    const root = rootTag(svg);
    if (!root) {
      fail(svgRel, 'does not start with an <svg> root element');
    } else {
      const viewBox = rootAttr(root, 'viewBox');
      if (viewBox === null) {
        fail(svgRel, 'root <svg> has no viewBox attribute');
      } else if (viewBox.trim().split(/[\s,]+/).join(' ') !== CONTACT_VIEWBOX) {
        fail(svgRel, `viewBox must be "${CONTACT_VIEWBOX}", found "${viewBox}"`);
      }
      if (!hasAttr(svg, 'data-group', brief.groupId)) {
        fail(svgRel, `root <svg> is missing data-group="${brief.groupId}"`);
      }
      if (!hasAttr(svg, 'data-contact-sheet', '1')) {
        fail(svgRel, 'root <svg> is missing data-contact-sheet="1"');
      }
    }
    if (!hasElementWithContent(svg, 'title')) {
      fail(svgRel, 'has no <title> element with content');
    }
    if (!hasElementWithContent(svg, 'desc')) {
      fail(svgRel, 'has no <desc> element with content');
    }
    const sheetText = textContent(svg);
    for (const entry of brief.entries ?? []) {
      if (isNonEmptyString(entry?.name) && !sheetText.includes(entry.name.trim().replace(/\s+/g, ' '))) {
        fail(svgRel, `does not contain the entry name "${entry.name}" as text`);
      }
    }
    const colours = [];
    if (isPlainObject(brief.palette)) {
      for (const key of PALETTE_KEYS) colours.push(brief.palette[key]);
    }
    for (const entry of brief.entries ?? []) {
      if (isPlainObject(entry?.palette)) {
        for (const key of PALETTE_KEYS) colours.push(entry.palette[key]);
      }
    }
    for (const colour of colours) {
      if (typeof colour === 'string' && !containsColour(svg, colour)) {
        fail(svgRel, `does not use the palette colour ${colour}`);
      }
    }
    collectWarnings(svgRel, svg);
  }

  checkPng(pngRel, 1600, 740);
}

// --- driver -----------------------------------------------------------------

function loadBriefs() {
  const loaded = [];
  if (!existsSync(briefDir)) {
    return loaded;
  }
  const names = readdirSync(briefDir)
    .filter((name) => /^brief-.+\.json$/.test(name))
    .sort();
  for (const name of names) {
    const absolute = path.join(briefDir, name);
    const rel = relPath(absolute);
    let data = null;
    let error = null;
    try {
      data = JSON.parse(readFileSync(absolute, 'utf8'));
    } catch (parseError) {
      error = parseError;
    }
    loaded.push({
      name,
      rel,
      groupId: name.replace(/^brief-/, '').replace(/\.json$/, ''),
      data,
      error,
    });
  }
  return loaded;
}

function parseArgs(argv) {
  let group = null;
  for (let i = 0; i < argv.length; i++) {
    const arg = argv[i];
    if (arg === '--group' || arg === '-g') {
      group = argv[++i] ?? null;
      if (!group) {
        process.stderr.write('error: --group needs a groupId argument\n');
        process.exit(1);
      }
    } else if (arg.startsWith('--group=')) {
      group = arg.slice('--group='.length);
    } else if (arg === '--help' || arg === '-h') {
      process.stdout.write(`${USAGE}\n`);
      process.exit(0);
    } else {
      process.stderr.write(`error: unknown argument "${arg}"\n${USAGE}\n`);
      process.exit(1);
    }
  }
  return { group };
}

function main() {
  const { group } = parseArgs(process.argv.slice(2));
  const all = loadBriefs();

  if (group && !all.some((brief) => brief.groupId === group)) {
    fail(`data/concept-art/brief-${group}.json`, 'brief file not found');
  }

  const selected = group ? all.filter((brief) => brief.groupId === group) : all;

  if (!group && all.length === 0) {
    fail('data/concept-art', 'no brief-*.json files found');
  }

  // Global uniqueness of every "file" value across all briefs.
  const owners = new Map();
  for (const brief of all) {
    if (!isPlainObject(brief.data)) continue;
    const stems = [];
    for (const entry of brief.data.entries ?? []) {
      if (isNonEmptyString(entry?.file)) stems.push(entry.file);
    }
    if (isNonEmptyString(brief.data.contactSheet?.file)) stems.push(brief.data.contactSheet.file);
    for (const stem of stems) {
      if (!owners.has(stem)) owners.set(stem, []);
      owners.get(stem).push(brief.rel);
    }
  }

  let groupCount = 0;
  let conceptCount = 0;
  let contactCount = 0;

  for (const brief of selected) {
    if (brief.error) {
      fail(brief.rel, `invalid JSON: ${brief.error.message}`);
      continue;
    }
    const data = brief.data;
    const shapeOk = checkBriefShape(data, brief.rel);
    if (!shapeOk) {
      // A malformed brief is reported, but its art is still checked as far as possible.
    }
    if (isNonEmptyString(data.groupId) && data.groupId !== brief.groupId) {
      fail(brief.rel, `groupId "${data.groupId}" does not match the file name stem "${brief.groupId}"`);
    }

    const entries = Array.isArray(data.entries) ? data.entries : [];
    entries.forEach((entry, index) => {
      checkEntryShape(entry, brief.rel, index);
    });

    // Uniqueness is a global rule, so it is checked against every brief.
    const ownStems = [];
    for (const entry of entries) {
      if (isNonEmptyString(entry?.file)) ownStems.push(entry.file);
    }
    if (isNonEmptyString(data.contactSheet?.file)) ownStems.push(data.contactSheet.file);
    for (const stem of ownStems) {
      const list = owners.get(stem) ?? [];
      if (list.length > 1) {
        fail(brief.rel, `file "${stem}" is not globally unique (also used by ${list.filter((r) => r !== brief.rel).join(', ')})`);
      }
    }

    groupCount++;
    for (const entry of entries) {
      conceptCount++;
      if (isPlainObject(entry) && isNonEmptyString(entry.file)) {
        checkConceptSheet(data, entry, brief.rel);
      }
    }
    if (isPlainObject(data.contactSheet) && isNonEmptyString(data.contactSheet.file)) {
      contactCount++;
      checkContactSheet(data, brief.rel);
    }
  }

  for (const violation of violations) {
    process.stdout.write(`FAIL ${violation.file}: ${violation.reason}\n`);
  }
  for (const warning of warnings) {
    process.stdout.write(`WARN ${warning.file}: ${warning.reason}\n`);
  }

  if (violations.length > 0) {
    process.stdout.write(
      `concept art FAILED: ${violations.length} violation(s) — ${groupCount} group(s), ${conceptCount} concept(s), ${contactCount} contact sheet(s) checked\n`,
    );
    process.exit(1);
  }
  process.stdout.write(
    `concept art OK: ${groupCount} groups, ${conceptCount} concepts, ${contactCount} contact sheets\n`,
  );
  process.exit(0);
}

main();
