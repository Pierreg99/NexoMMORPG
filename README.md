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

[**Interaktiver Asset Atlas**](client/asset-atlas.html) · [**GLB-Testlevel**](client/play-glb.html) · [**Blockout-Archiv**](client/blockout.html) · [**3D-Modellviewer**](client/models-viewer.html) · [**Interaktive Präsentation**](client/presentation/index.html) · [**Aktuelle Roadmap**](docs/ROADMAP_2026-10-22.md)

</div>

> **Projektstand · 23.10.2026:** Das Repository enthält einen Offline-WebGL-Blockout und einen separaten Three.js-GLB-Testlevel. Der Hauptkatalog führt **40 Modelle**; insgesamt liegen **44 GLB-Dateien** im Repository: 40 Katalogmodelle, zwei generische Rig-Blockouts und zwei Nexus-Scout-Piloten. Die **100 Full- und 100 Mini-Skins sind 2D-Konzepte**; keines der Paare ist als 3D-Produktionsskin freigegeben. Der lokale Auralis-Loop enthält Baumkollision, Quest, Loot und einen versionierten Spielstand. Kampf, Multiplayer und Backend fehlen. GitHub Actions ist nicht grün; echte Desktop-, Android- und GPU-Tests stehen noch aus.

## 🎮 Schnellstart – drei Wege ins Spiel

```bash
git clone https://github.com/Pierreg99/NexoMMORPG.git
cd NexoMMORPG
python3 -m http.server 8000
```

Öffne im Browser:

| Einstieg | Link lokal | Status / Abhängigkeiten |
|---|---|---|
| **Auralis · Standardstart** | [`/client/`](client/index.html) | Bewegung mit Baumkollision, lokale Quest/Loot/Save; Lokale Module/Assets; Headless-Questtest bestanden, Hardware-QA offen |
| **Blockout-Archiv** | [`/client/blockout.html`](client/blockout.html) | Startregion als Geometrie-Blockout, 4 Farbpresets, ohne CDN |
| **GLB-Modellviewer** | [`/client/models-viewer.html?model=neralyth`](client/models-viewer.html?model=neralyth) | 42 Modelle inkl. Piloten, gemeinsame PBR-Darstellung, Qualitätsstufen; ohne CDN |
| **Projektpräsentation** | [`/client/presentation/`](client/presentation/index.html) | Regionenkarten, Trailer-/Konzeptseiten; kein Gameplay |

Ersetze die Pfade vor dem Link durch `http://localhost:8000`, zum Beispiel **`http://localhost:8000/client/play-glb.html`**. Der GLB-Testlevel lädt alle Module und Assets lokal. **Hardware-/Android-/GPU-Lauftest und CI bleiben offene Gates**. Ein `file://`-Aufruf ist für GLB und ES-Module ungeeignet.

### Steuerung

| Taste | Funktion |
|---|---|
| **W A S D** / Pfeile | Bewegung im Auralis-Testlevel |
| **Shift** | Sprint |
| **E** | Mit Drache oder Nexus-Splitter interagieren |
| Maus ziehen / Touch | Orbit-Kamera |
| Touch-Pad | Richtungstasten und E auf Mobilgeräten |

Der GLB-Testlevel lädt Avatare und Kreaturen aus dem Hauptmodellkatalog; die zwei Nexus-Scout-Piloten kommen zusätzlich aus `data/character-pilot-models.json`. Der lokale Loop bietet Baumkollision, die Quest **Erster Kontakt**, drei Nexus-Splitter, eine einmalige Belohnung von 25 Essenz und einen versionierten Spielstand mit Reset. Kampf und Multiplayer bleiben offen.

## ✨ Nexus Scout: erstes 3D-Pilotpaar

Als erster Modellierungs-Pilot liegen zwei eigenständige, geriggte 3D-Modelle vor: Full und Mini mit jeweils **16 Gelenken, 10 PBR-Materialien sowie Idle-, Walk- und Run-Animationen**. Die Mini-Version hat eigene Proportionen. Beide Modelle sind über `data/character-pilot-models.json` im Auralis-Testlevel auswählbar.

**[▶ Nexus Scout Full in Auralis starten](client/play-glb.html?avatar=nexus-scout-full-pilot&dragon=neralyth)** · **[▶ Chibi-Mini starten](client/play-glb.html?avatar=nexus-scout-mini-pilot&dragon=neralyth)** · [GLB-Produktionsbericht](docs/NEXUS_SCOUT_PILOT.md)

