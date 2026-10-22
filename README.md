<div align="center">

# 🐉 NEXO MMORPG

**Explore the Nexus · Befriend Dragons · Master the Elements**

*Ein geplantes Fantasy-Online-Rollenspiel mit sammelbaren Drachen, kooperativer Erkundung und einer lebendigen elementaren Welt.*

![Nexo Weltkarte – Konzept](assets/world/nexo-world-map.svg)

[![Status](https://img.shields.io/badge/Status-Concept%20%2F%20Preproduction-8b5cf6)](docs/ROADMAP.md)
[![Assets](https://img.shields.io/badge/3D-GLB%20%2F%20glTF%202.0-00c8da)](docs/ASSET_PIPELINE.md)
[![Dragons](https://img.shields.io/badge/Bestiary-9%20Concepts-ff5f8f)](docs/DRAGON_BESTIARY.md)
[![Roadmap](https://img.shields.io/badge/Roadmap-6%20Phases-69ca9d)](docs/ROADMAP.md)

[🗺️ Weltkarte](docs/WORLD_MAP.md) · [🐲 Drachenkodex](docs/DRAGON_BESTIARY.md) · [🚀 Roadmap](docs/ROADMAP.md) · [🎨 3D-Pipeline](docs/ASSET_PIPELINE.md) · [🏗️ Architektur](docs/ARCHITECTURE.md)

</div>

> **Projektstatus: Offline-WebGL-Prototyp / Preproduction.** Bewegung, Orbit-Kamera, Touch-Steuerung und vier kosmetische Farbskins sind implementiert. Animierte GLB-Modelle, Kampf, Quests und Multiplayer sind noch geplant. Weltkarte und Charaktergrafiken sind Konzeptentwürfe.

## 🌌 Die Vision

Ein überschaubares erstes Abenteuer im **Auralis-Becken** wächst schrittweise zu einer kooperativen Online-Welt. Spieler erkunden elementare Biome, schließen Quests ab, gewinnen das Vertrauen von Drachen und kämpfen gemeinsam gegen Weltbosse. Der **Nexus** verbindet Regionen und die Geschichte ihrer Kreaturen.

### 🎮 Geplante Kernfeatures

| System | MVP / Vertical Slice | Spätere Ausbaustufe |
|---|---|---|
| 🌍 Welt | Eine begehbare Region, ein Dorf, ein Dungeon | Weitere Biome, Weltbosse, Events |
| 🐉 Kreaturen | 2 Drachenkonzepte, 1 GLB-Prototyp | 8 Drachen + 1 Phönix, Evolution, Mounts |
| ⚔️ Kampf | Ausweichen, Basisangriff, 2 Fähigkeiten | Elementkombos, Gruppen-Bosse, PvE-Balancing |
| 🤝 Online | Zunächst lokal, danach 2–4 Spieler | Persistente Instanzen, Gilden, Handel |
| 🎒 Fortschritt | Inventar-Skelett, Beute, Quest-Prototyp | Crafting, Sammelbuch, Talentbäume |
| 🔥 Magie | Emissive Materialien + einfache Partikel | Animierte Wasser-, Feuer-, Frost-VFX |

## 🎨 Charakter-Skins – Originalentwürfe

![NexoMMORPG – vier originale 2D-Charakterentwürfe](assets/characters/skin-concepts.svg)

**Konzeptgrafik, keine 3D-/GLB-Datei.** Vier kosmetische Farbvarianten sind bereits im WebGL-Prototyp umschaltbar. [12 Skin-Ideen und Forschungszwischenstand](docs/RESEARCH_AVATARS_2026-10-22.md) · [GLB-Assetvertrag](docs/AVATAR_GLB_CONTRACT.md) · [Skin-Katalog](data/character-skins.json).

## 🧬 100 Charakter-Skins + 100 Mini-Skins — Designkatalog

![100 Full-Skins mit zugeordneten Mini-Skins: 2D-Index](assets/characters/skin-100-mini-100-overview.svg)

| Asset | Zahl | Verifizierter Entwicklungsstand |
|---|---:|---|
| Einzelne Full-Size-Konzepte | **100 SVGs** | 2D-Konzeptskizzen |
| Zugeordnete Mini-/Chibi-Konzepte | **100 SVGs** | 2D-Konzeptskizzen |
| Kollektionsboards | **10 SVGs** | jeweils 10 Skinpaare |
| Technische Rig-GLB-Blockouts | **2 GLBs** | einfaches 7-Joint-Boxmodell für Full + Mini mit Idle/Walk/Run-Clipnamen |
| Fertige individuelle 3D-Skins | **0** | echtes Modelling, Animation, Validator und Runtime-Integration stehen aus |

[100er JSON-Katalog](data/character-skins-v1.json) · [CSV-Index](data/character-skins-v1.csv) · [Skin Factory](docs/SKIN_FACTORY.md) · [aktuelle Roadmap ab 22.10.2026](docs/ROADMAP_2026-10-22.md) · [HANDOVER](HANDOVER.md) · [HANDOFF](HANDOFF.md)

**GLB-Blockouts:** [Humanoid](assets/characters/base/nexo-humanoid-v1-blockout.glb) · [Mini](assets/characters/base/nexo-mini-v1-blockout.glb). Diese Binärdateien sind **nicht im Client geladen oder in Blender/Khronos Validator freigegeben**.

## 🖼️ PNG-Übersichten für 100 Full- und 100 Mini-Skins

![Full-Skin-PNG-Atlas – 100 Charaktervorschauen](assets/characters/previews/png/nexo-full-100-atlas.png)
![Mini-Skin-PNG-Atlas – 100 Chibi-Vorschauen](assets/characters/previews/png/nexo-mini-100-atlas.png)

Zusätzlich: [Humanoid-Blockout-Illustration](assets/characters/base/previews/nexo-humanoid-blockout-illustration.png) und [Mini-Blockout-Illustration](assets/characters/base/previews/nexo-mini-blockout-illustration.png). **Wichtig:** Die vier PNG-Dateien sind stilisierte 2D-Illustrationsvorschauen, *keine* aus den GLB-Dateien gerenderten Screenshots und *keine* 200 fertigen 3D-Skins. [PNG-Manifest und Herkunft](docs/PNG_PREVIEWS.md).

## 🧭 Modeling-Reference — 74 Konzeptblätter für die 3D-Pipeline

![Kontaktbogen des Kreaturenpakets](assets/models/concepts/batch-nexo-creatures-contact-sheet.png)

**2D-Modellierungs-Referenz, keine 3D-Dateien.** Unter `assets/models/concepts/` liegen **74 Konzeptblätter in 9 Gruppen** — jeweils als SVG-Quelle mit PNG-Vorschau (420 × 620) — dazu **9 Kontaktbögen** als SVG und PNG (1600 × 740). Die Blätter liefern Silhouette, Massenverteilung, Farblogik und Clip-Liste als **Designeingabe für das Modelling in Blender**; sie sind **keine GLBs, keine Texturen und kein Gameplay**. Der Bestand an spielbaren 3D-Skins bleibt bei **0** — die 10 GLBs in `assets/models/` sind prozedurale Platzhalter.

| Gruppe | Region | Element | Konzepte | Kontaktbogen |
|---|---|---|---:|---|
| `auralis-nexus-origins` | Auralis Basin | Nexus | 8 | [SVG](assets/models/concepts/batch-auralis-nexus-origins-contact-sheet.svg) · [PNG](assets/models/concepts/batch-auralis-nexus-origins-contact-sheet.png) |
| `celestial-reaches` | Celestial Reaches | Astral | 8 | [SVG](assets/models/concepts/batch-celestial-reaches-contact-sheet.svg) · [PNG](assets/models/concepts/batch-celestial-reaches-contact-sheet.png) |
| `emberforge-embers` | Emberforge Range | Feuer | 8 | [SVG](assets/models/concepts/batch-emberforge-embers-contact-sheet.svg) · [PNG](assets/models/concepts/batch-emberforge-embers-contact-sheet.png) |
| `frostspire-peaks` | Frostspire Peaks | Frost | 8 | [SVG](assets/models/concepts/batch-frostspire-peaks-contact-sheet.svg) · [PNG](assets/models/concepts/batch-frostspire-peaks-contact-sheet.png) |
| `nexo-creatures` | Nexo (mehrere Elemente) | Multi | 10 | [SVG](assets/models/concepts/batch-nexo-creatures-contact-sheet.svg) · [PNG](assets/models/concepts/batch-nexo-creatures-contact-sheet.png) |
| `sunscar-expanse` | Sunscar Expanse | Sturm | 8 | [SVG](assets/models/concepts/batch-sunscar-expanse-contact-sheet.svg) · [PNG](assets/models/concepts/batch-sunscar-expanse-contact-sheet.png) |
| `tideglass-tides` | Tideglass Isles | Wasser | 8 | [SVG](assets/models/concepts/batch-tideglass-tides-contact-sheet.svg) · [PNG](assets/models/concepts/batch-tideglass-tides-contact-sheet.png) |
| `umbral-mire` | Umbral Mire | Schatten | 8 | [SVG](assets/models/concepts/batch-umbral-mire-contact-sheet.svg) · [PNG](assets/models/concepts/batch-umbral-mire-contact-sheet.png) |
| `verdant-canopy` | Verdant Canopy | Natur | 8 | [SVG](assets/models/concepts/batch-verdant-canopy-contact-sheet.svg) · [PNG](assets/models/concepts/batch-verdant-canopy-contact-sheet.png) |

[Stilvertrag und Blattvertrag](docs/CONCEPT_ART_STYLE.md) · [Index aller 74 Blätter](assets/models/concepts/README.md) · [Datenvertrag: Briefs](data/concept-art/README.md) · [Prüfung](scripts/check-concept-art.mjs) · [Pipeline](docs/ASSET_PIPELINE.md)

## 🗺️ Welt von Nexo

![Schematische Weltkarte von Nexo](assets/world/nexo-world-map.svg)

**Kartentyp:** Visueller Worldbuilding-Entwurf. Positionen, Wege, Größen und Gebietsgrenzen sind noch **nicht** final. Die spielbare Startregion ist **Auralis Basin**.

| Region | Element | Geplanter Schwerpunkt |
|---|---|---|
| Auralis Basin | Nexus | Startgebiet, Hub, Tutorials |
| Tideglass Isles | Wasser | Wasserdrachen, Küstentempel |
| Emberforge Range | Feuer | Vulkan, Phönix-Event |
| Frostspire Peaks | Eis | Frostwyrm-Ruinen |
| Verdant Canopy | Natur | Drachenhain |
| Umbral Mire | Schatten | Verderbnis-Dungeon |
| Sunscar Expanse | Sturm | Blitzjäger, Wüstenkarawanen |
| Celestial Reaches | Astral | Endgame-Raid, uralter Wächter |

Mehr Details: **[World Map & Biome Design](docs/WORLD_MAP.md)**.

## 🐲 Bestiarium – erste neun Konzepte

| Kreatur | Element | Biome | Rolle |
|---|---|---|---|
| **Neralyth, Tideweaver** | 💧 Wasser | Tideglass Isles | Support / Control |
| **Pyrax, Ashwing** | 🔥 Feuer | Emberforge Range | Burst / Bruiser |
| **Cryovar, Frosthorn** | ❄️ Eis | Frostspire Peaks | Tank / Slow |
| **Sylvara, Rootkeeper** | 🌿 Natur | Verdant Canopy | Healer / Zone |
| **Nocthyr, Duskscale** | 🌑 Schatten | Umbral Mire | Assassin / Debuff |
| **Voltaryn, Stormpiercer** | ⚡ Sturm | Sunscar Expanse | Mobility / Burst |
| **Astraeon, Starwarden** | ✨ Astral | Celestial Reaches | Legendary Boss |
| **Terragon, Stoneback** | 🪨 Erde | Auralis Basin | Guardian / Mount |
| **Nyxflame, Neon Phoenix** | 💗 Seelenfeuer | Emberforge Range | Mythic aerial companion |

**Nyxflame** ist ausdrücklich ein Phönix, kein Drache. **Neralyth** greift das türkis-violette Wasserdrachen-Design auf; **Nyxflame** die schwarz-pinke Feuerphönix-Referenz. Namen und Mechaniken sind Arbeitstitel. [Vollständiger Drachenkodex →](docs/DRAGON_BESTIARY.md)

## 🧭 Entwicklungsfahrplan

```mermaid
flowchart TD
  P0["P0 · Foundation"] --> P1["P1 · Playable Slice"]
  P1 --> P2["P2 · Online Prototype"]
  P2 --> P3["P3 · Dragon Systems"]
  P3 --> P4["P4 · Content Alpha"]
  P4 --> P5["P5 · Closed Beta"]
```

**Erster spielbarer Beweis:** Charakter in Auralis bewegen → Drachen-GLB laden → eine Begegnung bestreiten → Loot erhalten → Spielzustand lokal speichern. Kein MMO-Branding ohne messbaren Multiplayer-Prototyp. [Roadmap mit Definition of Done →](docs/ROADMAP.md)

## 🧩 Tech-Stack und geplante Erweiterungen

| Bereich | Empfehlung | Entscheidung |
|---|---|---|
| Browser-Client | TypeScript, Vite, Three.js | **Vorschlag**; mit P0-Prototyp validieren |
| 3D/Animation | Blender → glTF 2.0 / GLB | **Vorschlag** |
| Physik | Rapier JS | **Vorschlag** |
| API / Netzwerk | Node.js, Fastify, WebSocket | **Vorschlag** |
| Persistenz | PostgreSQL | **Vorschlag, erst nach P2** |
| Tests | Node.js Syntax-, Daten- und Runtime-Smoke-Tests | **Implementiert**; Browser-/GPU-Test offen |
| CI | GitHub Actions | **Syntax-/Skin-/Runtime-Smoke-Tests; Runner-Blocker #9 offen** |

```mermaid
flowchart TD
  A["Concept / Model Sheet"] --> B["Blender Mesh + UV + Rig"]
  B --> C["GLB Validator + LOD + Animations"]
  C --> D["Three.js Prototype"]
  D --> E["Local Combat + Quest Slice"]
  E --> F["Authoritative Server"]
  F --> G["Persistence + Instancing"]
  G --> H["Co-op / MMORPG Expansion"]
```

**Aktueller Stand:** Ein eigenständig startbarer WebGL-2-Browserprototyp liegt unter [`client/index.html`](client/index.html). Das ist noch kein installierbarer Produktions-Build; nur zwei generische GLB-Blockouts vorhanden; noch keine fertigen Charakter-GLB-Assets integriert.

## 🛠️ Projektstruktur

```text
NexoMMORPG/
├─ README.md                    # Vision / Einstieg
├─ assets/world/
│  └─ nexo-world-map.svg       # konzeptionelle Regionskarte
├─ client/index.html            # Offline-WebGL-2-Prototyp
├─ scripts/                     # Syntax-, Daten- und Runtime-Smoke-Tests
├─ data/
│  └─ dragons.json             # Design-Datensätze (kein Gameplay-Code)
├─ docs/
│  ├─ ROADMAP.md
│  ├─ WORLD_MAP.md
│  ├─ DRAGON_BESTIARY.md
│  ├─ ASSET_PIPELINE.md
│  ├─ ARCHITECTURE.md
│  └─ RESEARCH_NOTES.md
└─ .github/ISSUE_TEMPLATE/
   └─ feature_request.yml
```

Der Client ist vorhanden; ein Multiplayer-Server ist noch nicht implementiert.

## ✅ Nächster konkreter Schritt

**P0:** CI-Runner-Blocker [#9](https://github.com/Pierreg99/NexoMMORPG/issues/9) klären und Desktop-/Android-Browsertests dokumentieren. Danach den Client modularisieren und GLTFLoader samt erstem animiertem GLB integrieren. [Übergabe und Validierung](docs/HANDOFF.md).

Lokale Prüfungen (Repository-Root, Node.js 22+):

```bash
node scripts/check-client.mjs
node --test scripts/test-client.mjs
node scripts/check-skin-factory.mjs
node scripts/check-concept-art.mjs
node scripts/build-concept-index.mjs --check
```

Die Runtime-Tests verwenden DOM-/WebGL-Testdoubles. Sie prüfen die Ausführung, ersetzen aber keinen echten Browser-/GPU-Test.

## 🤝 Contribution & Rechte

Bis eine Projektlizenz ausgewählt ist, **kein** automatisches Recht zur Wiederverwendung oder Weiterverteilung ableiten. Für generierte, gekaufte oder fremde 3D-Assets Herkunft, Nutzungsrechte, Referenzen und zulässige Spiel-/Weitervertriebsnutzung prüfen. Keine fremden Sammelkartenmotive oder geschützten Figuren 1:1 übernehmen. Die hier entworfenen Kreaturen sollen eigenständige Designs werden.

**Quellen / technische Standards:** [Khronos glTF 2.0](https://registry.khronos.org/glTF/) · [Three.js GLTFLoader](https://threejs.org/docs/pages/GLTFLoader.html) · [OWASP WebSocket Security](https://cheatsheetseries.owasp.org/cheatsheets/WebSocket_Security_Cheat_Sheet.html).

---

<div align="center"><sub>NEXO MMORPG • Worldbuilding and technical preproduction blueprint • 2026</sub></div>


## 🎮 Playable WebGL Prototype – gestartet am 22.10.2026

> **Neu:** Ein lokaler, installationsfreier 3D-Client befindet sich unter **[`client/index.html`](client/index.html)**. Der Browser zeigt ein Auralis-Blockout mit steuerbarem Prototyp-Avatar, Orbit-Kamera, Sprint, Touch-Steuerung und vier umschaltbaren Charakter-Farbskins. Er ist **keine vollständige MMO-/GLB-Implementation**.

**Sofortstart:** `client/index.html` in einem Browser mit WebGL 2 öffnen. Alternativ im Repository-Root `python3 -m http.server 8000` ausführen und `http://localhost:8000/client/` besuchen.

**Controls:** WASD / Pfeiltasten → Bewegen · Shift → Sprint · Maus ziehen → Kamera · Rad → Zoom. **Noch nicht implementiert:** authentische Drachen-GLB-Assets, geriggte Avatare, persistente Quests und Multiplayer.

[📍 Roadmap: Start heute](docs/START_TODAY.md) · [👤 Character Skins Research](docs/CHARACTER_SKINS.md) · [⚙️ ADR-001 Client](docs/ADR-001-client.md)

