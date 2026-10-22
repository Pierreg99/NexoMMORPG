# NexoMMORPG — Engineering Handoff

**Stand: 2026-10-22.** Weiterentwicklung auf GitHub: [Pierreg99/NexoMMORPG](https://github.com/Pierreg99/NexoMMORPG).

## Schnellstart

```bash
git clone https://github.com/Pierreg99/NexoMMORPG.git
cd NexoMMORPG
python3 -m http.server 8000
# Browser: http://localhost:8000/client/
```

Der Offline-WebGL-2-Client benötigt momentan kein npm. Er rendert nur die eigene Beispielszene mit vier simplen Farben, **keine neuen GLBs und keine 100 individuellen 3D-Charaktere**.

## Tests und Regeneration

Node.js 22+ empfohlen:

```bash
node scripts/check-client.mjs
node --test scripts/test-client.mjs
node scripts/check-skin-factory.mjs
node scripts/check-concept-art.mjs
node scripts/build-concept-index.mjs --check
python3 -c "import glob,xml.etree.ElementTree as ET; files=glob.glob('assets/characters/skins/**/*.svg',recursive=True)+glob.glob('assets/characters/contact-sheets/*.svg')+['assets/characters/skin-100-mini-100-overview.svg']; [ET.parse(f) for f in files]; print('Valid XML:',len(files))"
```

Prozedurale **zwei** Test-GLBs erneut generieren (überschreibt deren Blockout-Dateien):

```bash
node scripts/generate-blockout-glb.mjs
node scripts/check-skin-factory.mjs
```

## Dateivertrag

```text
data/character-skins-v1.json              100 Full-Briefs + je ein mini-Feld
data/character-skins-v1.csv               Tabellenindex
assets/characters/skins/concepts/         100 Full-SVGs
assets/characters/skins/mini/             100 Chibi-SVGs
assets/characters/contact-sheets/         10 Kollektionen
assets/characters/skin-100-mini-100-overview.svg
assets/characters/base/                   2 generische Rig-Blockout-GLBs
data/concept-art/brief-<groupId>.json     9 Briefs als Datenvertrag der Konzeptkarten
assets/models/concepts/                   74 Modeling-Reference-Blätter + 9 Kontaktbögen (SVG + PNG)
scripts/generate-blockout-glb.mjs         reproduzierbare Blockouts
scripts/check-skin-factory.mjs            Katalog-/Dateistrukturprüfungen
scripts/check-concept-art.mjs             Konzeptvertrag (Brief, SVG, PNG, Palette)
scripts/build-concept-index.mjs           erzeugt assets/models/concepts/README.md (--check prüft)
```

`modelStatus: "not-modeled"`, `glbPath: null` und `miniGlbPath: null` sind im 100er-Katalog **korrekt**. Ein Skin wird erst nach Modellierung, Rigging, Export, Validator, Viewer-/Animationstest und mobilen GPU-Messungen als `game-ready` markiert.

Der Bestand unter `assets/models/concepts/` ist **2D-Modellierungs-Referenz** (74 Konzeptblätter + 9 Kontaktbögen, jeweils SVG und PNG), **kein 3D-Modellbestand**. Die GLBs in `assets/models/` bleiben prozedurale Platzhalter.

**Validierungslücke:** Die Node-Prüfung kann binäre GLB-Header, JSON-Chunks und Dateiverweise kontrollieren, aber keine Geometriefehler, Bind-Pose-Probleme, Blender-Kompatibilität, Shader-Kompilierung oder Animation auf einem echten Gerät beweisen.

## Entwicklungsgates

1. CI-Runner-Blocker [#9](https://github.com/Pierreg99/NexoMMORPG/issues/9) auflösen.
2. Three.js/Vite/TS evaluieren, `GLTFLoader` und `AnimationMixer` integrieren.
3. GLB-Blockouts tatsächlich im Browser sichtbar testen.
4. Ein echtes rigged Humanoid-/Mini-Paar in Blender bauen und validieren.
5. 12 Pilot-Skinpaare einzeln akzeptieren, erst danach Batch-Pipeline erweitern.

Historischer Client-Handoff: [docs/HANDOFF.md](docs/HANDOFF.md). Neue Roadmap: [docs/ROADMAP_2026-10-22.md](docs/ROADMAP_2026-10-22.md).
