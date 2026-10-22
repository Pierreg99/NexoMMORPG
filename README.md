<div align="center">

# 🐉 NEXO MMORPG

**Explore the Nexus · Befriend Dragons · Master the Elements**

*Ein in Entwicklung befindliches Fantasy-Action-RPG mit Drachen, elementaren Regionen und einem wachsenden 3D-Asset-System.*

![NexoMMORPG Weltkarte – schematisches Worldbuilding](assets/world/nexo-world-map.svg)

[![Stage](https://img.shields.io/badge/Stage-3D%20Pre--Alpha-7c61df)](docs/ROADMAP_2026-10-22.md)
[![GLB](https://img.shields.io/badge/GLB%20files-44-36c6d6)](assets/models/)
[![Catalog](https://img.shields.io/badge/Model%20catalog-40-48aa93)](assets/models/catalog.json)
[![Skins](https://img.shields.io/badge/Skin%20pairs-100%20concepts-e976a0)](docs/SKIN_FACTORY.md)
[![CI](https://img.shields.io/badge/CI-not%20green-d7934c)](https://github.com/Pierreg99/NexoMMORPG/issues/9)

[**Interaktiver Asset Atlas**](client/asset-atlas.html) · [**GLB-Testlevel**](client/play-glb.html) · [**Offline-Prototyp**](client/index.html) · [**3D-Modellviewer**](client/models-viewer.html) · [**Interaktive Präsentation**](client/presentation/index.html) · [**Aktuelle Roadmap**](docs/ROADMAP_2026-10-22.md)

</div>

> **Status am 22.10.2026:** Spielbare Offline-WebGL-Blockout-Szene, neuer separater GLB-Testlevel mit realem `GLTFLoader`/`AnimationMixer`-Code, 40 Einträge im Hauptmodellkatalog sowie 44 GLB-Dateien (42 bestehende inklusive zwei Blockouts + 2 individuelle Pilot-Charaktere) einschließlich zweier Basistestfiguren. **Nicht** als fertig getestet: vollständiges Gameplay, Animationen auf realen Geräten, MMO-/Serverfunktionen und 100 individuelle 3D-Skin-Paare. GitHub Actions ist noch nicht grün.

## 🎮 Schnellstart – drei Wege ins Spiel

```bash
git clone https://github.com/Pierreg99/NexoMMORPG.git
cd NexoMMORPG
python3 -m http.server 8000
```

Öffne im Browser:

| Einstieg | Link lokal | Status / Abhängigkeiten |
|---|---|---|
| **Auralis GLB-Testlevel** | [`/client/play-glb.html`](client/play-glb.html) | Bewegung mit Baumkollision, lokale Quest/Loot/Save; Browser-/GPU-QA offen. Three.js benötigt Internet |
| **Offline-WebGL-Client** | [`/client/`](client/index.html) | Startregion als Geometrie-Blockout, 4 Farbpresets, ohne CDN |
| **GLB-Modellviewer** | [`/client/models-viewer.html?model=neralyth`](client/models-viewer.html?model=neralyth) | 3D-Modelle, Rigs und Animationsclip-Auswahl; Three.js-CDN notwendig |
| **Projektpräsentation** | [`/client/presentation/`](client/presentation/index.html) | Regionenkarten, Trailer-/Konzeptseiten; kein Gameplay |

Ersetze die Pfade vor dem Link durch `http://localhost:8000`, zum Beispiel **`http://localhost:8000/client/play-glb.html`**. Der GLB-Testlevel ist neu implementiert; **Browser-/Android-/GPU-Lauftest und CI bleiben offene Gates**. Ein `file://`-Aufruf ist für GLB und ES-Module ungeeignet.

### Steuerung

| Taste | Funktion |
|---|---|
| **W A S D** / Pfeile | Bewegung im Auralis-Testlevel |
| **Shift** | Sprint |
| **E** | In Drachen-Nähe interagieren |
| Maus ziehen / Touch | Orbit-Kamera |
| Touch-Pad | Richtungstasten und E auf Mobilgeräten |

Im GLB-Testlevel lassen sich **Avatar und Drache aus `assets/models/catalog.json`** wählen. Der lokale Solo-Loop bietet Weltgrenzen-/Baumkollision, die Quest **Erster Kontakt**, drei Nexus-Splitter, eine einmalige Belohnung von 25 Essenz und einen versionierten lokalen Spielstand mit Reset. **Noch nicht im Browser abgenommen**; Kampf, Serverautorität und Multiplayer fehlen.

## ✨ Erstes echtes 3D-Avatar-Paar: Nexus Scout Full & Mini

Der nächste Produktionsschritt ist als **Pilot umgesetzt**: zwei getrennte, skinnte 3D-Meshes statt nur SVG-Konzeptblättern. **16 Gelenke, 10 PBR-Materialien, Idle / Walk / Run;** Full- und Mini-Version besitzen eigenständige Proportionen und Silhouetten. Beide werden über `data/character-pilot-models.json` in den spielbaren Auralis-GLB-Client aufgenommen.

**[▶ Nexus Scout Full in Auralis starten](client/play-glb.html?avatar=nexus-scout-full-pilot&dragon=neralyth)** · **[▶ Chibi-Mini starten](client/play-glb.html?avatar=nexus-scout-mini-pilot&dragon=neralyth)** · [GLB-Produktionsbericht](docs/NEXUS_SCOUT_PILOT.md)

Das sind **2 tatsächliche, individuell geometrisch modellierte 3D-Pilotfiguren**, aber keine finalen, auf Browser/GPU getesteten *game-ready*-Skins. Die bisherige 100+100-Skin-Designserie bleibt ein eigenständiger Konzeptkatalog. Renderer-Screenshots, Khronos-/Blender-Validierung und Mobile-FPS sind noch offen.

## 🐲 Modelle: von Konzept zur GLB

<div align="center">

| Neralyth · Wasserdrache | Nyxflame · Phönix | Nexo Explorer · Avatar |
|:---:|:---:|:---:|
| ![Wasserdrache GLB-Vorschau](assets/models/previews/neralyth.png) | ![Nyxflame GLB-Vorschau](assets/models/previews/nyxflame.png) | ![Spieler-Avatar-Vorschau](assets/models/previews/nexo-explorer-01.png) |
| [GLB](assets/models/neralyth.glb) | [GLB](assets/models/nyxflame.glb) | [GLB](assets/models/nexo-explorer-01.glb) |

</div>

**40 katalogisierte Assets** umfassen Avatare, Drachen, weitere Kreaturen, Mounts, Fauna, Props und ein Item. Das Repository enthält einschließlich der zwei eigenen Avatar-Piloten **44 GLB-Dateien**, darunter zwei separate generische Rig-Blockouts. Weitere Blocky-Modelle ergänzen die Stile. Die Bilder sind generierte Modellvorschauen; sie ersetzen keine dokumentierten Browser- oder Android-Animationstests.

[Alle Modelleinträge](assets/models/catalog.json) · [Technischer Viewer](client/models-viewer.html) · [GLB-Vertrag](docs/AVATAR_GLB_CONTRACT.md) · [Blender-/Validator-Pipeline](docs/ASSET_PIPELINE.md)

<details>
<summary><b>Was die 3D-Pipeline bereits leistet – und welche Gates fehlen</b></summary>

- Bestehende glTF-/GLB-Dateien, Rig- und Clipnamen sowie Export-/Validierungsskripte.
- Modellviewer mit wählbaren Katalogeinträgen und Animationsclips.
- GLB-Testlevel mit Kamera, Bewegung, Baumkollision, lokaler Quest, Loot und Save.
- Noch nachzuweisen: ein grüner GitHub-Actions-Lauf, echte Desktop-/Android-Screenshots, stabile Performance, Character Skin-Switch mit GLB-Outfits, zuverlässige Animationen sowie Kampf- und Multiplayer-Logik. Quest/Loot/Save benötigen noch Browser-QA.
- Blender-/glTF-Validator-Ergebnisse aus automatisch erzeugten JSON-Reports sind **nicht** gleichbedeutend mit einer unabhängigen aktuellen Freigabe aller Modelle.

</details>

## 🎨 100 Charakter-Skins × 100 Minis

![100 Full und 100 Mini-Konzeptpaare](assets/characters/skin-100-mini-100-overview.svg)

| Artefakt | Anzahl | Tatsächlicher Reifegrad |
|---|---:|---|
| Full-Size-Konzeptskizzen | **100 SVGs** | 2D-Entwürfe mit eigenen IDs |
| Mini-/Chibi-Konzeptskizzen | **100 SVGs** | 2D-Entwürfe mit zugeordneten IDs |
| Kollektionstafeln | **10** | Visuelle Gruppen |
| PNG-Skinatlanten | **2** | 2D-Paletten-/Symbolvorschau |
| Fertige individuelle GLB-Outfitpaare | **0** | echte Produktion, Rig/UV/PBR/QA stehen aus |

<details>
<summary><b>Skin-Pipeline, 10 Kollektionen und Datenformate öffnen</b></summary>

Die 100er Full-Liste und alle 100 Minis stehen in [JSON](data/character-skins-v1.json) und [CSV](data/character-skins-v1.csv). Die Illustrationen liegen in [`assets/characters/skins/`](assets/characters/skins/). Der [Skin-Factory-Leitfaden](docs/SKIN_FACTORY.md) beschreibt die Kollektionen (Nexus Origins, Artisans, Biome Wardens, Dragonbound Relics, Phoenixbound Legends u. a.), die geplanten Rig-Familien und die Abnahmekriterien.

![Full-Atlas](assets/characters/previews/png/nexo-full-100-atlas.png)
![Mini-Atlas](assets/characters/previews/png/nexo-mini-100-atlas.png)

**Achtung:** Diese beiden Rasteratlanten sind **keine 3D-Renderings**. Die 100 Skin-Paare sind noch nicht als einzelne 3D-Outfits modelliert.

</details>

## 🗺️ Acht Regionen, eine Startzone

![Nexo – schematisches Worldbuilding](assets/world/nexo-world-map.svg)

| Region | Element | Schwerpunkt |
|---|---|---|
| Auralis Basin | Nexus | Hub, Einstieg, Portal |
| Tideglass Isles | Wasser | Wasserdrache Neralyth |
| Emberforge Range | Feuer | Pyrax, Nyxflame |
| Frostspire Peaks | Eis | Cryovar |
| Verdant Canopy | Natur | Sylvara |
| Umbral Mire | Schatten | Nocthyr |
| Sunscar Expanse | Sturm | Voltaryn |
| Celestial Reaches | Astral | Astraeon |

Die Karte ist ein **Konzeptplan**, keine vollständig begehbare MMO-Karte. [Worldbuilding-Details](docs/WORLD_MAP.md) · [Bestiarium](docs/DRAGON_BESTIARY.md).

## 🧭 Roadmap – Stand Oktober 2026

```mermaid
flowchart LR
  A["P0: Offline Auralis<br/>✓ umgesetzt"] --> B["P1: GLB-Testlevel<br/>Code vorhanden · QA offen"]
  B --> C["GLB-/Animations-/Android-QA"]
  C --> D["Auralis Quest + Loot + Local Save<br/>Code vorhanden · QA offen"]
  C --> E["1 echtes Skin-/Mini-Rigpaar"]
  D --> F["2–4-Spieler Online-Slice"]
  E --> G["12 Pilotpaare → 100 Paare"]
```

**Nächste Prioritäten:** (1) Runner-/CI-Problem [#9](https://github.com/Pierreg99/NexoMMORPG/issues/9), (2) den neuen Solo-Loop samt GLBs auf Desktop und Android real prüfen, (3) ein tatsächliches Full-/Mini-Skinpaar integrieren. Quest, Loot, Kollision und lokaler Save sind im Quellcode umgesetzt, aber noch nicht als Laufzeitergebnis bestätigt. [Datierte Roadmap](docs/ROADMAP_2026-10-22.md).

## 🛠️ Entwicklung, Tests und Grenzen

```bash
node scripts/check-client.mjs
node --test scripts/test-client.mjs
node --test scripts/test-glb-playground.mjs
node scripts/check-skin-factory.mjs
node scripts/check-png-previews.mjs
```

Das sind lokale Struktur-/Logiktests. Die eigentlichen Modellexporte und Renderer-Tests benötigen weitere Werkzeuge und Abhängigkeiten: [Build-Workflow](.github/workflows/build-models.yml) · [Viewer-Smoke](tools/validate/viewer-smoke.mjs).

**Technologie:** bestehender Vanilla-WebGL-Offline-Prototyp; neuer Three.js-GLB-Testlevel über CDN; Blender- und glTF-Pipeline für die Assetproduktion. Ein finaler Produktions-Stack samt Backend wurde noch nicht verbindlich umgesetzt.

**Dokumentation:** [3D Testlevel](docs/PLAYABLE_GLB_CLIENT.md) · [Architektur](docs/ARCHITECTURE.md) · [Handover](HANDOVER.md) · [Engineering-Handoff](HANDOFF.md) · [Roadmap](docs/ROADMAP_2026-10-22.md) · [Concept Art](docs/CONCEPT_ART_STYLE.md).

## 🔬 Forschung, Asset-Audit und unabhängige QA

Der korrigierte Git-Baum-Stand vom **22.10.2026** umfasst **589 Dateien, 44 GLBs, 139 PNGs, 319 SVGs und 21 JSON-Dateien** (Commit `5cefeb1`). Frühere Deep-Research-Zahlen (393/32/46) sind **veraltet**. Unbelegte Aussagen, wonach 90 % der GLBs den Khronos-Validator bestanden oder echte Three.js-Ladetests bereits stattgefunden hätten, **sind keine bestätigten Ergebnisse**.

```bash
# Metadaten, 100+100 Konzepte, 12 Pilotpaare, PNG-Dateiköpfe und README-Links
node scripts/audit-asset-integrity.mjs
# Frühere einfache Binär-/Animationsstruktur-Prüfung
node scripts/check-nexus-pilot.mjs
# Offizielle glTF-Validator-Prüfung (Ergebnis erst nach Lauf gültig!)
(cd tools/validate && npm ci)
node tools/validate/validate-pilot.mjs
```

Der offizielle Validator schreibt `build/nexus-scout-validator-report.json` und meldet GLB-Fehler. **Nicht mit einem Browser-/Blender-/Android-Test verwechseln.** Die zugehörigen Actions laufen erst zuverlässig, wenn [Runner-Issue #9](https://github.com/Pierreg99/NexoMMORPG/issues/9) gelöst ist. Produktionsfreigaben bleiben bis dahin offen.

**[QA-Forschungsbericht](docs/RESEARCH_ASSET_QA.md)** · [12 Skin-Paar-Piloten](data/character-production-batch-01.json) · [JSON Schema](schemas/character-batch-v1.schema.json) · [CI-Runner-Triage](docs/CI_RUNNER_TRIAGE.md) · [Art-Pipeline](docs/CHARACTER_SKIN_PIPELINE.md)

## ⚖️ Rechte & Contributions

Bis eine Projektlizenz festgelegt wird, keine freie Wiederverwendung fremder Assets annehmen. Für jedes exportierte 3D-Modell und jede Textur muss die Herkunft/Verwendung geklärt werden. Keine exakten Kopien geschützter Karten- oder Franchise-Figuren; Skins sollen **rein kosmetisch** bleiben.

---

<div align="center"><sub>NEXO MMORPG · GLB / Character Skin / Worldbuilding Pre-Alpha · Stand: 22. Oktober 2026</sub></div>

### Runner-Allocation-Diagnose

Solange GitHub Actions **ohne ausgeführte Job-Steps** scheitert, unterscheidet die neue [Runner Allocation Probe](.github/workflows/runner-probe.yml) Infrastruktur-/Berechtigungsfehler von Codefehlern. [Triage und konkrete Log-Evidenz](docs/CI_RUNNER_TRIAGE.md). **PR #24 bleibt bis zu tatsächlichen Prüfergebnissen reviewpflichtig; kein blindes Auto-Merge.**


## Nexus Scout – QA-Gate #23

Der [Abnahmeplan für Desktop/Android/Blender/Khronos](docs/qa/NEXUS_SCOUT_ACCEPTANCE.md) enthält reproduzierbare Befehle, GPU-Evidenzfelder und die bekannten CI-Blocker. Ein echtes GPU-/Mobilgeräte-Pass-Ergebnis liegt noch nicht vor; die beiden Modelle bleiben **3D-Piloten, nicht game-ready**.


## Visueller Welt- und Asset-Atlas

Der [interaktive Asset Atlas](client/asset-atlas.html) verknüpft die bestehende SVG-Fantasykarte mit acht Konzeptregionen, ihren 2D-Kontaktbögen und dem GLB-Hauptkatalog. Vollständiger lokaler Start: `python3 -m http.server 8000` aus dem Repo-Root; danach `http://localhost:8000/client/asset-atlas.html`. Er lädt nur Repo-eigene Bilder und JSON-Daten, benötigt kein CDN und erzeugt keine fiktiven GPU-Testnachweise. `data/world-regions.json` dokumentiert die Marker als **Konzeptkoordinaten**, nicht als spielbare Level-Geometrie.
