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


## Auralis GLB-Testlevel · 22.10.2026

Start: `python3 -m http.server 8000`, dann `http://localhost:8000/client/play-glb.html`. Der neue Browser-Testlevel lädt `nexo-explorer-01.glb` und `neralyth.glb` standardmäßig; Modellwechsel kommen aus `assets/models/catalog.json`. Die Three.js-Module benötigen den CDN-Zugang. **Tests:** `node --test scripts/test-glb-playground.mjs` (strukturorientiert, kein echter GPU-Test). Roadmap/Abnahme: [docs/PLAYABLE_GLB_CLIENT.md](docs/PLAYABLE_GLB_CLIENT.md). Die älteren Aussagen zu ausschließlich zwei GLB-Dateien oben beziehen sich auf den damaligen Repository-Stand.


## Pilot 3D Full + Mini und Asset-Merge · 22.10.2026

`node scripts/generate-nexus-scout-pilot.mjs` erstellt zwei eigenständige GLB-Modelle unter `assets/characters/pilot/`. `node scripts/check-nexus-pilot.mjs` prüft Geometrie-Zugriff, Joints, binäre glTF-Struktur und Animationsclips. Im Spielclient `client/play-glb.html` ist `nexus-scout-full-pilot` voreingestellt, daneben `nexus-scout-mini-pilot` als umschaltbare Avatar-Option. Der 100+100-Katalog bleibt bewusst auf Konzeptstatus, bis echte Modell- und Geräte-QA vorliegt. Fehlende Dokumentations-/Konzept-/Item-Assets aus PR #20/#21 wurden konfliktfrei übernommen; ältere README-/Workflow-Fassungen nicht überschrieben.


## Technische QA-Übergabe – 22.10.2026

`node scripts/audit-asset-integrity.mjs` prüft bestehende GLB-Dateipfade, 100 Konzeptpaare, 12 Produktionsplätze, PNG-Header und README-Linkziele – ohne glTF-Semantik oder Renderer. `node tools/validate/validate-pilot.mjs` benötigt zuvor `(cd tools/validate && npm ci)`, prüft beide Nexus-Scout-Piloten gegen den **offiziellen Khronos-Validator** und schreibt `build/nexus-scout-validator-report.json`. `.github/workflows/build-models.yml` wurde um den Gate ergänzt; der Runner-Fehler [#9](https://github.com/Pierreg99/NexoMMORPG/issues/9) bleibt ein unabhängiger Blocker. Keine Produktfreigabe ohne echte Desktop-/Android-Tests. [QA-Audit](docs/RESEARCH_ASSET_QA.md) · [Runner-Checkliste](docs/CI_RUNNER_TRIAGE.md).


## QA-Fortsetzung nach Issue #23 (22.10.2026)

[Abnahmeprotokoll](docs/qa/NEXUS_SCOUT_ACCEPTANCE.md): Hardware-Desktop zuerst, E0/W0-Khronos, Blender-Roundtrip, Android-Szenentest und 30+ Switches. Das optionale [Playground-Browser-Smoke-Skript](tools/validate/pilot-browser-smoke.mjs) schreibt JSON und Screenshots; es wurde bei Erstellung dieser Änderung **nicht auf einer physischen GPU ausgeführt**. Issue #9 bleibt CI-Blocker. Kein automatischer Merge ohne echte Runner-Logs und Review.


## Interaktiver Asset Atlas

`client/asset-atlas.html` plus `client/asset-atlas.mjs` visualisieren die acht Konzeptregionen mit Original-Weltkarte, bestehenden Regionen-Kontaktbögen und 40 Hauptkatalog-GLBs plus zwei ausdrücklich ungeprüften Pilot-GLBs. `data/world-regions.json` ist der UI-Datenvertrag. Keine Geo-/Level-Positionen und keine bestandene Runtime-/GPU-Abnahme behaupten. `node --test scripts/test-asset-atlas.mjs` prüft Referenzen und UI-Syntax (CI-Runner #9 weiterhin zu klären).


## Gemeinsame Grafik-Pipeline · 23.10.2026

`client/graphics/` enthält jetzt gemeinsame Qualitätsbudgets, HDR/Post-Processing, Oberflächenbehandlung für sämtliche importierten Standard-/PBR-Materialien, Licht-/Wetterpresets und Landschaftsdetails. `play-glb.html` und `models-viewer.html` verwenden lokale MIT-Three.js-Module aus `client/vendor/three/`; das Materialstudio lädt zusätzlich die zwei Piloten. `node --test scripts/test-graphics.mjs` prüft Budgets, Preferences und die SHA-256-Manifeste. `tools/validate/graphics-browser-smoke.mjs --full-effects --screenshots` ergänzt echte WebGL-Shader-, Profil-, Material- und Offline-Modulprüfungen. Details und Grenzen: [AURALIS_GRAPHICS](docs/AURALIS_GRAPHICS.md). Die Figuren bleiben geometrische Piloten; Software-WebGL ersetzt keine Hardware-/Android-Abnahme.
