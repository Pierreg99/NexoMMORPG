# NEXO MMORPG · Übergabe

Stand: 27.10.2026 · Branch `ccr-ed058a53-tjr122`, gespiegelt auf `main`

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
| Heldenklassen (18): Werte, Passiv, Klassenfähigkeit G, Brust-/Rücken-Kits | `heroes.gd`, `class_art.gd`, `Data/heroes.json` |
| Regeln, Gelände, Stufen | `world_rules.gd` |
| Großlandschaften: gemeinsame Höhenfelder je Region (1 km Radius, Horizont 5 km, Erosion, Seen/Flüsse/Lava, Gipfel) | `scripts/generate-terrain.py` → `Data/terrain.json`, `Data/terrain/<region>.bin.gz`; Sampler `terrain_field.gd` |
| Drachenflug: Bändigung (Köder, Zaumzeug, Seelensiegel), Rufen, Reiten, Feueratem, Fassrolle, Absprung; Werte in `dragons.json` (`riding`, `taming`) | `dragon_riding.gd`; in `game.gd` Fahrzeug-Zweig von `_physics_process`, `_interact`, Spielstand `dragons` |
| Bewegung: Enterhaken (B), Klettern, Rutschen; Haltungen RIDE/CLIMB/SLIDE | `traversal.gd`, `combat_pose.gd` |
| Gegnerrollen und Affixe (Koloss, Hetzer, Schütze, Stürmer, Rufer; Gepanzert, Flink, Vampir, Explosiv), gemeinsame Fortbewegung (Drehrate, Schrittlänge, Rückstoß, Versinken) | `Data/enemies.json`, `enemy_roles.gd`; in `game.gd` `_spawn_creature(role, affix)`, `_update_patrols` |
| Fahrzeuge: Rufen (J), Fahrer im Sitz, Pulskanonen mit Hitze, Schwebesprung; Hit-Stop und Brandspuren | `vehicles.gd`, `hover_car_mesh.gd` (`seat`), `combat.gd` (`hitstop`), `power_fx.gd` (`scorch`) |
| Mythische Wesen: Gargoyle, Vampirfürst, Hydra, Chimäre (Rigs, Meshes, Clips, Shader) und ihr Verhalten; Horte je Großregion | `mythic.gd`, `shaders/mythic.gdshader`, `mythic_ai.gd`; Daten `enemies.json` (`roles`, `lairs`); in `game.gd` `_spawn_lairs` |
| Flotte: zehn Schwebefahrzeuge (Motorrad mit offenem Sattel), sechs Flugzeuge; Rufen J/K mit Modellwechsel, Flugzeugkanonen | `vehicles.json`, `hover_car_mesh.gd` und `hyperplane_mesh.gd` (DESIGNS), `vehicles.gd` (`summon`, `spawn_bolt`), `aircraft.gd` (`summon`) |
| Anzeige, Grafikprofile, Controller-Einstellungen (Totzone, Vibration, Tastensymbole) | `display.gd`; in `game.gd` Grafik-Reiter, `_select_profile`, `_setting_select`, F11; Fokusrahmen in `holo_theme.gd` |
| Gelände-Streaming: Quadtree-Kacheln mit Detailstufen und Schürzen, Höhenfeld-Kollisionsfenster (Lichtung fest, Reisender mitwandernd), Shader mit Schnee, Strand, Erosionsrinnen, Fernfarbe | `terrain_stream.gd`, `shaders/terrain`; in `game.gd` `_create_terrain`, `_deep`, Patrouillen-Ruhe ab 150 m |
| Wildnis: gestreamte Vegetation aus dem Regions-Kit (Wälder, Wiesen, Baumgrenze, Ufer), Kollision, Waldsilhouetten bis 1,8 km | `wild_flora.gd`, `shaders/far_tree`; `BiomeFlora.build` liefert `state.kit` |
| Wetter je Region: Schnee, Regen, Glühwürmchen, Asche, Glut, Flugsand, Pollen, Laub, Funkeln | `weather.gd` |
| Erreichbarkeitskarte (10-m-Raster) für Lager, Truhen, Steine, Rudel und Riss | `open_world_rules.gd` (`connected`, `_reach_map`) |
| Animationslogik für importierte Modelle | `game._play_animation` |
| | Schleifen (Idle, Walk, Run, Fly …) laufen weiter; Einmal-Clips (Hit, Attack_A) halten die Fortbewegung an, bis sie gespielt sind; ein zweiter Treffer startet neu |
| | Fehlendes Run wird zu schnellerem Walk |
| | Ruhende und angehaltene Gegner stehen (`_hold_actors`) |
| | Bei reduzierter Bewegung frieren nur Requisiten ein |
| Spieler-Clips | In der Luft Idle plus Luft-Pose; Lauf/Gehen-Schwelle und Abspieltempo folgen Klassentempo und Hast |
| Tiere | Schrittfrequenz folgt der echten Bodengeschwindigkeit (`beast.natural_speed`); Fluchttempo höchstens das Dreifache des Galopps |
| Flora und Set-Dressing (18 Arten, 12 Kits) | `biome_flora.gd`, `shaders/foliage`, `terrain` |
| Kampf: Combos, schwere Schläge, Ausweichen, Parade, Ausdauer, Zielerfassung, Brand, Phase, Rüstung | `combat.gd`, `combat_rules.gd`, `combat_pose.gd` |
| Offene Welt: Radius aus dem Gelände, Händlerin, Kopfgeld, Feindlager mit Hauptmann, Truhen, Erinnerungssteine, Lava, Wasser | `open_world.gd`, `open_world_rules.gd` |
| Telegraphierte Gegnerangriffe, Lageralarm | `game.gd` (`_attack_step`) |
| Holo-Interface: Glas-Theme, Balken, Fähigkeitsleiste, Kompass, Minikarte, Vignette, Titelkarten, Menü mit 6 Tabs, Steuerungsoptionen | `holo_theme.gd`, `holo_widgets.gd`, `shaders/holo_*` |
| Weltkarte mit Relief, Legende, Gegnern | `world_map.gd` |
| Nexus-Außenposten je Region | `neo_outpost.gd`, `shaders/holo_billboard` |
| Effekte der neun Fähigkeiten, Trefferfunken | `power_fx.gd`, `shaders/power_fx` |
| Eigene Wirk-Animation je Fähigkeit, Klassenfähigkeit und Overdrive (31 Posen: Ausholen, Auslösen, Absinken, Drehung) | `combat_pose.gd` (`CASTS`), `combat.gd` (`cast_style`) |
| Eigene VFX je Klassenfähigkeit (18 Effekte: Bollwerk, Arkanschlag, Seelenernte, Elementarsturm, Drachenstoß …) | `skill_fx.gd` (`play`), aufgerufen aus `heroes.cast` |
| Balance-Modell: Wert pro Sekunde Abklingzeit, Reichweite, Klassen-Score; Band ±12 % / ±8 % | `scripts/balance.py` (in `unreal/Tests/test_data.py`) |
| Nexus-Auge (X): Scan-Sicht, Sonar, Markierungen durch Gelände, Schwachpunkt-Bonus | `nexus_eye.gd`, `shaders/nexus_eye` |
| Overdrive (5–8, Gamepad-Rad über Touchpad): Gravity Well, Chrono Stasis, Orbital Lance, Nexus Wings | `ultimates.gd`, `ultimate_fx.gd`, `hud_overdrive.gd`, `superpower_data.gd` |
| Doppelsprung, Coyote-Sprung, Luftsprint, Gleiten, Flug | `traversal.gd` |
| Hover-Autos: vier gelofte Designs mit Lack-Shader; Parken, Fahren, Drift, Boost, Rammen, Verfolgerkamera | `hover_car_mesh.gd`, `vehicles.gd`, `shaders/hover_car` |
| Hyperplanes: Stratos Delta, Aether Arrow; VTOL-Flug, Luftraum, Kondensstreifen | `hyperplane_mesh.gd`, `aircraft.gd` |
| Anime-Crew: fünf Cel-Shading-Charaktere, Gespräche, Geschenke, Begleiterin mit Heilung | `anime_character.gd`, `companions.gd`, `shaders/anime_*`, Katalog `characters.json` |
| Hyperfuture-Waffen: Plasmaklinge, Gravhammer, Pulsspeer mit Spezialangriffen | `weapon_mesh.gd`, `combat_rules.gd` (`SPECIALS`), `combat.gd` (`_special`) |
| Drachenschwärme, Himmelstyrann-Boss nach drei Ankern | `dragons.gd` (Regionsdrache weiter in `game.gd`, `_fly_dragon`) |
| Drachen: prozedural geriggt (47 Knochen), Schuppen- und Membran-Shader, prozedurale Clips; ersetzt alle Drachen-GLBs über `_model` | `dread_dragon.gd`, `shaders/dragon_hide`, `shaders/dragon_membrane`; Farben in `dragons.json` (`look`) |
| Nexus-Wächter: prozedurale Plattenritter (starre Teile an Gelenken, prozedurale Clips) für Ankerwächter, Boss und Risswächter; sechs Designs (Ritter, Templer, Samurai, Gotik, Kristall, Infernal) je Region über `REGION_STYLES` | `nexus_warden.gd` (`STYLES`), `shaders/god_armor` (auch Hypergötter); `game._warden` |
| Steuerung und Menüs: frei belegbare Tasten, Prompts passend zum Gerät, Touch-Analogstick mit Auto-Sprint, Kontext-Aktionstaste, Touch-Größe/-Deckkraft/Linkshänder, Gamepad-Menüführung (LB/RB, B), Komfort (Zielhilfe, Wackeln, Schadenszahlen, HUD-Größe), Boss-Leiste, Schnellreise auf der Karte | `controls.gd`, `boss_bar.gd`, `world_map.gd`; in `game.gd` `_boss_status`, `_travel_rows`, `_fast_travel` |
| Boss-Dungeons: Hyper-Riss je Region, Himmelsarena auf 420 m, drei Wellen, Hyperdrache, vier Hypergötter mit fünf Hyperfähigkeiten und Hyperform | `dungeons.gd`, `hypergod_mesh.gd`; in `game.gd` `time_slow_until` (Zeitbruch), `scripted`/`dungeon`-Einträge in `patrols` |
| Kapitel, Intro und Abschluss, Journal | `story.gd` |
| Tiere: prozedural geriggt wie die Drachen; Fuchs, Hirsch (neu, Herde), Greiffalke, Juwelfrosch, Hornkäfer, Glutläufer und Gezeitenläufer ersetzen die Tier-GLBs über `_model`; Clips Idle, Walk, Run, Hop, Fly, Attack_A, Hit, Death; Blick zum Spieler; fliehen im Galopp | `beast.gd`, `shaders/beast`, `shaders/beast_feather`; `game._beast`, `_wildlife_react` |
| Feenkreise: je Region ein Pilzring mit vier Feen (Libellenflügel-Shader, Glühen, Funkenspur); Feensegen E/Y = volles Leben und 20 s Tempo 1,2, alle 90 s | `fairies.gd`, `fairy.gd`, `shaders/fairy_wing` |

