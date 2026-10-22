# 📍 Start heute – Donnerstag, 22.10.2026

## Heute begonnen

1. **P0 / Issue #1**: Der erste eigenständig startbare 3D-Client ist als **Vanilla-WebGL-2-Prototyp ohne Installationsabhängigkeiten** vorbereitet: Auralis-Blockout, Kamera, WASD, Sprint, mobile Touch-Tasten und 4 umschaltbare prozedurale Avatar-Farbskins.
2. **Character Research**: Designziele, 4 Skin-Konzepte, Materialvarianten, rig-basierte Slots, GLB-Runtime-Strategie in [CHARACTER_SKINS.md](CHARACTER_SKINS.md).
3. **Plan geändert**: Der frühe Prototyp nutzt nicht sofort Three.js, damit ein echter Start ohne npm/Internet möglich ist. Eine Three.js/Vite-Migration und GLTFLoader-Integration wird **nach Validierung** als nächste Iteration empfohlen.

## Startanleitung

### Option A – ohne Installation

`client/index.html` lokal mit einem **WebGL-2-fähigen Desktop-Browser** öffnen. Kein Build-Schritt und kein Netzwerk erforderlich.

### Option B – mit lokalem Entwicklungsserver

Vom Repository-Root aus:

```bash
python3 -m http.server 8000
```

Dann `http://localhost:8000/client/` aufrufen.

**Steuerung:** WASD/Pfeiltasten für Bewegung, Shift zum Sprinten, Maus ziehen zum Orbit, Rad zum Zoom, Skin-Auswahl links unten. Auf Mobilgeräten werden Steuerpfeile angezeigt.

## Einschränkungen (wichtig!)

- Das ist **ein WebGL-Blockout, noch kein MMORPG**.
- Die Avatarfigur besteht aus Grundkörpern. Es gibt weder importierte GLB-Skins noch Quests, Inventar, NPC-AI, Server oder echte Multiplayer-Verbindungen.
- Der Projektstart ist dokumentiert; Browser-/Device-Testmatrix und CI sind nachzuführen.
- Weltkarte, Bestiarium und Skin-Farben sind **Konzept**, keine garantierten Gameplay-Inhalte.

## P0 – nächste sieben Arbeitsschritte

| Reihenfolge | Aufgabe | Abnahme |
|---|---|---|
| 1 | Client im Browser auf Desktop und Android prüfen | Figur, Gelände, UI sichtbar |
| 2 | WebGL-Fallback und Resize prüfen | korrekte Fehlermeldung, kein verzerrtes Bild |
| 3 | Tests/CI definieren | mind. Browser-Smoke-Test und Lint grün |
| 4 | ADR Three.js vs Vanilla WebGL finalisieren | dokumentierte Entscheidung |
| 5 | Canvas-Prototyp auf modularen Client umbauen | Szene/Renderer/Input/Avatar getrennt |
| 6 | GLTFLoader-Integration hinzufügen | Beispiel-GLB tatsächlich geladen |
| 7 | Avatar-Skins in Datenmodell verschieben | Slot-System / Preset-Gültigkeit getestet |

## Realistische Roadmap

**P0** Foundation → **P1** begehbarer Vertical Slice mit GLB-Avatar und erstem Drachen → **P2** 2–4 Spieler → **P3** Drachensysteme → **P4** Content Alpha → **P5** Closed Beta. Diese Stufen sind **Ziele**, keine bereits erreichten Featurestände.


## Update: Designs und statische CI

Die vier originalen 2D-Designentwürfe, ein JSON-Palettenkatalog, der GLB-Assetvertrag und ein GitHub-Actions-Workflow für JavaScript-Syntax/Datensatz-/SVG-Prüfung wurden in einem Folgebranch ergänzt. **Das ersetzt keinen echten Browser-/GPU-Smoke-Test**; dieser bleibt offen.


## Asset-Konsolidierung am 22.10.2026

Vollständiger Konzeptbestand: 100 Full-SVGs, 100 Mini-SVGs, 10 Kontaktbögen und 2 generische technische GLB-Blockouts. Keine 200 individuellen, game-ready 3D-Skin-GLBs und noch kein GLTFLoader-Import in den Spielclient. [Handover](../HANDOVER.md) · [Handoff](../HANDOFF.md) · [Roadmap](ROADMAP_2026-10-22.md).

## Update: Modeling-Reference-Konzeptkarten (22.10.2026)

Neu im Repository: **74 Konzeptblätter in 9 Gruppen** (8 Regionsbatches zu je 8 Konzepten, 1 Kreaturenpaket zu 10) unter `assets/models/concepts/` — jedes Blatt als SVG-Quelle mit PNG-Vorschau, dazu 9 Kontaktbögen als SVG und PNG. Die Blätter sind **2D-Designreferenz für die 3D-Pipeline** (Silhouette, Palette, Clip-Liste), **keine GLBs, keine Texturen und kein Gameplay**; der Stand individueller game-ready 3D-Skin-GLBs bleibt bei 0. Quelle der Wahrheit sind die Briefs in `data/concept-art/`, der Index entsteht mit `node scripts/build-concept-index.mjs`, geprüft wird mit `node scripts/check-concept-art.mjs`. [Index](../assets/models/concepts/README.md) · [Stilvertrag](CONCEPT_ART_STYLE.md) · [Roadmap](ROADMAP_2026-10-22.md).
