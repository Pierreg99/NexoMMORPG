# NexoMMORPG — Concept Art Style Guide & Contract

**Stand: 2026-10-22.** Verbindliche Spezifikation für alle Konzeptblätter unter
`assets/models/concepts/`. Diese Datei ist die einzige Quelle der Wahrheit: Wer ein Blatt
erzeugt, hält sich hier exakt an. Abweichungen werden von `scripts/check-concept-art.mjs`
markiert.

> **Rechtshinweis:** Alle Blätter sind eigenständige, im Projekt entworfene Vektor-Konzepte.
> Keine fremden Sammelkartenmotive, keine geschützten Figuren 1:1. Konzeptgrafik ist
> **kein** GLB, kein Textur-Asset und kein Gameplay-Content.

---

## 1. Zweck

`assets/models/concepts/` enthält **Modellierungs-Referenzen**: 2D-Konzeptblätter, die die
Formensprache eines Charakters oder einer Kreatur so eindeutig zeigen, dass ein Artist
daraus ein riggtes 3D-Modell bauen kann. Sie sind Referenzmaterial, kein auslieferbarer
Content, und werden ausdrücklich **nicht** als "fertiges 3D-Asset" ausgewiesen.

## 2. Art Direction

| Aspekt | Festlegung |
|---|---|
| Stil | Flache Vektorform, geometrisch, leuchtend, ernst ("luminous geometric, solemn") |
| Formensprache | Klare Silhouette, wenige große Massen, additive Akzente statt Detail |
| Umriss | 3–4 px, Farbe `trim` (nie schwarz) |
| Schattierung | Keine Verläufe, kein `filter`, kein `mask`, kein `clipPath` |
| Füllung | 1–2 Ebenen: Hauptmasse `base`, Innenmasse/Tiefen `secondary` |
| Glanz | Nur `glow`, ausschließlich an Augen, Runenmarken, Kern, Kristallkanten (max. ca. 8 % der Fläche) |
| Textur | Keine Texturen, keine Rasterbilder, keine externen Referenzen |
| Schrift | `font-family="system-ui,sans-serif"` ausschließlich |
| Mindestschriftgrad | 10 px (Checker) |
| Hintergrund | `#101a2b` auf Einzelblättern, `#071423` auf Kontaktbögen |
| Emotion | Würdevoll, nicht süß, nicht grimmen-Spielzeug |

**Projektpalette (global, für Rahmen/Text):**

| Rolle | Hex |
|---|---|
| Blatt-Hintergrund | `#101a2b` |
| Bogen-Hintergrund | `#071423` |
| Kachel / Platte | `#16263a` |
| Titelweiß | `#F2FDFF` / `#FFFFFF` |
| Sekundärtext | `#9AD2E8` / `#a5b8c9` |
| Standardrahmen | `#3BD2E7` |

**Regionspaletten** (verbindlich; `base` / `secondary` / `trim` / `glow`):

| Region | base | secondary | trim | glow |
|---|---|---|---|---|
| Auralis Basin (Nexus) | `#3BD2E7` | `#284C7D` | `#DAE7EC` | `#5AF0FC` |
| Tideglass Isles (Wasser) | `#588DE7` | `#653AAA` | `#E2E6FE` | `#61EBDC` |
| Emberforge Range (Feuer) | `#EB6070` | `#60283E` | `#ECBB7F` | `#FF9770` |
| Frostspire Peaks (Eis) | `#E9FFFF` | `#3C4D8A` | `#9ED1F7` | `#F6FFFF` |
| Verdant Canopy (Natur) | `#559563` | `#243C2B` | `#D2B357` | `#8CE9A1` |
| Umbral Mire (Schatten) | `#8460D0` | `#25263E` | `#D7A3E4` | `#FF6DA8` |
| Sunscar Expanse (Sturm) | `#D6A452` | `#2F6F7C` | `#F4D35E` | `#74E0E7` |
| Celestial Reaches (Astral) | `#161D3F` | `#7654C8` | `#E8CD6F` | `#A9B8FF` |

Farbabweichungen **innerhalb** einer Region sind erlaubt und erwünscht (Variante eines
Blattes), solange `glow` und `secondary` dem Regionscharakter treu bleiben. Jede der vier
Farben eines Eintrags **muss** mindestens einmal im zugehörigen SVG vorkommen.

---

## 3. Dateiablage und Benennung

