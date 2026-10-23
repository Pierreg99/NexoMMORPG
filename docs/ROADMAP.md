# 🚀 NexoMMORPG – Phasen-Roadmap

> Stand: 2026-10-23. **Plan**, keine Liste abgeschlossener Features. Die Dauer ist grobe Entwickler-Schätzung für eine kleine Solo-/Hobby-Entwicklung, nicht verbindlicher Release-Termin.

## Implementierungsstand — Auralis, 23. Oktober 2026

**P1 ist in Arbeit.** Der GLB-Client enthält den ersten lokalen Questpfad und eine überarbeitete Umgebung mit fotografischen PBR-Texturen, atmosphärischem Licht, Schatten, instanzierter Vegetation und drei Grafikprofilen.

| System | Implementierung | Abnahme |
| --- | --- | --- |
| Bewegung und Kollision | Weltgrenzen und Baumstämme | Automatisierte Logiktests bestanden; Geräteprüfung offen |
| Begegnung und Quest | Annehmen, drei Splitter sammeln, zurückkehren | Logiktests bestanden; Browser-Regression separat dokumentiert |
| Loot und Belohnung | Splitter nur in Reichweite; einmalig 25 Essenz | Wiederholte Interaktion und Save/Reload geprüft |
| Lokaler Spielstand | Versionierung, Zustandsprüfung, Autosave, Reset | Fehlerhafte und inkonsistente Saves geprüft |
| Grafik und Bedienung | PBR-Boden, Foto-Vegetation, Himmel, Schatten, Material-HUD | Headless-Browser-Diagnose; Hardware-/Android-Gates offen |
| Wiederholbarer 10-Minuten-Pfad | Noch nicht abgenommen | Desktop-/Android-Nachweise erforderlich |

Details: [GLB-Solo-Slice](PLAYABLE_GLB_CLIENT.md), [Grafik und Qualität](AURALIS_GRAPHICS.md) und [QA-Protokoll](qa/AURALIS_SOLO_SLICE.md). Kampf und der autoritative Online-Prototyp folgen nach der lokalen Abnahme.

## Grundsatz: zuerst ein spielbarer Vertical Slice

| Phase | Schwerpunkt | Arbeitspakete | Exit / messbare Abnahme | Grobe Dauer |
|---|---|---|---|---|
| **P0 – Foundation** | Repository + Stack | ADR, TS/Vite/Three.js-Scaffold, Lint, Tests, CI, Asset-Regeln | frischer Clone baut, Tests grün, Browser-Szene lädt | 1–2 Wochen |
| **P1 – Vertical Slice** | Solo-Gameplay | Auralis-Chunk, 3P-Controller, Kamera, Kampf, Quest, ein rigged Dragon-GLB, Loot | 10-Minuten-Spielpfad wiederholbar und testbar | 4–8 Wochen |
| **P2 – Online Prototype** | Autoritative Session | 2–4 Spieler, movement sync, interest management, server-side combat, disconnect/reconnect | 4 Clients im Test, Server entscheidet Treffer und Inventar | 6–12 Wochen |
| **P3 – Dragon Systems** | Sammeln & Evolution | Kodex, Spawn-Regeln, Elementeffekte, 3–4 Drachen, Bindung, einfache Evolution | 4 Kreaturen durch Daten definiert, reproduzierbare Fähigkeitstests | 6–10 Wochen |
| **P4 – Content Alpha** | Content + Savegames | weitere Biome, Questketten, 1 Boss, Charakterpersistenz, Loot/Balance, LOD | Fortschritt über Neustart hinweg, spielbare Content-Schleife | 8–16 Wochen |
| **P5 – Closed Beta** | Betrieb + Qualität | Load-/Securitytests, Observability, Datenschutz, Monitoring, Feedback | dokumentierte Testziele erreicht, Rollback/Backups vorhanden | 8–12+ Wochen |

Dauern dürfen überlappen und ändern sich nach der ersten lauffähigen Messung erheblich. Ein langlebiges MMO benötigt zusätzlich Betrieb, Moderation, Content und Sicherheit.

