# NEXO MMORPG · Übergabe

Stand: 25.10.2026 · Branch `ccr-ed058a53-tjr122`, gespiegelt auf `main`

## Richtung

NEXO ist ein Fantasy-MMORPG mit hyperfuturistischem Kern. Zwölf Regionen reichen vom Auralis-Becken bis zur Endworld, verbunden durch den Nexus. Ein Holo-Interface, Superkräfte, Hover-Fahrzeuge und Drachen tragen den Look. Gespielt wird offline und solo. Online-Funktionen und Multiplayer sind nicht implementiert.

## Repository

| Pfad | Inhalt |
|---|---|
| `godot/` | Hauptclient: Godot 4.6.3, GDScript, GL Compatibility, Android arm64 |
| `unreal/` | Unreal-5-Migration: C++-Modul `NexoMMORPG`, portable Regeln und Tests, Import- und Packaging-Werkzeuge |
| `unity/` | Unity-6-Client mit portablem C#-Kern (.NET-Tests) |
| `client/` | Browser-Prototyp (Three.js, lokal) |
| `unreal/Content/Data/` | Gemeinsame Kataloge; die einzige Quelle für alle Engines |
| `assets/` | GLB-Modelle, Texturen, Schriften (`assets/fonts`, OFL), Vorschauen |
| `scripts/` | Staging (`prepare-godot-assets.py`, `prepare-unity-assets.py`), Android-Export, Prüfskripte |
| `docs/qa/` | Prüfberichte mit echten Aufnahmen und JSON-Reports |

## Gemeinsame Kataloge

Liegen in `unreal/Content/Data` und werden mit `python3 scripts/prepare-godot-assets.py` nach `godot/Data` gespiegelt.

- `worlds`, `models`, `skins`, `abilities`, `worldscale`: Regionen, 46 Modelle, Farbvarianten, neun Fähigkeiten, Flora, Patrouillen und Stufenkurve.
- `vehicles.json`: vier Hover-Autos mit Maßen, Fahrwerten, Lack und Parkregeln.
- `superpowers.json`: Nexus-Auge, Bewegungsfähigkeiten, Overdrive-Ladung und vier Ultimates.
- `dragons.json`: neun Drachenarten mit Look (Haut, Bauch, Membran, Glut), Schwarmgröße je Region, Himmelstyrann, Reitwerte. Das Reiten ist in Godot noch nicht umgesetzt.
- `dungeons.json`: vier Hypergötter mit Farben (Rüstung, Robe, Haut, Zier) und Signatur, fünf Hyperfähigkeiten, Lebens- und Belohnungswerte, Hyperdrache, Wellen, Arena.
- `story.json`: zwölf Kapitel mit Intro und Abschluss, NPC-Zeilen. Die Liste der Nebenquests ist vorbereitet, aber noch leer.

`abilities.json` erzeugt `unreal/Tools/prepare_assets.py`; nicht von Hand ändern.

## Godot-Client: Systeme

