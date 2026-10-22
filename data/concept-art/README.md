# Concept Art Briefs

Machine-readable briefs describing every concept-art group in
`assets/models/concepts/`. The brief is the **source of truth**: the SVG and its
PNG preview are derived from it and checked by `scripts/check-concept-art.mjs`.
The style contract lives in `docs/CONCEPT_ART_STYLE.md`.

## Layout

```text
data/concept-art/brief-<groupId>.json         # one brief per group
assets/models/concepts/
├─ <file>.svg                                # concept sheet, viewBox "0 0 420 620"
├─ <file>.png                                # raster preview, exactly 420x620
├─ batch-<groupId>-contact-sheet.svg         # contact sheet, viewBox "0 0 1600 740"
└─ batch-<groupId>-contact-sheet.png         # raster preview, exactly 1600x740
```

## Brief schema

```json
{
  "version": 1,
  "kind": "region-batch",
  "groupId": "auralis-nexus-origins",
  "region": "Auralis Basin",
  "element": "Nexus",
  "palette": { "base": "#3BD2E7", "secondary": "#284C7D", "trim": "#DAE7EC", "glow": "#5AF0FC" },
  "contactSheet": { "file": "batch-auralis-nexus-origins-contact-sheet", "title": "Nexus Origins" },
  "entries": [{
    "file": "nexus-scout", "name": "Nexus Scout",
    "title": "Wächter des Nexus-Portals", "role": "Guardian", "element": "Nexus",
    "silhouette": "schlanke Gestalt mit kurzer Kapuze und Kompass",
    "palette": { "base": "#3BD2E7", "secondary": "#284C7D", "trim": "#DAE7EC", "glow": "#5AF0FC" },
    "description": "Ein Satz Designabsicht für die Modelling-Referenz.",
    "clips": ["Idle", "Walk", "Run"]
  }]
}
```

### Fields

**Group level**
- `version` — must be `1`
- `kind` — `region-batch` (8 entries) or `creature-pack` (10 entries)
- `groupId` — kebab-case, equal to the file name stem after `brief-`
- `region` — non-empty string; also the `data-region` of every sheet
- `element` — non-empty string; the group's element
- `palette` — object with **exactly** the four keys `base`, `secondary`, `trim`, `glow`
- `contactSheet.file` — kebab-case stem of the contact-sheet SVG (no extension)
- `contactSheet.title` — non-empty string, shown as the sheet headline
- `entries` — array with 8 items for `region-batch`, 10 for `creature-pack`

**Entry level**
- `file` — kebab-case, matches `/^[a-z0-9]+(-[a-z0-9]+)*$/`, globally unique
- `name` — non-empty; shown 1:1 on the sheet and on the contact sheet
- `title` — optional short subtitle, never a file name
- `role` — non-empty short role label
- `element` — non-empty element of this entry
- `silhouette` — non-empty one-line description of the shape language
- `palette` — the same four `#RRGGBB` keys as the group palette
- `description` — non-empty sentence of design intent
- `clips` — array of non-empty clip names (`Idle`, `Walk`, `Run`; dragons also `Fly`, `Attack_A`, `Hit`, `Death`)

### The 4-palette rule

Every palette — group and entry alike — has exactly the four roles `base`,
`secondary`, `trim`, `glow`, each a `#RRGGBB` hex value: no extra keys, no
missing keys. The four colours of an entry palette must each appear at least
once in that entry's SVG (case-insensitive). The contact sheet must contain the
four colours of the group palette *and* of every entry palette. The region
palettes are tabulated in `docs/CONCEPT_ART_STYLE.md`; variants inside a region
are allowed, but `secondary` and `glow` must stay true to the region.

### The uniqueness rule

Every `file` value — entry stems **and** `contactSheet.file` — must be unique
across all briefs in `data/concept-art/`. The checker compares against every
brief, even when a single group is checked. Values are never translated or
reworded: the sheet copies `file` and `name` verbatim.

## Adding a new group

1. Pick a kebab-case `groupId` and write `data/concept-art/brief-<groupId>.json`.
2. Fill the group fields and add 8 (`region-batch`) or 10 (`creature-pack`)
   entries with unique `file` stems and a full four-colour palette each.
3. Draw every entry as `assets/models/concepts/<file>.svg` following the sheet
   template in `docs/CONCEPT_ART_STYLE.md` (root attributes `data-concept-name`,
   `data-concept-file`, `data-group`, `data-region`, `data-element`; plus
   `<title>`, `<desc>`, `data-figure="main"`, `data-label="name|subtitle|footer"`).
4. Draw `assets/models/concepts/<contactSheet.file>.svg` (1600 x 740) with
   `data-group="<groupId>"`, `data-contact-sheet="1"`, `<title>`, `<desc>`, the
   plain name of every entry and all palette colours.
5. Render and verify with the two commands below.

## Commands

```bash
node scripts/render-concept-pngs.mjs --all              # every assets/models/concepts/*.svg
node scripts/render-concept-pngs.mjs --group <groupId> # the sheets of one brief
node scripts/render-concept-pngs.mjs <path.svg> [...]    # explicit files
node scripts/check-concept-art.mjs                      # check all groups
node scripts/check-concept-art.mjs --group <groupId>    # check one group
```

The renderer needs `rsvg-convert` (librsvg) on `PATH`; it writes the PNG next to
the SVG with the extension replaced, verifies the PNG header dimensions after
every render and exits non-zero on failure. The checker prints one
`FAIL <path>: <reason>` line per violation, then soft `WARN` lines (font size
below 10 px, or `filter` / `mask` / `clipPath` / gradient / `url(#…)` usage),
and exits 1 when at least one violation was found.

## What a concept sheet is — and is not

A concept sheet is a **2D modeling reference**: a flat vector sheet showing the
silhouette, masses and colour logic of a character or creature clearly enough
for an artist to build a rigged 3D model from it. It is **not** a GLB, **not** a
texture and **not** gameplay content. Models are produced later in Blender
(`docs/ASSET_PIPELINE.md`), textures in the material/UV step; the 100 character
skins in `assets/characters/skins/` stay separate sheets with their own layout.
