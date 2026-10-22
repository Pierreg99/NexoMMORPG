#!/usr/bin/env node
// Rasterises concept-art SVGs to PNG previews with librsvg's rsvg-convert.
//
//   node scripts/render-concept-pngs.mjs --all
//   node scripts/render-concept-pngs.mjs --group <groupId>
//   node scripts/render-concept-pngs.mjs <path.svg> [more.svg ...]
//
// Paths may be given relative to the repo root or to assets/models/concepts/.
// The PNG is written next to the SVG with the .svg extension replaced by .png.
// Only Node built-ins and the external rsvg-convert binary are used.

import { spawnSync } from 'node:child_process';
import { existsSync, readFileSync, readdirSync, statSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const scriptDir = path.dirname(fileURLToPath(import.meta.url));
const repoRoot = path.resolve(scriptDir, '..');
const conceptsDir = path.join(repoRoot, 'assets', 'models', 'concepts');
const briefDir = path.join(repoRoot, 'data', 'concept-art');

const USAGE = [
  'usage:',
  '  node scripts/render-concept-pngs.mjs --all',
  '  node scripts/render-concept-pngs.mjs --group <groupId>',
  '  node scripts/render-concept-pngs.mjs <path.svg> [more.svg ...]',
  '',
  '  --all             render every assets/models/concepts/*.svg',
  '  --group <id>      render the sheets of data/concept-art/brief-<id>.json',
  '  <path.svg>        render explicit files (repo-root or concepts-relative)',
].join('\n');

const PNG_SIGNATURE = '89504e470d0a1a0a';

function fail(message) {
  process.stderr.write(`error: ${message}\n`);
  process.exit(1);
}

function relPath(target) {
  const rel = path.relative(repoRoot, target);
  return rel.startsWith('..') ? target : rel;
}

function parseArgs(argv) {
  const options = { mode: null, group: null, files: [] };
  for (let i = 0; i < argv.length; i++) {
    const arg = argv[i];
    if (arg === '--all') {
      options.mode = 'all';
    } else if (arg === '--group' || arg === '-g') {
      const value = argv[++i];
      if (!value) fail('--group needs a groupId argument');
      options.mode = 'group';
      options.group = value;
    } else if (arg.startsWith('--group=')) {
      options.mode = 'group';
      options.group = arg.slice('--group='.length);
    } else if (arg === '--help' || arg === '-h') {
      process.stdout.write(`${USAGE}\n`);
      process.exit(0);
    } else if (arg.startsWith('-')) {
      fail(`unknown option "${arg}"\n${USAGE}`);
    } else {
      options.mode = options.mode === null ? 'files' : options.mode;
      options.files.push(arg);
    }
  }
  if (options.mode === null) fail(`no input given\n${USAGE}`);
  if (options.mode === 'group' && !options.group) fail('--group needs a groupId argument');
  return options;
}

function resolveInput(arg) {
  if (path.isAbsolute(arg)) return existsSync(arg) ? path.resolve(arg) : null;
  const candidates = [
    path.resolve(repoRoot, arg),
    path.resolve(conceptsDir, arg),
    path.resolve(process.cwd(), arg),
  ];
  for (const candidate of candidates) {
    if (existsSync(candidate) && statSync(candidate).isFile()) return candidate;
  }
  return null;
}

function groupSources(groupId) {
  const briefPath = path.join(briefDir, `brief-${groupId}.json`);
  if (!existsSync(briefPath)) {
    fail(`brief not found: ${relPath(briefPath)}`);
  }
  let brief;
  try {
    brief = JSON.parse(readFileSync(briefPath, 'utf8'));
  } catch (error) {
    fail(`cannot parse ${relPath(briefPath)}: ${error.message}`);
  }
  const stems = [];
  for (const entry of brief.entries ?? []) {
    if (entry && typeof entry.file === 'string') stems.push(entry.file);
  }
  if (brief.contactSheet && typeof brief.contactSheet.file === 'string') {
    stems.push(brief.contactSheet.file);
  }
  if (stems.length === 0) {
    fail(`brief ${relPath(briefPath)} lists no sheets`);
  }
  const missing = [];
  const sources = [];
  for (const stem of stems) {
    const svg = path.join(conceptsDir, `${stem}.svg`);
    if (!existsSync(svg)) {
      missing.push(relPath(svg));
      continue;
    }
    sources.push(svg);
  }
  for (const item of missing) {
    process.stderr.write(`error: missing source ${item}\n`);
  }
  return { sources, missing: missing.length };
}

function svgSize(svgText) {
  const rootMatch = svgText.match(/<svg\b[^>]*>/i);
  if (!rootMatch) return null;
  const root = rootMatch[0];
  const viewBox = root.match(/viewBox\s*=\s*["']([^"']+)["']/i);
  if (viewBox) {
    const parts = viewBox[1].trim().split(/[\s,]+/).map(Number);
    if (parts.length === 4 && parts.every(Number.isFinite) && parts[2] > 0 && parts[3] > 0) {
      return { width: Math.round(parts[2]), height: Math.round(parts[3]) };
    }
  }
  const width = root.match(/\bwidth\s*=\s*["']\s*([\d.]+)/i);
  const height = root.match(/\bheight\s*=\s*["']\s*([\d.]+)/i);
  if (width && height) {
    return { width: Math.round(Number(width[1])), height: Math.round(Number(height[1])) };
  }
  return null;
}

function pngSize(file) {
  const buffer = readFileSync(file);
  if (buffer.length < 24) return null;
  if (buffer.subarray(0, 8).toString('hex') !== PNG_SIGNATURE) return null;
  if (buffer.toString('ascii', 12, 16) !== 'IHDR') return null;
  return { width: buffer.readUInt32BE(16), height: buffer.readUInt32BE(20) };
}

function requireRsvg() {
  const probe = spawnSync('rsvg-convert', ['--version'], { encoding: 'utf8' });
  if (probe.error && probe.error.code === 'ENOENT') {
    fail('rsvg-convert not found on PATH. Install librsvg (rsvg-convert) and retry.');
  }
  if (probe.error) {
    fail(`rsvg-convert could not be executed: ${probe.error.message}`);
  }
}

function render(svgPath) {
  const svgText = readFileSync(svgPath, 'utf8');
  const size = svgSize(svgText);
  if (!size) {
    throw new Error('no usable viewBox or width/height on the <svg> root element');
  }
  const outPath = svgPath.replace(/\.svg$/i, '.png');
  const result = spawnSync(
    'rsvg-convert',
    ['-w', String(size.width), '-h', String(size.height), '-o', outPath, svgPath],
    { encoding: 'utf8' },
  );
  if (result.error) {
    if (result.error.code === 'ENOENT') {
      throw new Error('rsvg-convert not found on PATH');
    }
    throw new Error(`rsvg-convert failed: ${result.error.message}`);
  }
  if (result.status !== 0) {
    const detail = (result.stderr || '').trim().split('\n')[0] || `exit code ${result.status}`;
    throw new Error(`rsvg-convert failed: ${detail}`);
  }
  if (!existsSync(outPath)) {
    throw new Error('rsvg-convert produced no output file');
  }
  const actual = pngSize(outPath);
  if (!actual) {
    throw new Error('output is not a valid PNG');
  }
  if (actual.width !== size.width || actual.height !== size.height) {
    throw new Error(
      `PNG dimensions ${actual.width}x${actual.height} do not match requested ${size.width}x${size.height}`,
    );
  }
  const bytes = statSync(outPath).size;
  process.stdout.write(`rendered ${relPath(outPath)} ${size.width}x${size.height} ${bytes}b\n`);
}

function main() {
  const options = parseArgs(process.argv.slice(2));
  requireRsvg();

  let sources = [];
  let failures = 0;

  if (options.mode === 'all') {
    if (!existsSync(conceptsDir)) {
      fail(`concept directory not found: ${relPath(conceptsDir)}`);
    }
    sources = readdirSync(conceptsDir)
      .filter((name) => name.toLowerCase().endsWith('.svg'))
      .sort()
      .map((name) => path.join(conceptsDir, name));
  } else if (options.mode === 'group') {
    const group = groupSources(options.group);
    sources = group.sources;
    failures += group.missing;
  } else {
    for (const arg of options.files) {
      const resolved = resolveInput(arg);
      if (!resolved) {
        process.stderr.write(`error: input not found: ${arg}\n`);
        failures++;
        continue;
      }
      if (!/\.svg$/i.test(resolved)) {
        process.stderr.write(`error: not an SVG file: ${arg}\n`);
        failures++;
        continue;
      }
      sources.push(resolved);
    }
  }

  let rendered = 0;
  for (const source of sources) {
    try {
      render(source);
      rendered++;
    } catch (error) {
      process.stderr.write(`error: ${relPath(source)}: ${error.message}\n`);
      failures++;
    }
  }

  process.stdout.write(`rendered ${rendered} file(s)\n`);
  if (failures > 0) {
    process.stderr.write(`${failures} failure(s)\n`);
    process.exit(1);
  }
  process.exit(0);
}

main();