**Speicherformat v1**, additive Felder: Fortschritt, Inventar, Gold, `world_state` und `settings` (inklusive Komfortoptionen, Touch-Layout und Tastenbelegung). `world_state` hält pro Region Truhen, Lager, Steine, Kopfgeld, Tyrann, Dungeon und das Flag „erzählt“. Dazu kommen Overdrive, Hotbar und EP.

## Steuerung

| Gerät | Belegung |
|---|---|
| Tastatur und Maus | WASD bewegen · Shift sprinten · Leertaste springen, Doppelsprung, halten zum Gleiten |
| | Linke Maustaste / F Angriff, halten für schweren Schlag · C / Alt ausweichen, Luftsprint · Strg / V blocken, Parade |
| | Q und 1–4 Fähigkeiten · G Klassenfähigkeit · 5–8 Overdrive · X Nexus-Auge · E interagieren, einsteigen · Tab Ziel erfassen · T Waffe · R heilen |
| | M Weltkarte · H Fotomodus · Esc Menü · Z sinken im Flug |
| Gamepad | X Angriff · B ausweichen · A springen · LT blocken · RT Fähigkeit · Share Klassenfähigkeit · Y interagieren · R3 Ziel · Steuerkreuz Heilen, Waffe, Slots 3/4 · Touchpad Overdrive-Rad |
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
- `NexoProcedural.h`, `NexoDreadDragon.h`, `NexoWarden.h`: portable Ports des prozeduralen Drachen und des Nexus-Wächters.
  - Drache: 47-Knochen-Rig, Körper, Kopf, Beine und Flügel. Die Dreieckszahlen sind identisch mit Godot (Stufe 1: 14 736 Haut, 6 404 Horn, 1 120 Membran; Elder 6 600 Horn).
  - Dazu die Clips Lauern, Gehen, Laufen, Fliegen, Biss, Treffer und Tod, der Blick über den Hals und CPU-Skinning.
  - Wächter: Rüstungsteile pro Gelenk und Material, 16 Gelenke, Clips wie in Godot. `Tests/bosses.cpp` läuft grün.