| System | Dateien |
|---|---|
| Welt, Spieler, UI-Verdrahtung | `game.gd` |
| Regeln, Gelände, Stufen | `world_rules.gd` |
| Flora und Set-Dressing (18 Arten, 12 Kits) | `biome_flora.gd`, `shaders/foliage`, `terrain` |
| Kampf: Combos, schwere Schläge, Ausweichen, Parade, Ausdauer, Zielerfassung, Brand, Phase, Rüstung | `combat.gd`, `combat_rules.gd`, `combat_pose.gd` |
| Offene Welt: Radius aus dem Gelände, Händlerin, Kopfgeld, Feindlager mit Hauptmann, Truhen, Erinnerungssteine, Lava, Wasser | `open_world.gd`, `open_world_rules.gd` |
| Telegraphierte Gegnerangriffe, Lageralarm | `game.gd` (`_attack_step`) |
| Holo-Interface: Glas-Theme, Balken, Fähigkeitsleiste, Kompass, Minikarte, Vignette, Titelkarten, Menü mit 6 Tabs, Steuerungsoptionen | `holo_theme.gd`, `holo_widgets.gd`, `shaders/holo_*` |
| Weltkarte mit Relief, Legende, Gegnern | `world_map.gd` |
| Nexus-Außenposten je Region | `neo_outpost.gd`, `shaders/holo_billboard` |
| Effekte der neun Fähigkeiten, Trefferfunken | `power_fx.gd`, `shaders/power_fx` |
| Nexus-Auge (X): Scan-Sicht, Sonar, Markierungen durch Gelände, Schwachpunkt-Bonus | `nexus_eye.gd`, `shaders/nexus_eye` |
| Overdrive (5–8, Gamepad-Rad über Touchpad): Gravity Well, Chrono Stasis, Orbital Lance, Nexus Wings | `ultimates.gd`, `ultimate_fx.gd`, `hud_overdrive.gd`, `superpower_data.gd` |
| Doppelsprung, Coyote-Sprung, Luftsprint, Gleiten, Flug | `traversal.gd` |
| Hover-Autos: vier gelofte Designs mit Lack-Shader; Parken, Fahren, Drift, Boost, Rammen, Verfolgerkamera | `hover_car_mesh.gd`, `vehicles.gd`, `shaders/hover_car` |
| Hyperplanes: Stratos Delta, Aether Arrow; VTOL-Flug, Luftraum, Kondensstreifen | `hyperplane_mesh.gd`, `aircraft.gd` |
| Anime-Crew: fünf Cel-Shading-Charaktere, Gespräche, Geschenke, Begleiterin mit Heilung | `anime_character.gd`, `companions.gd`, `shaders/anime_*`, Katalog `characters.json` |
| Hyperfuture-Waffen: Plasmaklinge, Gravhammer, Pulsspeer mit Spezialangriffen | `weapon_mesh.gd`, `combat_rules.gd` (`SPECIALS`), `combat.gd` (`_special`) |
| Drachenschwärme, Himmelstyrann-Boss nach drei Ankern | `dragons.gd` (Regionsdrache weiter in `game.gd`, `_fly_dragon`) |
| Drachen: prozedural geriggt (47 Knochen), Schuppen- und Membran-Shader, prozedurale Clips; ersetzt alle Drachen-GLBs über `_model` | `dread_dragon.gd`, `shaders/dragon_hide`, `shaders/dragon_membrane`; Farben in `dragons.json` (`look`) |
| Nexus-Wächter: prozedurale Plattenritter (starre Teile an Gelenken, prozedurale Clips) für Ankerwächter, Boss und Risswächter | `nexus_warden.gd`, `shaders/god_armor` (auch Hypergötter); `game._warden` |
| Steuerung und Menüs: frei belegbare Tasten, Prompts passend zum Gerät, Touch-Analogstick mit Auto-Sprint, Kontext-Aktionstaste, Touch-Größe/-Deckkraft/Linkshänder, Gamepad-Menüführung (LB/RB, B), Komfort (Zielhilfe, Wackeln, Schadenszahlen, HUD-Größe), Boss-Leiste, Schnellreise auf der Karte | `controls.gd`, `boss_bar.gd`, `world_map.gd`; in `game.gd` `_boss_status`, `_travel_rows`, `_fast_travel` |
| Boss-Dungeons: Hyper-Riss je Region, Himmelsarena auf 420 m, drei Wellen, Hyperdrache, vier Hypergötter mit fünf Hyperfähigkeiten und Hyperform | `dungeons.gd`, `hypergod_mesh.gd`; in `game.gd` `time_slow_until` (Zeitbruch), `scripted`/`dungeon`-Einträge in `patrols` |
| Kapitel, Intro und Abschluss, Journal | `story.gd` |
| Fliehende Tiere, Vögel | `game.gd` (`_wildlife_react`) |