Die beiden GLBs sind technische Piloten, keine freigegebenen *game-ready*-Skins. Beide regenerierten Piloten bestehen den Khronos-Validator mit E0/W0 und die Headless-Browserprüfung. Blender, physische Desktop-/Android-Geräte, GPU-Performance sowie Art- und Rechtefreigabe stehen noch aus. Die 100 Full-/Mini-Skinpaare bleiben 2D-Konzepte; keines ist als individuelles GLB-Outfit produziert. [Abnahmeplan für Desktop, Android, Blender und Khronos](docs/qa/NEXUS_SCOUT_ACCEPTANCE.md).

### Auralis — neue Grafik und Steuerung

Eine gemeinsame HDR-Render-Pipeline für Spiel und Materialstudio ergänzt **SSAO, Bloom, ACES, Schatten und Himmelsreflexionen**. Elf fotografische PBR-Texturen, dichtere Nadelvegetation, Farne, ein See und vier Licht-/Wetterstimmungen verbessern die Umgebung. Alle geladenen Figuren und Drachen erhalten materialabhängige Schuppen-, Stoff-, Haut- und Metalldetails; auch ältere GLBs ohne UVs werden unterstützt. **Cinematic**, **Ausgewogen** und **Performance · Mobil** lassen sich direkt wählen und werden gespeichert. **H** aktiviert den Fotomodus, **Esc** zeigt das HUD wieder. Das Spiel und der Viewer benötigen kein CDN.

[Grafikdetails und Qualitätsprofile](docs/AURALIS_GRAPHICS.md) · [CC0-Texturquellen](assets/textures/auralis/README.md) · [Gameplay-QA](docs/qa/AURALIS_SOLO_SLICE.md). Die bestehenden Charakter-/Drachenmodelle bleiben stilisierte Piloten; vollständig fotorealistische Figuren sind noch ein eigener Produktionsschritt.

## 🐲 Modelle: von Konzept zur GLB

<div align="center">

| Neralyth · Wasserdrache | Nyxflame · Phönix | Nexo Explorer · Avatar |
|:---:|:---:|:---:|
| ![Wasserdrache GLB-Vorschau](assets/models/previews/neralyth.png) | ![Nyxflame GLB-Vorschau](assets/models/previews/nyxflame.png) | ![Spieler-Avatar-Vorschau](assets/models/previews/nexo-explorer-01.png) |
| [GLB](assets/models/neralyth.glb) | [GLB](assets/models/nyxflame.glb) | [GLB](assets/models/nexo-explorer-01.glb) |

</div>

Der Hauptkatalog enthält **40 Modelle**: Avatare, Drachen, weitere Kreaturen, Mounts, Fauna, Props und ein Item. Im Repository liegen insgesamt **44 GLB-Dateien** — 40 Katalogmodelle, zwei generische Rig-Blockouts und die zwei Nexus-Scout-Piloten. Die Vorschaubilder sind generierte Modellbilder; sie ersetzen keinen Browser-, Blender- oder Android-Test.

[Alle Modelleinträge](assets/models/catalog.json) · [Technischer Viewer](client/models-viewer.html) · [GLB-Vertrag](docs/AVATAR_GLB_CONTRACT.md) · [Blender-/Validator-Pipeline](docs/ASSET_PIPELINE.md)

<details>
<summary><b>Was die 3D-Pipeline bereits leistet – und welche Gates fehlen</b></summary>

- Bestehende glTF-/GLB-Dateien, Rig- und Clipnamen sowie Export-/Validierungsskripte.
- Modellviewer mit wählbaren Katalogeinträgen und Animationsclips.
- GLB-Testlevel mit Kamera, Bewegung, Baumkollision, lokaler Quest, Loot und Save.
- Noch nachzuweisen: ein grüner GitHub-Actions-Lauf, echte Desktop-/Android-Screenshots, stabile Performance, Character Skin-Switch mit GLB-Outfits, zuverlässige Animationen sowie Kampf- und Multiplayer-Logik. Quest/Loot/Save benötigen weiterhin Geräteabnahme.
- Blender-/glTF-Validator-Ergebnisse aus automatisch erzeugten JSON-Reports sind **nicht** gleichbedeutend mit einer unabhängigen aktuellen Freigabe aller Modelle.

</details>

## 🎨 100 Full- und 100 Mini-Skin-Konzepte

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

Der [interaktive Asset Atlas](client/asset-atlas.html) verbindet die Karte mit acht Konzeptregionen und dem Modellkatalog. Die Marker aus `data/world-regions.json` sind Konzeptkoordinaten, keine spielbare Level-Geometrie. Der Atlas verwendet Repository-Assets und benötigt kein CDN.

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