```text
assets/models/concepts/
├─ <file>.svg                 # Einzelblatt, viewBox 0 0 420 620
├─ <file>.png                 # Raster-Preview, exakt 420×620
├─ batch-<groupId>-contact-sheet.svg   # Bogen, viewBox 0 0 1600 740
├─ batch-<groupId>-contact-sheet.png   # Raster-Preview, exakt 1600×740
└─ README.md                  # Index (wird beim Integrationsschritt erzeugt)
```

* `<file>` und `<groupId>` sind **kebab-case**, kleingeschrieben, nur `[a-z0-9-]`.
* `<file>` ist global eindeutig über alle Briefs hinweg.
* Namen werden nie übersetzt oder umformuliert: Der Brief ist die Wahrheit, das Blatt
  übernimmt `file` und `name` 1:1.

### Befehle

```bash
node scripts/render-concept-pngs.mjs --all          # alle SVG → PNG
node scripts/render-concept-pngs.mjs <pfad.svg> …   # nur bestimmte
node scripts/check-concept-art.mjs                   # alle Gruppen prüfen
node scripts/check-concept-art.mjs --group <groupId> # nur eine Gruppe
```

---

## 4. Brief-Format (autoritativ)

Jede Gruppe wird durch `data/concept-art/brief-<groupId>.json` beschrieben:

```json
{
  "version": 1,
  "kind": "region-batch",
  "groupId": "auralis-nexus-origins",
  "region": "Auralis Basin",
  "element": "Nexus",
  "palette": { "base": "#3BD2E7", "secondary": "#284C7D", "trim": "#DAE7EC", "glow": "#5AF0FC" },
  "contactSheet": { "file": "batch-auralis-nexus-origins-contact-sheet", "title": "Nexus Origins" },
  "entries": [
    {
      "file": "nexus-scout",
      "name": "Nexus Scout",
      "title": "Wächter des Nexus-Portals",
      "role": "Guardian",
      "element": "Nexus",
      "silhouette": "schlanke Gestalt mit kurzer Kapuze und Kompass",
      "palette": { "base": "#3BD2E7", "secondary": "#284C7D", "trim": "#DAE7EC", "glow": "#5AF0FC" },
      "description": "Ein Satz Designabsicht für die Modelling-Referenz.",
      "clips": ["Idle", "Walk", "Run"]
    }
  ]
}
```

Regeln:

* `kind` ist `region-batch` (8 Einträge) oder `creature-pack` (10 Einträge).
* `title` (optional) ist ein kurzer Untertitel der Kreatur, kein Dateiname.
* `clips` nennt die vorgesehenen Animationsclips (`Idle`, `Walk`, `Run`, bei Drachen zusätzlich
  `Fly`, `Attack_A`, `Hit`, `Death`).
* `contactSheet.file` ist der Dateinamestamm des Bogen-SVG (ohne Endung).

---

## 5. Einzelblatt — Aufbau (420 × 620)

Feste Elemente, feste Koordinaten:

| Element | Spezifikation |
|---|---|
| Hintergrund | `<rect width="420" height="620" rx="18" fill="#101a2b"/>` |
| Rahmen | `<rect x="5" y="5" width="410" height="610" rx="16" stroke="{glow}" stroke-width="3" stroke-opacity=".65" fill="none"/>` |
| Name | `<text x="24" y="40" font-size="24" font-weight="800" fill="#FFFFFF">` |
| Untertitel | `<text x="24" y="62" font-size="13" fill="{glow}">{Region} · {Role}</text>` |
| Kopfmarke | `<text x="396" y="40" text-anchor="end" font-size="11" letter-spacing="1" fill="{glow}">MODELING REFERENCE</text>` |
| Halo | `<circle cx="210" cy="300" r="158" fill="{base}" opacity=".09"/>` + `<circle cx="210" cy="300" r="138" fill="none" stroke="{glow}" opacity=".28"/>` |
| Figur | `<g data-figure="main" transform="translate(210 310)" stroke-linecap="round" stroke-linejoin="round">` |
| Bodenschatten | `<ellipse cx="0" cy="235" rx="76" ry="9" fill="#000" opacity=".3"/>` |
| Fußzeile links | `<text x="24" y="592" font-size="11" fill="#a5b8c9">2D CONCEPT REFERENCE · NOT A GLB</text>` |
| Fußzeile rechts | `<text x="396" y="592" text-anchor="end" font-size="11" fill="{glow}">{file}</text>` |