**Speicherformat v1**, additive Felder: Fortschritt, Inventar, Gold, `world_state` und `settings` (inklusive Komfortoptionen, Touch-Layout und Tastenbelegung). `world_state` hält pro Region Truhen, Lager, Steine, Kopfgeld, Tyrann, Dungeon und das Flag „erzählt“. Dazu kommen Overdrive, Hotbar und EP.

## Steuerung

| Gerät | Belegung |
|---|---|
| Tastatur und Maus | WASD bewegen · Shift sprinten · Leertaste springen, Doppelsprung, halten zum Gleiten |
| | Linke Maustaste / F Angriff, halten für schweren Schlag · C / Alt ausweichen, Luftsprint · Strg / V blocken, Parade |
| | Q und 1–4 Fähigkeiten · 5–8 Overdrive · X Nexus-Auge · E interagieren, einsteigen · Tab Ziel erfassen · T Waffe · R heilen |
| | M Weltkarte · H Fotomodus · Esc Menü · Z sinken im Flug |
| Gamepad | X Angriff · B ausweichen · A springen · LT blocken · RT Fähigkeit · Y interagieren · R3 Ziel · Steuerkreuz Heilen, Waffe, Slots 3/4 · Touchpad Overdrive-Rad |
| Touch | Analogstick links (ganz ausgelenkt = Sprint), Sprint und Sprung daneben, Aktionsfeld rechts; die Aktionstaste nennt, was sie tut. Linkshänder-Layout, Größe und Deckkraft unter Menü › Steuerung. Overdrive-Slots sind antippbar |
| Belegung | Menü › Tasten: jede Tastaturtaste frei belegbar, gespeichert in `settings.bindings`; Prompts zeigen die Taste des aktiven Geräts (Taste, Gamepad-Knopf oder „Aktion“) |
| Gamepad im Menü | Fokus beim Öffnen, Steuerkreuz/Stick navigieren, A wählt, LB/RB wechseln Tabs, B schließt |

## Unreal-Abgleich

Neue Header in `Public/`:
- `NexoOpenWorld.h`: Port der Open-World-Regeln mit einem PCG32-Port. Nicht gegen einen Godot-Lauf abgeglichen; Layouts sind deterministisch, aber noch nicht bitgleich bestätigt.
- `NexoCombatTuning.h`: Fähigkeitentabelle, Abklingskalierung, Brand, Telegraph, Lageralarm.
- `NexoVehicles.h` und `Private/NexoVehicles.cpp`: Katalog und `ANexoHoverCar`.
- `NexoSuperpowers.h`, `NexoStory.h`, `NexoDragonFlight.h`: Strukturen, Lader, reine Funktionen.
- `NexoDungeons.h`: Boss-Dungeon-Regeln (Leben, Hyperform, Schaden, Belohnung, Trefferprüfungen, Signaturwahl). `Tests/dungeons.cpp` läuft grün und ist in `verify.py` eingetragen.

Werkzeuge und Tests:
- `test_data.py` prüft die vier neuen Kataloge, sobald sie vorhanden sind.
- `verify.py` baut zusätzlich `Tests/open_world.cpp` und `Tests/combat.cpp`. Beide kompilieren mit `-Wall -Wextra -Werror -Wshadow`; ausgeführt wurden sie in diesem Pass nicht.
- `import_assets.py` kennt Fahrzeug-GLBs und Schriften.

**Nicht kompiliert:** Das Unreal-Projekt selbst wurde nicht gebaut; es fehlt eine Engine-Installation mit Epic-Zugang. Die Fahrzeug-GLBs (`assets/models/vehicles`) sind noch nicht exportiert.

## Bauen und Starten

```bash
python3 scripts/prepare-godot-assets.py          # Kataloge, Modelle, Texturen, Schriften stagen
godot --path godot                               # Desktop
python3 scripts/export-godot-android.py --android-sdk <sdk> --java-home <jdk21>   # APK arm64
python3 unreal/Tools/verify.py                   # portable Unreal-Prüfungen
```

## Prüfstand