**Nächste Prioritäten:** (1) Runner-/CI-Problem [#9](https://github.com/Pierreg99/NexoMMORPG/issues/9), (2) den neuen Solo-Loop samt GLBs auf Desktop und Android real prüfen, (3) ein tatsächliches Full-/Mini-Skinpaar integrieren. Quest, Loot, Kollision und lokaler Save sind im Quellcode umgesetzt, die Geräteabnahme bleibt offen. [Datierte Roadmap](docs/ROADMAP_2026-10-22.md).

## 🛠️ Entwicklung, Tests und Grenzen

```bash
node scripts/check-client.mjs
node --test scripts/test-client.mjs
node --test scripts/test-glb-playground.mjs
node --test scripts/test-auralis-slice.mjs
node --test scripts/test-graphics.mjs
node scripts/check-skin-factory.mjs
node scripts/check-png-previews.mjs
```

Diese Befehle prüfen lokale Struktur und Logik; sie belegen weder fehlerfreie GLB-Semantik noch GPU-Darstellung oder Geräte-Performance. Die Modellpipeline und weitere Prüfschritte stehen im [Build-Workflow](.github/workflows/build-models.yml) und beim [Viewer-Smoke](tools/validate/viewer-smoke.mjs). GitHub Actions ist derzeit nicht grün; [Issue #9](https://github.com/Pierreg99/NexoMMORPG/issues/9) und die [Runner-Triage](docs/CI_RUNNER_TRIAGE.md) dokumentieren den CI-Blocker. Die [Runner-Probe](.github/workflows/runner-probe.yml) hilft, fehlende Runner-Zuteilung von Testfehlern zu unterscheiden.

**Technologie:** bestehender Vanilla-WebGL-Offline-Prototyp; neuer Three.js-GLB-Testlevel mit lokalem Runtime-Bestand; Blender- und glTF-Pipeline für die Assetproduktion. Ein finaler Produktions-Stack samt Backend wurde noch nicht verbindlich umgesetzt.

**Dokumentation:** [3D Testlevel](docs/PLAYABLE_GLB_CLIENT.md) · [Architektur](docs/ARCHITECTURE.md) · [Handover](HANDOVER.md) · [Engineering-Handoff](HANDOFF.md) · [Roadmap](docs/ROADMAP_2026-10-22.md) · [Concept Art](docs/CONCEPT_ART_STYLE.md).

## 🔬 Forschung, Asset-Audit und unabhängige QA

Ein Inventurlauf auf Commit `5cefeb1` erfasste **589 Dateien, 44 GLBs, 139 PNGs, 319 SVGs und 21 JSON-Dateien**, darunter 40 Modelle im Hauptkatalog. Das ist ein datierter Audit-Snapshot, keine laufend aktualisierte Gesamtzählung. Frühere Deep-Research-Zahlen (393/32/46) sind **veraltet**. Unbelegte Aussagen, wonach 90 % der GLBs den Khronos-Validator bestanden oder echte Three.js-Ladetests stattgefunden hätten, sind **keine bestätigten Ergebnisse**.

```bash
# Metadaten, 100+100 Konzepte, 12 Pilotpaare, PNG-Dateiköpfe und README-Links
node scripts/audit-asset-integrity.mjs
# Binärer GLB2-Strukturvertrag der Full-/Mini-Piloten; erzeugt einen JSON-Bericht
node scripts/check-nexus-pilot.mjs
# Offizielle glTF-Validator-Prüfung (Ergebnis erst nach Lauf gültig!)
(cd tools/validate && npm ci)
node tools/validate/validate-pilot.mjs
```

Der Khronos-Validator schreibt `build/nexus-scout-validator-report.json`; der binäre Strukturcheck erzeugt `build/nexus-scout-binary-audit.json`. Beide Berichte ersetzen keinen Browser-, Blender- oder Android-Test. Produktionsfreigaben bleiben offen, bis die Prüfschritte tatsächlich bestanden und belegt sind.

**[QA-Forschungsbericht](docs/RESEARCH_ASSET_QA.md)** · [12 Skin-Paar-Piloten](data/character-production-batch-01.json) · [JSON Schema](schemas/character-batch-v1.schema.json) · [CI-Runner-Triage](docs/CI_RUNNER_TRIAGE.md) · [Art-Pipeline](docs/CHARACTER_SKIN_PIPELINE.md)

## ⚖️ Rechte & Contributions

Bis eine Projektlizenz festgelegt wird, keine freie Wiederverwendung fremder Assets annehmen. Für jedes exportierte 3D-Modell und jede Textur muss die Herkunft/Verwendung geklärt werden. Keine exakten Kopien geschützter Karten- oder Franchise-Figuren; Skins sollen **rein kosmetisch** bleiben.

---

<div align="center"><sub>NEXO MMORPG · GLB / Character Skin / Worldbuilding Pre-Alpha · Stand: 22. Oktober 2026</sub></div>
