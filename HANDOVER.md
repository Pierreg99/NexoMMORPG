# NexoMMORPG — Project Handover

**Stand: 22. Oktober 2026.** Die technische Grundlage ist ein Offline-WebGL-2-Prototyp; eine MMORPG-Livewelt existiert noch nicht.

## Was tatsächlich erstellt wurde

| Artefakt | Bestand | Qualität |
|---|---:|---|
| Full-Size-Skin-Konzepte | 100 | individuelle 2D-SVG-Konzeptgrafiken |
| Mini-/Chibi-Skin-Konzepte | 100 | individuelle zugeordnete 2D-SVG-Konzeptgrafiken |
| Kollektionstafeln | 10 | SVG-Übersichten à 10 Skinpaare |
| Gesamtübersicht | 1 | SVG-Visualisierung von 100 Paaren |
| Katalog | JSON und CSV | 100 Datensätze inkl. mini, Prompts, Farben, Regionen, Pfaden |
| Modeling-Reference-Konzeptblätter | **74 + 9 Kontaktbögen** | 2D-Designreferenz für die 3D-Pipeline (SVG + PNG), **keine 3D-Modelle** |
| Briefs zur Konzeptkunst | 9 JSON | `data/concept-art/brief-<groupId>.json`, Datenvertrag und Quelle der Wahrheit |
| GLB-Modelle | **2** | generische prozedurale Box-Blockouts mit 7 Gelenken und Idle/Walk/Run-Clipnamen |
| **Individuelle game-ready 3D-Skin-GLBs** | **0** | **nicht erstellt** |

Die GLB-Blockouts sind technische glTF-2.0-Testobjekte und wurden noch **nicht** mit einem externen Validator oder im echten 3D-Browserviewer überprüft. Der WebGL-Prototyp enthält derzeit nur vier umschaltbare Farbskins und **lädt diese neuen Assets noch nicht**.

## Übergabeartefakte

- [README](README.md) mit Visualisierungsindex und Startanleitung.
- [JSON-Katalog](data/character-skins-v1.json), [CSV-Export](data/character-skins-v1.csv).
- [200 SVG-Einzelkonzepte](assets/characters/skins/), [10 Kontaktbögen](assets/characters/contact-sheets/) und [Gesamtindex](assets/characters/skin-100-mini-100-overview.svg).
- [Zwei GLB-Testmodelle](assets/characters/base/) und [Generator](scripts/generate-blockout-glb.mjs).
- [Konzeptkarten-Index](assets/models/concepts/README.md) (74 Modeling-Reference-Blätter + 9 Kontaktbögen), [Stilvertrag](docs/CONCEPT_ART_STYLE.md) und [Briefs](data/concept-art/README.md).
- [Skin Factory](docs/SKIN_FACTORY.md), [Entwickler-Handoff](HANDOFF.md), [Roadmap](docs/ROADMAP_2026-10-22.md).

## Prüfkommandos

```bash
node scripts/check-client.mjs
node --test scripts/test-client.mjs
node scripts/check-skin-factory.mjs
node scripts/check-concept-art.mjs
node scripts/build-concept-index.mjs --check
```

`check-concept-art.mjs` prüft Brief, SVG, PNG-Vorschau, Palette und Metadaten der Konzeptkarten;
`build-concept-index.mjs --check` vergleicht den generierten Index mit dem Stand im Repository.

## Nächste Schritte

1. P0 verifizieren: CI-Runner-Problem [#9](https://github.com/Pierreg99/NexoMMORPG/issues/9), echte Desktop-/Android-WebGL-Tests.
2. Beide Blockouts mit **Khronos glTF Validator**, Three.js GLTFLoader und AnimationMixer testen.
3. Ein wirklich ausmodelliertes Humanoid-Masterrig und eine Mini-/Chibi-Variante in Blender erstellen.
4. 12 Full-/Mini-Paare als Produktionspiloten fertigstellen und Qualität/GPU-Ressourcen messen.
5. Danach übrige 88 Paare in Chargen herstellen; IDs bleiben stabil und kosmetische Skins verändern keine Stats/Hitboxen.

Weitere technische Aufgaben: [Client #1](https://github.com/Pierreg99/NexoMMORPG/issues/1), [Avatar #7](https://github.com/Pierreg99/NexoMMORPG/issues/7), [erster Drache #3](https://github.com/Pierreg99/NexoMMORPG/issues/3).

**Keine Gleichsetzung von Designkonzepten mit modellierten 3D-Skins.** Die separat gestartete Deep Research ist nicht automatisch als Abschlussbericht im Repository verfügbar. Rechte an fremden Texturen/Designreferenzen vor kommerzieller Veröffentlichung prüfen.