| Prüfung | Stand |
|---|---|
| `rules_test`, Smoke, `campaign_test`, `combat_test` (53), `worldscale_test`, `open_world_test` (372) | zuletzt grün vor dem Integrationspass |
| Renders `visual`, `graphics`, `cinematic`, `overdrive`, `holo_capture`, `power_capture` | zuletzt grün |
| `infernal_capture`, `quantum_capture` | offen |

Der letzte Pass (Autos, Superkräfte, Drachen, Story, Weltkarte, Außenposten) wurde auf Wunsch **ohne Testlauf** integriert. Alle Skripte sind nur auf Syntax geprüft.

Es gibt keine Abnahme auf einem physischen Gerät und keine FPS- oder Thermik-Messung. Berichte: `docs/qa/HYPERFUTURE_2026-10-25.md`, `docs/qa/DESIGN_2026-10-25.md` (Design-Bilder), `docs/qa/WORLDSCALE_2026-10-25.md`.

**CI-Workflows:** `godot-android`, `unity-core`, `unreal-migration`, `client-smoke`, `build-models`, `mjs-distribution`, `pages`, `weekly-status`, `runner-probe`.

## Bekannte Grenzen und Risiken

- Die neuen Module haben noch keinen Gameplay-Testlauf. Zuerst laufen lassen:
  - Smoke, `open_world_test`, `combat_test`.
  - Eine Probefahrt mit allen vier Autos.
  - Einen Tyrannenkampf.
- Fahren nutzt eine Box-Kollision; bei steilem Gelände sind Kanten möglich.
- Der Tyrann fliegt ohne Hindernisvermeidung.
- Hypergötter und Hyperdrache laufen ohne Navigation direkt über die Arena. Die Begleiterin wartet unten, solange du im Riss bist.
- Die Nexus-Wächter ersetzen die Wächter-GLBs ebenfalls nur in Godot. Ihre Kollisionskapseln sind größer (0,45/2,5 m, Boss 0,7/3,6 m).
- Der prozedurale Drache ersetzt die Drachen-GLBs nur in Godot. Unreal und Unity nutzen weiter die GLBs; sie teilen nur die Farben aus `dragons.json`. Die Füße haben kein IK und können am Hang leicht schweben oder einsinken.
- Drachenreiten, Nebenquests, Dialogfenster, Wegsteine und Boids-Herden sind noch nicht umgesetzt.
- Die Fahrzeug-GLBs für Unreal sind noch nicht exportiert; das Unreal-Projekt ist nicht gebaut.

## Nächste Schritte

1. **Stabilisieren.**
   - Volle Testsuite laufen lassen.
   - Einen Fahrtest schreiben: Kollision, Rammen, Wasser und Lava.
   - Einen Tyrannen-Test schreiben: Phasen, Telegraph, Belohnung einmalig.
2. **Fahrzeuge.**
   - GLB-Export für Unreal.
   - Farbwahl in der Werkstatt bei Lyra.
   - Rennstrecken mit Checkpoint-Ringen.
   - Ein Hover-Rad als fünftes Design.
3. **Nexus-Stadt.** Aus dem Außenposten einen begehbaren Bezirk machen: Türme, Skybridges, Verkehr auf Leitbahnen, NPC-Routinen.
4. **Nexus-Auge als Fähigkeitsbaum.** Scan-Reichweite, Schwachpunkt-Bonus, Verfolgung, Hacken von Terminals.
5. **Drachen.** Drachenreiten (Werte stehen in `dragons.json`), Drachenei-Aufzucht, Luftkämpfe gegen den Tyrannen.
6. **Story.** Nebenquests mit Dialogfenster und Wegsteine für Schnellreise.
7. **Online-Grundlagen.** Server-autoritative Regeln aus den portablen Kernen (C++/C#), Konten, Synchronisation von Spielstand und Inventar.
8. **Performance-Budget Mobil.** Unter 150 Draw Calls, 300k Dreiecke für Flora und Gelände, Partikel über Profile drosseln, auf echten Geräten messen.