### Pflicht-Attribute am `<svg>`-Wurzelelement

```xml
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 420 620" role="img"
     aria-label="{name} — 3D modeling concept"
     data-concept-name="{name}" data-concept-file="{file}" data-group="{groupId}"
     data-region="{region}" data-element="{element}">
```

Weiterhin zwingend: `<title>{name} — 3D modeling concept</title>`,
`<desc>{description}</desc>`, ein `<g data-figure="main">`, sowie Textknoten mit
`data-label="name"`, `data-label="subtitle"` und `data-label="footer"`.

### Figurengrammatik

Jede Figur besteht aus **12 bis 18** Pfad-/Formelementen und folgt dieser Reihenfolge:

1. **Bodenschatten** (siehe oben).
2. **Kernmasse** — Hauptvolumen in `base`, Umriss in `trim`, 3–4 px.
3. **Innenmasse** — Brust, Flanke oder Schulterpanel in `secondary`.
4. **Gliedmaßen** — 2–4 Glieder pro Seite, sichtbar getrennt, mit Gelenk-Marke
   (kleiner Kreis in `trim`).
5. **Kopf** — eigene Masse, `secondary` als Schattenseite, Augen als 2 kleine Rechtecke in `glow`.
6. **Silhouetten-Träger** — das, was die Figur unverwechselbar macht: Kapuze, Horn, Kamm,
   Flügel, Rucksack, Schwanz, Keule, Zepter. Bei Kreaturen: Flügel- oder Hornansatz deutlich
   vom Körper abgesetzt.
7. **Glow-Akzent** — 1–2 kleine Flächen in `glow` (Aura-Kern, Runenmarke, Kristallkante).
8. **Optionale Callouts** — 2–3 dünne Linien mit kurzem Text (z. B. `data-label="callout"`,
   `font-size="10"`, `fill="#9AD2E8"`), die Bauteile für die Modelling-Referenz benennen
   (`horn base`, `wing root`, `hip pivot`, `jaw hinge`). Maximal 3 Callouts.

**Regeln für die Formensprache:**

* Jede Figur ist aus großen, lesbaren Massen aufgebaut — kein Pixel-Feinkram.
* Symmetrie ist erlaubt, aber jede Figur braucht mindestens eine **Asymmetrie**
  (einseitiges Horn, schräger Umhang, versetzte Flügel, ungleiche Paarung).
* Die Figur füllt die Fläche zwischen `y=70` und `y=545` des Blattes und ist zur Mitte hin
  zentriert; sie darf den Textbereich oben (`y<70`) nicht überragen.
* `glow` niemals als große Fläche — maximal 8 % der Figurfläche.
* Keine Vollflächen in `glow`, keine Rahmenschlieren, keine Texturpfade.

### Kopiervorlage Einzelblatt

```xml
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 420 620" role="img"
     aria-label="{NAME} — 3D modeling concept"
     data-concept-name="{NAME}" data-concept-file="{FILE}" data-group="{GROUP}"
     data-region="{REGION}" data-element="{ELEMENT}">
  <title>{NAME} — 3D modeling concept</title>
  <desc>{DESCRIPTION}</desc>
  <rect width="420" height="620" rx="18" fill="#101a2b"/>
  <rect x="5" y="5" width="410" height="610" rx="16" stroke="{GLOW}" stroke-width="3" stroke-opacity=".65" fill="none"/>
  <text x="24" y="40" font-size="24" font-weight="800" fill="#FFFFFF" data-label="name">{NAME}</text>
  <text x="24" y="62" font-size="13" fill="{GLOW}" data-label="subtitle">{REGION} · {ROLE}</text>
  <text x="396" y="40" text-anchor="end" font-size="11" letter-spacing="1" fill="{GLOW}">MODELING REFERENCE</text>
  <circle cx="210" cy="300" r="158" fill="{BASE}" opacity=".09"/>
  <circle cx="210" cy="300" r="138" fill="none" stroke="{GLOW}" opacity=".28"/>
  <g data-figure="main" transform="translate(210 310)" stroke-linecap="round" stroke-linejoin="round">
    <ellipse cx="0" cy="235" rx="76" ry="9" fill="#000" opacity=".3"/>
    <!-- Figur: 12–18 Elemente, Kern in BASE, Innen in SECONDARY, Umriss in TRIM, Akzent in GLOW -->
  </g>
  <text x="24" y="592" font-size="11" fill="#a5b8c9" data-label="footer">2D CONCEPT REFERENCE · NOT A GLB</text>
  <text x="396" y="592" text-anchor="end" font-size="11" fill="{GLOW}">{FILE}</text>
</svg>
```