- `NexoBossVisuals.h/.cpp`:
  - `UNexoDreadDragonComponent` ist ein ProceduralMesh, das jedes sichtbare Bild per CPU geskinnt wird; dazu ein Feueratem-Kegel.
  - `UNexoWardenComponent` legt ein ProceduralMesh pro Gelenk an.
  - Achsen: Godot (x, y, z) → Unreal (z, −x, y) × 100. Quaternionen werden zu (−qz, qx, −qy, qw).
- Eingebaut:
  - Der Regionsdrache ist jetzt ein Dread Dragon auf dem 60-s-Flugzyklus (`UNexoDragonFlightComponent` schaltet Fly/Idle).
  - Die Besucherdrachen sind Dread Dragons.
  - Ankerwächter und Boss sind Nexus-Wächter mit Godot-Kapseln (45/125 cm, Boss 70/180 cm, 1,4×). Unter 50 % gerät der Boss in Zorn.
  - `dragons.json`-Optik (hide, belly, membrane, ember) wird gelesen; `MaxHealth` wird repliziert.
- `NexoControls.h`: Tastenbelegung mit Konfliktfreigabe, reserviertes Esc, Geräte-Glyphen und die Schadensspur der Bossleiste. `Tests/controls.cpp` läuft grün.
  - `ANexoPlayerController` belegt über `UInputSettings` um und speichert in der `Input.ini` des Nutzers. `InputKey` erkennt das Gerät.
  - Im HUD gibt es den Bereich „TASTEN“, die Bossleiste (Name, Leben, Schadensspur, Zorn) und Prompts mit der Taste des aktiven Geräts.