## Abhängigkeiten

```mermaid
flowchart LR
  ADR["P0: Stack / Architecture"] --> BUILD["P0: Build + CI"]
  BUILD --> MOVE["P1: Movement + Scene"]
  MOVE --> COMBAT["P1: Combat"]
  COMBAT --> LOCAL["P1: Loot / Local Save"]
  BUILD --> GLB["P1: GLB + Animation"]
  GLB --> LOCAL
  LOCAL --> SERVER["P2: Server-Authority"]
  SERVER --> PERSIST["P4: Persistence"]
  GLB --> DRAGONS["P3: Dragon Systems"]
  DRAGONS --> CONTENT["P4: Content"]
  PERSIST --> BETA["P5: Closed Beta"]
  CONTENT --> BETA
```

## Konkrete Epic-Backlog-Vorlage

- **EPIC-01 | Foundation (P0):** `client/`, TypeScript strict, CI lint/build/tests, minimal Three.js scene, decisions as ADR.
- **EPIC-02 | Dragon Assets (P1):** Nyxflame und Neralyth Turnaround → base mesh → UV → skinning → animations → GLB validation.
- **EPIC-03 | World (P1):** Auralis-Blockout, navigable spawn, collision, art landmarks, one encounter arena.
- **EPIC-04 | Combat & Quest (P1):** damage state machine, dodge, abilities, quest objective and reward.
- **EPIC-05 | Networking (P2):** authenticated WS sessions, origin allowlist, action validation, combat authority, reconnect.
- **EPIC-06 | Companions (P3):** elemental affinity, spawn/bond rules, stats, codex, evolution.
- **EPIC-07 | Data & Persistence (P4):** character schema, migrations, save tests, inventories and anti-duplication.
- **EPIC-08 | QA & Ops (P5):** load tests, telemetry, backups, incident playbook, accessibility/performance checks.

## Akzeptanzschranken

1. Jeder neue Dragon-Typ braucht vollständigen Datensatz, eigener Name/Silhouette, Rechtecheck und klaren Element-Rollen-Unterschied.
2. Ein Modell gilt erst als **Game-ready**, wenn 360°-Mesh, sauberes Rig, funktionierende animierte GLB-Datei, Budget-/LOD-Check und Viewer-Smoke-Test vorliegen.
3. Kein Gameplay-System erhält `done`, solange Demo, Tests oder gemessene Akzeptanzkriterien fehlen.
4. Online-Economy, Loot und Schaden sind server-authoritativ. Clientdaten sind Vorschläge, nicht Wahrheit.
5. Release erst nach gesonderter Entscheidung über Serverkosten, Datenschutz, Contentmoderation, Lizenz und Sicherheitsprozess.

## Risiken und Gegenmaßnahmen

| Risiko | Maßnahme |
|---|---|
| Scope-Creep durch „MMORPG“ | erst offline Vertical Slice, dann Instanzen für 2–4 |
| Zu viele komplexe Monster | ein Master-Rig / gemeinsame Skeleton-Familien pro Körperbau |
| Schlechte Web-Performance | LODs, Textur-Budgets, Profiling auf Mittelklasse-Hardware |
| Rechte an KI-Assets unklar | Quellnachweise + Nutzungsbedingungen schriftlich erfassen |
| Cheating / Duplication | nur Server verändert Spielfortschritt; Idempotenz bei Loot |
| Instabile generierte Assets | Blender-Nacharbeit, Rig- und Export-Validierung |


---

## Update 22.10.2026: 100+100 Skin Factory

Der neue Bestand umfasst **200 individuelle 2D-SVG-Konzeptskizzen** (100 Full + 100 Mini), **10 Tafeln**, strukturierte JSON-/CSV-Daten und **2 einfache GLB-Rig-Blockouts**. Das bedeutet ausdrücklich **nicht** 200 fertig modellierte 3D-Skins. Die datierte [Roadmap mit Pilot-Skins, Asset-Gates, CI und Blender-/Viewer-Prüfungen](ROADMAP_2026-10-22.md) ergänzt die allgemeine Phasenübersicht.
