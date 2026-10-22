#!/usr/bin/env node
// Generates the concept-art index assets/models/concepts/README.md from the
// briefs in data/concept-art/ so the index can never drift from the artwork.
//
//   node scripts/build-concept-index.mjs           # write the index
//   node scripts/build-concept-index.mjs --check   # verify the index on disk
//   node scripts/build-concept-index.mjs --help
//
// --check regenerates the index in memory, compares it with the file on disk
// and exits 1 with a diff when they differ. It never writes.
//
// The output is deterministic: stable ordering, no timestamps, no absolute
// paths. Only Node built-ins are used.

import { existsSync, readFileSync, readdirSync, writeFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const scriptDir = path.dirname(fileURLToPath(import.meta.url));
const repoRoot = path.resolve(scriptDir, '..');
const briefDir = path.join(repoRoot, 'data', 'concept-art');
const conceptsDir = path.join(repoRoot, 'assets', 'models', 'concepts');
const indexPath = path.join(conceptsDir, 'README.md');
const skinsPath = path.join(repoRoot, 'data', 'character-skins-v1.json');

const INDEX_REL = 'assets/models/concepts/README.md';

// The short names the previous (hand-written) concept index used. They are
// resolved against data/character-skins-v1.json at generation time.
const LEGACY_NAMES = [
  'nexus-scout',
  'ember-warden',
  'tide-mystic',
  'shadow-seeker',
  'frost-sentinel',
  'verdant-guardian',
  'storm-caller',
  'umbral-dancer',
  'celestial-archer',
  'auralis-blade',
];

const PALETTE_KEYS = ['base', 'secondary', 'trim', 'glow'];
const SILHOUETTE_MAX = 90;

const USAGE = [
  'usage:',
  '  node scripts/build-concept-index.mjs           # write assets/models/concepts/README.md',
  '  node scripts/build-concept-index.mjs --check   # check the index without writing it',
].join('\n');

// --- helpers ----------------------------------------------------------------

function isPlainObject(value) {
  return typeof value === 'object' && value !== null && !Array.isArray(value);
}

function isNonEmptyString(value) {
  return typeof value === 'string' && value.trim().length > 0;
}

function toPosix(value) {
  return value.split(path.sep).join('/');
}

// Repo-root-relative path -> link target relative to the index directory.
function relLink(target) {
  return toPosix(path.relative(conceptsDir, path.join(repoRoot, target)));
}

function conceptLink(file) {
  return relLink(`assets/models/concepts/${file}.svg`);
}

function conceptPngLink(file) {
  return relLink(`assets/models/concepts/${file}.png`);
}

function shorten(text, max = SILHOUETTE_MAX) {
  const value = text.trim().replace(/\s+/g, ' ');
  if (value.length <= max) return value;
  const cut = value.slice(0, max - 1);
  const lastSpace = cut.lastIndexOf(' ');
  const head = lastSpace > max * 0.6 ? cut.slice(0, lastSpace) : cut;
  return `${head.replace(/[\s,;:.-]+$/, '')}…`;
}

// Longest word prefix shared by at least half of the group's silhouettes.
// The creature pack repeats one generic dragon description in front of every
// entry; the distinguishing part is what the index actually needs to show.
function sharedPrefix(silhouettes) {
  if (silhouettes.length < 2) return '';
  const words = silhouettes.map((text) => text.trim().split(/\s+/).filter(Boolean));
  const threshold = Math.max(2, Math.ceil(silhouettes.length / 2));
  const shared = [];
  const shortest = Math.min(...words.map((list) => list.length));
  for (let index = 0; index < shortest; index++) {
    const word = words[0][index];
    const count = words.filter((list) => list[index] === word).length;
    if (count < threshold) break;
    shared.push(word);
  }
  const prefix = shared.join(' ').replace(/[\s,;:.-]+$/, '');
  return prefix.length >= 25 ? prefix : '';
}

function displaySilhouette(silhouette, prefix) {
  const value = String(silhouette ?? '').trim();
  if (!prefix || !value.startsWith(prefix)) return shorten(value);
  const rest = value.slice(prefix.length).replace(/^[\s,;:.-]+/, '');
  if (!rest) return shorten(value);
  return shorten(`… ${rest}`);
}

function escapeCell(text) {
  return String(text).replace(/\|/g, '\\|');
}

// --- data loading -----------------------------------------------------------

function loadBriefs() {
  if (!existsSync(briefDir)) return [];
  return readdirSync(briefDir)
    .filter((name) => /^brief-.+\.json$/.test(name))
    .sort()
    .map((name) => {
      const absolute = path.join(briefDir, name);
      const data = JSON.parse(readFileSync(absolute, 'utf8'));
      return {
        file: name,
        groupId: isNonEmptyString(data.groupId) ? data.groupId : name.replace(/^brief-/, '').replace(/\.json$/, ''),
        title: isNonEmptyString(data.contactSheet?.title) ? data.contactSheet.title : data.groupId,
        region: isNonEmptyString(data.region) ? data.region : '',
        element: isNonEmptyString(data.element) ? data.element : '',
        kind: isNonEmptyString(data.kind) ? data.kind : '',
        palette: isPlainObject(data.palette) ? data.palette : {},
        board: isNonEmptyString(data.contactSheet?.file) ? data.contactSheet.file : '',
        entries: Array.isArray(data.entries) ? data.entries : [],
      };
    });
}

function loadSkins() {
  if (!existsSync(skinsPath)) return [];
  const data = JSON.parse(readFileSync(skinsPath, 'utf8'));
  if (!Array.isArray(data.skins)) return [];
  return data.skins.filter((skin) => isPlainObject(skin) && isNonEmptyString(skin.id));
}

// --- legacy name resolution -------------------------------------------------

function tokensOf(text) {
  return String(text)
    .toLowerCase()
    .split(/[^a-z0-9]+/)
    .filter(Boolean);
}

function startsWithToken(candidate, token) {
  return candidate === token || candidate.startsWith(token);
}

// Scores a skin against a legacy short name. The catalogue renamed several
// skins (for example "Verdant Guardian" became "Verdant Rootbinder"), so the
// name is matched on tokens of the skin name, of the skin id and of the skin
// region instead of on an exact string.
function scoreSkin(skin, legacy, tokens) {
  const idStem = String(skin.id).replace(/^chr-/, '');
  const nameTokens = tokensOf(skin.name);
  const idTokens = idStem.split('-').filter(Boolean);
  const regionTokens = tokensOf(skin.regionName ?? '');
  const regionId = String(skin.region ?? '').toLowerCase();

  let score = 0;
  if (idStem === legacy || idStem.startsWith(`${legacy}-`)) score += 1000;
  if (String(skin.name).toLowerCase() === legacy.replace(/-/g, ' ')) score += 900;
  if (idTokens.join('-') === legacy) score += 500;

  for (const token of tokens) {
    const hit =
      nameTokens.some((candidate) => startsWithToken(candidate, token)) ||
      idTokens.some((candidate) => startsWithToken(candidate, token)) ||
      regionId === token ||
      regionTokens.some((candidate) => startsWithToken(candidate, token));
    if (hit) score += 50;
  }

  return score;
}

function resolveLegacyNames(skins) {
  const used = new Set();
  return LEGACY_NAMES.map((legacy) => {
    const tokens = legacy.split('-');
    let best = null;
    let bestScore = 0;

    for (const skin of skins) {
      if (used.has(skin.id)) continue;
      const score = scoreSkin(skin, legacy, tokens);
      if (score <= 0) continue;
      const sequence = Number.isFinite(skin.sequence) ? skin.sequence : Number.MAX_SAFE_INTEGER;
      const bestSequence = best && Number.isFinite(best.sequence) ? best.sequence : Number.MAX_SAFE_INTEGER;
      if (
        score > bestScore ||
        (score === bestScore && best && sequence < bestSequence) ||
        (score === bestScore && best && sequence === bestSequence && skin.id < best.id)
      ) {
        best = { skin, score, sequence };
        bestScore = score;
      }
    }

    if (!best) {
      return { legacy, skin: null, match: 'unresolved' };
    }

    used.add(best.skin.id);
    const sameName = String(best.skin.name).toLowerCase() === legacy.replace(/-/g, ' ');
    return {
      legacy,
      skin: best.skin,
      match: sameName ? 'identisch' : 'umbenannt',
    };
  });
}

// --- markdown ----------------------------------------------------------------

function paletteCell(palette) {
  const codes = PALETTE_KEYS.map((key) => palette?.[key]).filter(isNonEmptyString);
  if (codes.length === 0) return '—';
  return codes.map((code) => `\`${code}\``).join(' ');
}

function buildIndex(briefs, skins) {
  const legacyLinks = resolveLegacyNames(skins);
  const conceptCount = briefs.reduce((sum, brief) => sum + brief.entries.length, 0);
  const regionGroups = briefs.filter((brief) => brief.kind === 'region-batch');
  const creatureGroups = briefs.filter((brief) => brief.kind === 'creature-pack');
  const regionCount = regionGroups.length;
  const creatureCount = creatureGroups.length;
  const regionEntries = regionGroups.reduce((sum, brief) => sum + brief.entries.length, 0);
  const creatureEntries = creatureGroups.reduce((sum, brief) => sum + brief.entries.length, 0);

  const lines = [];
  const push = (line = '') => lines.push(line);

  push('# Konzeptkarten — Modeling Reference für die 3D-Pipeline');
  push();
  push('> **Automatisch generiert.** Quelle: `data/concept-art/brief-*.json` · Stilvertrag:');
  push('> [`docs/CONCEPT_ART_STYLE.md`](../../../docs/CONCEPT_ART_STYLE.md) · Prüfung:');
  push('> [`scripts/check-concept-art.mjs`](../../../scripts/check-concept-art.mjs).');
  push('> Nicht von Hand editieren — stattdessen `node scripts/build-concept-index.mjs` ausführen.');
  push();
  push(
    `Dieses Verzeichnis enthält **2D-Modellierungs-Referenzen** für die 3D-Pipeline: **${conceptCount} Konzeptblätter in ${briefs.length} Gruppen** ` +
      `(${regionCount} Regionsbatches mit je 8 Konzepten, ${creatureCount} Kreaturenpaket mit ${creatureEntries} Konzepten). ` +
      'Jedes Blatt liegt als **SVG-Quelle** und als **PNG-Vorschau** (420 × 620) vor; dazu kommt je Gruppe ein Kontaktbogen als SVG und PNG (1600 × 740).',
  );
  push();
  push(
    'Die Blätter beschreiben Silhouette, Massenverteilung, Palettenlogik und Clip-Liste — also die ' +
      '**Designeingabe für das Modelling in Blender** (`docs/ASSET_PIPELINE.md`). Sie sind **keine GLB-Modelle, ' +
      'keine Texturen und kein Gameplay**. Die 100 Charakter-Skins unter `assets/characters/skins/` sind ein ' +
      'eigenständiger Bestand mit eigenem Layout; die 3D-Modelle in `assets/models/` sind weiterhin ' +
      'prozedurale Platzhalter.',
  );
  push();
  push(
    'Alle Links in dieser Datei sind **relativ zu diesem Verzeichnis** notiert (Repository-Wurzel: ' +
      '`assets/models/concepts/`).',
  );
  push();
  push('## Gruppenübersicht');
  push();
  push('| Gruppe | Region | Element | Palette | Konzepte | Kontaktbogen |');
  push('|---|---|---|---|---:|---|');
  for (const brief of briefs) {
    const board = brief.board
      ? `[SVG](${conceptLink(brief.board)}) · [PNG](${conceptPngLink(brief.board)})`
      : '—';
    push(
      `| \`${brief.groupId}\` | ${escapeCell(brief.region)} | ${escapeCell(brief.element)} | ${paletteCell(brief.palette)} | ${brief.entries.length} | ${board} |`,
    );
  }
  push();
  push('## Gruppen');
  push();
  push(
    'Die Silhouetten sind auf etwa 90 Zeichen gekürzt. Wo eine Gruppe eine gemeinsame Beschreibung ' +
      'voranstellt (so das Kreaturenpaket), zeigt die Tabelle nur den unterscheidenden Teil — der ' +
      'einleitende Satz steht dann im Brief.',
  );
  push();
  for (const brief of briefs) {
    push(`### \`${brief.groupId}\` — ${brief.title}`);
    push();
    push(
      `Region: **${brief.region}** · Element: **${brief.element}** · ` +
        `${brief.entries.length} Konzepte · Palette: ${paletteCell(brief.palette)}`,
    );
    push();
    if (brief.board) {
      push(`![Kontaktbogen ${brief.title}](${conceptPngLink(brief.board)})`);
      push();
      push(`[Kontaktbogen als SVG](${conceptLink(brief.board)}) · [als PNG](${conceptPngLink(brief.board)})`);
      push();
    }
    push('| Datei | Name | Rolle | Silhouette | Clips |');
    push('|---|---|---|---|---|');
    const prefix = sharedPrefix(brief.entries.map((entry) => entry.silhouette ?? ''));
    for (const entry of brief.entries) {
      const file = entry.file;
      const clips = Array.isArray(entry.clips) ? entry.clips.join(', ') : '';
      push(
        `| [\`${file}.svg\`](${conceptLink(file)}) · [PNG](${conceptPngLink(file)}) | ${escapeCell(entry.name)} | ` +
          `${escapeCell(entry.role)} | ${escapeCell(displaySilhouette(entry.silhouette, prefix))} | ${escapeCell(clips)} |`,
      );
    }
    push();
  }

  push('## Verknüpfung zu den 100 Charakter-Skins');
  push();
  push(
    'Der frühere, handgeschriebene Index dieses Verzeichnisses benannte zehn Konzepte mit kurzen ' +
      'Kurznamen. Die Blätter selbst sind inzwischen neu gezeichnet; die Kurznamen werden hier gegen den ' +
      '100er-Skin-Katalog (`data/character-skins-v1.json`) aufgelöst. Die Auflösung erfolgt beim Erzeugen ' +
      'dieser Datei automatisch über Name- und ID-Übereinstimmung — der Katalog hat einige Skins umbenannt, ' +
      'deshalb steht in der Spalte *Match*, ob der Kurzname noch identisch ist.',
  );
  push();
  push('| Legacy-Kurzname | Skin-ID | Skin-Name | Match | Skin-Konzept (SVG) |');
  push('|---|---|---|---|---|');
  for (const link of legacyLinks) {
    if (!link.skin) {
      push(`| \`${link.legacy}\` | **UNRESOLVED** | **UNRESOLVED** | — | **UNRESOLVED** |`);
      continue;
    }
    const conceptPath = isNonEmptyString(link.skin.concept?.path) ? link.skin.concept.path : '';
    const conceptCell = conceptPath && existsSync(path.join(repoRoot, conceptPath))
      ? `[${path.basename(conceptPath)}](${relLink(conceptPath)})`
      : '**UNRESOLVED**';
    push(
      `| \`${link.legacy}\` | \`${link.skin.id}\` | ${escapeCell(link.skin.name)} | ${link.match} | ${conceptCell} |`,
    );
  }
  push();
  push('## Grenzen / was das nicht ist');
  push();
  push(
    'Ein Konzeptblatt ist eine **flache 2D-Referenz**: Silhouette, Massen, Farblogik und Clip-Liste. Daraus ' +
      'entsteht später in Blender ein riggtes Mesh mit Texturen und Animationen. Die Blätter selbst sind ' +
      '**keine GLB-Dateien, keine Texturen, keine UV-Maps und kein Gameplay-Content**; sie belegen keinen ' +
      'Fertigungsgrad. Der Bestand an spielbaren 3D-Skins bleibt bei **0** — die GLBs in `assets/models/` ' +
      'sind prozedurale Platzhalter, und die 74 Blätter hier ersetzen weder Modelling noch Rigging, ' +
      'Animation oder Runtime-Integration.',
  );
  push();
  push('## Reproduktion');
  push();
  push('```bash');
  push('# 1. SVG -> PNG-Vorschauen neu rendern (benötigt rsvg-convert auf PATH)');
  push('node scripts/render-concept-pngs.mjs --all');
  push();
  push('# 2. Konzeptvertrag prüfen (Brief, SVG, PNG, Palette, Metadaten)');
  push('node scripts/check-concept-art.mjs');
  push();
  push('# 3. Dieses Verzeichnis neu erzeugen');
  push('node scripts/build-concept-index.mjs');
  push();
  push('# 3b. Nur prüfen, ob die Indexdatei auf dem Stand der Briefs ist');
  push('node scripts/build-concept-index.mjs --check');
  push('```');
  push();
  push(
    `Die Briefs in \`data/concept-art/\` sind die Quelle der Wahrheit; die SVG-Dateien und ihre PNG-Vorschauen ` +
      'sind daraus abgeleitet. Wer ein Blatt ändert, ändert zuerst den Brief.',
  );

  return `${lines.join('\n')}\n`;
}

// --- diff --------------------------------------------------------------------

// Minimal line diff (longest common subsequence) for the --check report.
function diffLines(expected, actual) {
  const a = expected.split('\n');
  const b = actual.split('\n');
  const lengths = Array.from({ length: a.length + 1 }, () => new Uint32Array(b.length + 1));
  for (let i = a.length - 1; i >= 0; i--) {
    for (let j = b.length - 1; j >= 0; j--) {
      lengths[i][j] = a[i] === b[j] ? lengths[i + 1][j + 1] + 1 : Math.max(lengths[i + 1][j], lengths[i][j + 1]);
    }
  }
  const out = [];
  let i = 0;
  let j = 0;
  while (i < a.length && j < b.length) {
    if (a[i] === b[j]) {
      out.push(` ${a[i]}`);
      i++;
      j++;
    } else if (lengths[i + 1][j] >= lengths[i][j + 1]) {
      out.push(`-${a[i]}`);
      i++;
    } else {
      out.push(`+${b[j]}`);
      j++;
    }
  }
  while (i < a.length) out.push(`-${a[i++]}`);
  while (j < b.length) out.push(`+${b[j++]}`);
  return out;
}

// --- driver ------------------------------------------------------------------

function parseArgs(argv) {
  let check = false;
  for (const arg of argv) {
    if (arg === '--check') {
      check = true;
    } else if (arg === '--help' || arg === '-h') {
      process.stdout.write(`${USAGE}\n`);
      process.exit(0);
    } else {
      process.stderr.write(`error: unknown argument "${arg}"\n${USAGE}\n`);
      process.exit(1);
    }
  }
  return { check };
}

function main() {
  const { check } = parseArgs(process.argv.slice(2));
  const briefs = loadBriefs();
  if (briefs.length === 0) {
    process.stderr.write('error: no briefs found in data/concept-art/\n');
    process.exit(1);
  }
  const skins = loadSkins();
  const generated = buildIndex(briefs, skins);

  if (check) {
    if (!existsSync(indexPath)) {
      process.stdout.write(`FAIL ${INDEX_REL}: missing — run "node scripts/build-concept-index.mjs"\n`);
      process.exit(1);
    }
    const onDisk = readFileSync(indexPath, 'utf8');
    if (onDisk === generated) {
      process.stdout.write(`concept index OK: ${INDEX_REL} matches the briefs (${briefs.length} groups)\n`);
      process.exit(0);
    }
    process.stdout.write(`FAIL ${INDEX_REL}: out of date — differs from the generated index\n`);
    process.stdout.write('--- generated (expected)\n+++ on disk (actual)\n');
    for (const line of diffLines(generated, onDisk)) {
      process.stdout.write(`${line}\n`);
    }
    process.exit(1);
  }

  writeFileSync(indexPath, generated, 'utf8');
  const conceptCount = briefs.reduce((sum, brief) => sum + brief.entries.length, 0);
  process.stdout.write(
    `wrote ${INDEX_REL}: ${briefs.length} groups, ${conceptCount} concept sheets, ${briefs.length} contact boards\n`,
  );
}

main();