- `NexoHeroes.h`: Regeln der Heldenklassen. Dazu gehören Werte, Blutrausch, Hinterhalt, markierte Beute, Rüstung, Standhaft, Gottesschild, Regeneration, Sieg-Heilung, Kegel und Pulse. `Tests/heroes.cpp` läuft grün.
  - `UNexoGameInstance` liest `heroes.json`. `ANexoPlayerState::HeroClass` wird repliziert und gespeichert; das maximale Leben skaliert mit der Klasse.
  - `ANexoCharacter` bekommt Tempo, Hast, Regeneration und Gottesschild. `ANexoWorldDirector::ApplyClassSkill` setzt Klassenfähigkeiten mit Kegel, Pulsen, Brand und Lebensraub um. Fähigkeiten skalieren mit der Klasse.
  - Eingabe: G oder R3 (`ClassSkill`). Das HUD bekommt die Klassenauswahl mit Beschreibung, den Knopf „Klasse“ und die Abklingzeit.
- `import_assets.py` legt `M_NexoCreature` (Vertex-Farbe, gamma-kodiert) und `M_NexoFlame` (additiv) an.
- `unreal/Tools/export_bosses.cpp` schreibt gepostete OBJ-Dateien aus den C++-Kernen. `godot/tests/unreal_port_capture.gd` rendert sie: [unreal-port-bosses.jpg](qa/unreal-bosses-2026-10-26/unreal-port-bosses.jpg).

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
- Nexus-Wächter und Dread Dragon gibt es jetzt in Godot und Unreal; Unity nutzt weiter die GLBs. Die sechs Wächter-Designs, die prozeduralen Tiere, die Feen und die Klassen-VFX gibt es bisher nur in Godot; Unreal zeigt weiter den Ritter und die Tier-GLBs.
- Die Balance ist ein Modell (`scripts/balance.py`), keine Messung aus Spielrunden. Die Tiere haben kein Fuß-IK.
- Großlandschaften:
  - Gestreamtes Gelände, Wildnis-Vegetation und Wetter gibt es nur in Godot. Unreal (`NexoTerrainField.h`, Test `terrain.cpp`) und Unity (`NexoTerrainField.cs`) lesen dieselben Höhenfelder und prüfen die Referenzpunkte, rendern aber noch die kleine Region.
  - Bildrate und Speicher auf dem Tablet sind nicht gemessen. Flüsse liegen auf der Spiegelhöhe ihrer Region.
  - Die Höhenfelder (37 MB, 20 Welten) erzeugt `python3 scripts/generate-terrain.py` neu. Die Füße der Drachen haben kein IK und können am Hang leicht schweben oder einsinken.