---

## 6. Kontaktbogen — Aufbau (1600 × 740)

Raster 4 Spalten × 2 Zeilen, Kachel 284 × 262, Spalten-`x` = 35, 339, 643, 947,
Zeilen-`y` = 140, 420.

| Element | Spezifikation |
|---|---|
| Hintergrund | `<rect width="1600" height="740" fill="#071423"/>` |
| Titel | `<text x="35" y="59" font-size="38" font-weight="800" fill="#F2FDFF">` |
| Untertitel | `<text x="35" y="94" font-size="18" fill="#9AD2E8">` |
| Kachel | `<rect width="284" height="262" rx="15" fill="#16263a" stroke="{BASE}" stroke-width="2"/>` |
| Kachel-Halo | `<circle cx="142" cy="106" r="66" fill="{BASE}" opacity=".1"/>` |
| Kachel-Figur | vereinfachte Silhouette (5–7 Elemente) in den 4 Palettenfarben des Eintrags |
| Kachel-Name | `<text x="14" y="236" font-size="14" font-weight="700" fill="#e9faff">` |
| Kachel-Nummer | `<text x="268" y="29" text-anchor="end" font-size="12" fill="{GLOW}">` (1-basiert) |
| Fußzeile | `<text x="35" y="719" font-size="13" fill="#9AD2E8">2D conceptual index – real GLB outfits, textures and rigging not yet produced</text>` |

Zwingend am Wurzelelement: `data-group="{groupId}"`, `data-contact-sheet="1"`,
`data-region`, `data-element`, dazu `<title>` und `<desc>`. Jeder Eintragsname muss als
Text im Bogen vorkommen, und alle vier Farben jedes Eintrags müssen im Bogen verwendet werden.

### Kopiervorlage Kontaktbogen

```xml
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1600 740" role="img"
     data-group="{GROUP}" data-contact-sheet="1" data-region="{REGION}" data-element="{ELEMENT}">
  <title>{TITLE} — 8 modeling reference concepts</title>
  <desc>{REGION} concept board. 2D modeling references, not GLB assets.</desc>
  <rect width="1600" height="740" fill="#071423"/>
  <text x="35" y="59" font-size="38" font-weight="800" fill="#F2FDFF">{TITLE}</text>
  <text x="35" y="94" font-size="18" fill="#9AD2E8">{REGION} · {ELEMENT} · 8 MODELING REFERENCE CONCEPTS</text>
  <!-- 8 Kacheln an den Positionen (35,140) (339,140) (643,140) (947,140) (35,420) (339,420) (643,420) (947,420) -->
  <text x="35" y="719" font-size="13" fill="#9AD2E8">2D conceptual index – real GLB outfits, textures and rigging not yet produced</text>
</svg>
```

---

## 7. Abnahme-Checkliste pro Blatt

- [ ] Dateiname = `file` aus dem Brief, kebab-case, global eindeutig.
- [ ] Alle Pflicht-Attribute am `<svg>`-Wurzelelement gesetzt.
- [ ] `<title>`, `<desc>`, `data-figure="main"`, `data-label="name|subtitle|footer"` vorhanden.
- [ ] Alle vier Palettenfarben kommen im Blatt vor.
- [ ] 12–18 Formelemente in der Figur, in der Reihenfolge der Figurengrammatik.
- [ ] Mindestens eine Asymmetrie, `glow` nur als Akzent.
- [ ] Schriftgrad ≥ 10 px, keine Verläufe, keine externen Referenzen.
- [ ] PNG-Preview exakt 420 × 620 (Kontaktbogen 1600 × 740).
- [ ] Der Bogen enthält alle Namen und Farben der Gruppe.

## 8. Abgrenzung

* Konzeptblatt ≠ GLB. Modelle entstehen erst in Blender, siehe `docs/ASSET_PIPELINE.md`.
* Konzeptblatt ≠ Textur. Texturen entstehen später im Material-/UV-Schritt.
* Die 100 Charakter-Skins in `assets/characters/skins/` bleiben **eigene** Blätter mit
  eigenem Layout (420 × 620 bzw. 256 × 256) und werden hier **nicht** dupliziert.