- Das HUD (`_refresh_ui`) läuft mit 12 Hz über `_tick_ui`; was jeden Takt laufen muss (Kompass, Vignette, Titel), steht in `_refresh_motion`. Zustandswechsel rufen `_refresh_ui` weiter direkt auf. Gegner weiter als 150 m ruhen zwischen zwei Prüfungen (`rest_until`). Neue Grafikvariablen: `view_distance`, `flora_density`, `shadows` (je 0 = Auto) und `fov` in den Einstellungen. [Bericht](qa/VEHICLE_FEEL_2026-11-08.md)
- Dein Wappen (`sigil.gd`) wird mit dem Fortschritt gespeichert (`sigil` im Spielstand) und nutzt die Wappensprache der Territorien. Die Aktion „Identität“ (I) ist umbelegbar; T bleibt „Waffe wechseln“. Solange ein Textfeld den Fokus hat, lösen Tasten keine Spielaktionen aus. Das Rückenbanner hängt am Avatar-Knoten, nicht am Skelett, und folgt Animationen daher nicht. [Bericht](qa/SIGIL_2026-11-07.md)
- Territorien: `TerrainField.Continent` verbindet die Höhenfelder einer Schicht zu einer Landschaft (Kachel 2,2 km, Mischband 100 m). Gegner, Lager und Flora gibt es nur im aktiven Territorium, der Wechsel an der Kachelkante baut die Region neu auf (Ruckler am Gerät nicht gemessen). Wappen, Farben und Leitsprüche stehen in `territories` (`connections.json`) und werden von `territory_emblem.gd` gezeichnet. Nur in Godot. [Bericht](qa/TERRITORIES_2026-11-06.md)
- Der Kontinent (`continent` in `connections.json`, `world_links.gd`) verbindet die Regionen über offene Grenzen. Die Höhenfelder bleiben einzeln: Am Übergang lädt die Nachbarregion hinter einem Schleier, und das Gelände geht an der Grenze nicht nahtlos über. Nur in Godot; Ladezeit am Gerät nicht gemessen. [Bericht](qa/ONE_WORLD_2026-10-28.md)
- Weltenwege, Ankunftsgebäude, Fahrzeugsteuerung und sichere Spawnpunkte gibt es nur in Godot; Unreal und Unity lesen `connections.json` nicht. Das Ziel jeder Welt (drei Wächter, Anker, Portal) bleibt gleich. [Bericht](qa/WORLDS_LINKED_2026-10-27.md)
- Touch-Steuerung, Waffengriff und immersives Vollbild sind nicht auf einem echten Gerät geprüft (edge to edge, Notch-Abstände, Sensordrehung). [Bericht](qa/CONTROLS_IMMERSION_2026-10-27.md)
- Reiche, Planeten, Sternentor, ihre Gebäude, Gegner-Varianten, Waffen und Drachen gibt es nur in Godot; Unreal und Unity bleiben bei zwölf Regionen. Gebäude sind Grundformen ohne Innenräume. Schwerkraft wirkt nur auf den Reisenden. [Bericht](qa/REALMS_2026-10-27.md)
- Mythische Wesen und die neuen Fahrzeug- und Flugzeugformen gibt es nur in Godot. Fliegende Gargoyles haben keine Kollision. [Bericht](qa/MYTHIC_FLEET_2026-10-27.md)
- Gegnerrollen, Fahrzeugkanone und Hit-Stop gibt es nur in Godot; Unreal und Unity lesen `enemies.json` noch nicht. [Bericht](qa/ROLES_VEHICLES_2026-10-27.md)
- Drachenflug, Enterhaken, Klettern und Rutschen gibt es nur in Godot. Der Drache kollidiert im Flug nur mit dem Gelände. [Bericht](qa/DRAGON_FLIGHT_2026-10-27.md)
- In Unreal fehlen die Schuppen-, Membran- und Gravur-Shader. Haut und Rüstung sind dort Vertex-Farbe plus PBR-Werte. Die neuen Unreal-Komponenten sind nicht kompiliert. Das CPU-Skinning (Stufe 1 ≈ 14 000 Vertizes) ist nicht gemessen.
- Heldenklassen in Unreal:
  - Verlangsamen wird zu kurzem Festhalten; Phase wirkt dort als Schild.
  - Nahkampf-Passive (Riposte, Drachenblut, Zeitschleppe) und die Brust-Kits fehlen in Unreal, weil der Port keinen Nahkampf und keine prozeduralen Kits hat.
  - Die Klassenwerte sind nicht balanciert gegen Bosse gemessen.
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
