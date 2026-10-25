# Hyperfuture · Open World, Holo-Interface, Superkräfte, Drachen · 25.10.2026

Dieser Pass öffnet die zwölf Regionen zu einer erkundbaren offenen Welt. Er gibt dem Godot-Client ein durchgehend futuristisches Holo-Interface, macht jede Fähigkeit zu einer eigenen sichtbaren Superkraft und lässt Drachen und Tiere auf den Spieler reagieren. Grundlage ist der Kampfpass desselben Tages: Combos je Waffe, gehaltene schwere Schläge, Ausweichen mit Unverwundbarkeitsfenster, Blocken und Parade, Ausdauer, Zielerfassung und eine prozedurale Posen-Ebene auf allen vier Figuren-Skeletten ([Posen](combat-2026-10-25/poses.jpg), [53 Kampfprüfungen](combat-2026-10-25/combat-test.json)). Neu ist außerdem eine Vollbild-Weltkarte (M oder „Karte“) mit Relief aus dem Gelände, Höhenlinien, Wasser, Lava, allen Orten und Legende; sie ist noch nicht gerendert geprüft. Ebenfalls neu und noch nicht gerendert geprüft ist der **Nexus-Außenposten** je Region. Er steht auf einer ebenen, deterministisch gewählten Fläche und besteht aus:

- einem 22 m hohen, sich verjüngenden Sechseck-Turm mit Leuchtfugen, rotierender Doppelring-Krone und Leuchtfeuer,
- vier Lichtpylonen mit schwebenden Ringen und Energiestrahlen,
- prozeduralen Holo-Werbetafeln, einer Sechseck-Plaza und einer Landeplattform für Hover-Autos.

Alle Bilder sind tatsächliche Godot-4.6.3-Frames: X11/OpenGL Compatibility, Mesa llvmpipe (Software-Rendering). Auf einem Android-Gerät wurde nichts gemessen; FPS-, Thermik- und Geräteabnahme stehen aus.

![Holo-HUD mit Regionstitel, Kompass, Minikarte und Fähigkeitsleiste](hyperfuture-2026-10-25/hud-title.jpg)

## Offene Welt

- **Erkundbarer Radius aus dem echten Gelände.** Er wird in Ringen zu je 48 Proben gemessen und endet dort, wo mehr als 15 % zu steil oder zu tief sind; das Maximum ist 72 m. Frostspire erreicht 35 m, Tideglass 36 m, Celestial 28 m, alle anderen 72 m. Die Kernzone von 24 m bleibt die Kampagnenbühne.
- **Orte pro Region**, deterministisch je Region:
  - Händlerin Lyra und Späherin Ilka im Lager.
  - 1–2 Feindlager mit Lagerwachen und einem Lagerhauptmann.
  - Eine Lagertruhe je Lager, drei freie Truhen, zwei Erinnerungssteine mit Regionsgeschichte.
- **Feindlager kämpfen gemeinsam.** Wird eine Wache gesehen oder getroffen, alarmiert sie das ganze Lager. Der Hauptmann hat das 2,4-fache Leben, 1,5-fachen Schaden und die dreifache Erfahrung. Lager bleiben besiegt; wilde Patrouillen kehren nach 45 s zurück.
- **Wirtschaft.** Truhen enthalten Gold und Verbrauchsgüter, Lagertruhen zusätzlich Schätze. Lyra verkauft 11 Waren und kauft zu 40 % zurück; Kristall und Artefakt sind reine Verkaufsware. Jedes Rüstungsteil im Gepäck senkt erlittenen Schaden um 4 %.
- **Kopfgeld je Region.** Annehmen, Lager befreien, Lohn abholen; der Lohn wird nur einmal ausgezahlt.
- **Gefahren.** Lava in Emberforge und Devil Haze Sky verursacht 22 Schaden pro Sekunde. Flaches Wasser bremst, tiefes Wasser ist nicht begehbar.
- **Feste Welt.** Erreichbare Findlinge, das Realm-Tor mit Fallgatter und die Quantum-Pylonen haben echte Kollision.
- **Telegraphierte Angriffe.** Gegner holen 0,45 s aus; „!“ und die Angriffsanimation warnen, bevor der Treffer landet. Wer bis dahin außer Reichweite ist, wird nicht getroffen.

| Feindlager | Truhe | Erinnerungsstein |
|---|---|---|
| ![](hyperfuture-2026-10-25/enemy-camp.jpg) | ![](hyperfuture-2026-10-25/chest.jpg) | ![](hyperfuture-2026-10-25/memory-stone.jpg) |

## Holo-Interface

- **Glaspaneele** mit abgeschrägten Ecken, Neonkante, feinen Scanlines und einem langsamen Lichtstreifen; der Streifen stoppt bei „Weniger Umgebungsbewegung“.
- **Schriften**: Exo 2 für Text und Zahlen, Orbitron für Titel. Beide stehen unter SIL OFL 1.1; Herkunft und Prüfsummen stehen in `assets/fonts/README.md`.
- **Statusmodul.** Leben, Ausdauer und Erfahrung sind segmentierte Neonbalken; ein heller Nachlauf zeigt verlorenes Leben.
- **Fähigkeitsleiste** mit Vektorsymbolen je Kraft und radialer Abklingzeit. Ein Kompass zeigt Himmelsrichtungen, das Ziel und nahe Orte; dazu kommt eine kamerabezogene Minikarte mit Regionsgrenze (M wechselt den Maßstab).
- **Hinweise und Feedback.** Ein Interaktionshinweis erscheint in der Nähe von Orten. Treffer erzeugen eine rote Randvignette, bei wenig Leben pulsiert sie. Beim Betreten einer Region erscheint eine Titelkarte.
- **Touch-Steuerung** erscheint nur auf Touch-Geräten oder nach dem ersten Touch-Ereignis.

**Menü mit sechs Tabs.**
- Reise: Kampagnenjournal und Erkundungsstand der Region.
- Inventar: Gegenstandsbeschreibung und Händlerwert.
- Fähigkeiten: Belegung und Wirkung jeder Kraft.
- Figur.
- Steuerung: Kamera Maus/Touch, rechter Stick, Kameraabstand, umgekehrte Kamera, Sprint umschalten.
- Grafik.

Alle Einstellungen werden gespeichert. Das Händlerfenster nutzt denselben Stil.

| Fähigkeiten | Steuerung | Händlerin |
|---|---|---|
| ![](hyperfuture-2026-10-25/menu-abilities.jpg) | ![](hyperfuture-2026-10-25/menu-controls.jpg) | ![](hyperfuture-2026-10-25/shop.jpg) |

## Superkräfte

Jede der neun Fähigkeiten hat eine eigene Spielwirkung und einen eigenen Effekt aus additiven Energie-Meshes und CPU-Partikeln. Beides ist für den Kompatibilitäts-Renderer und Mobilgeräte gebaut; die Partikelzahl folgt dem Grafikprofil.

| Fähigkeit | Wirkung | Effekt |
|---|---|---|
| Magma Forge | Treffer und 6 Brandticks | Lava-Schockwelle, Magmastacheln, Glut |
| Coral Surge | Rückstoß | aufsteigende Wasserwand, Gischt |
| Rime Barrier | 2 s Schutz, verlangsamt Gegner 3 s | facettierte Eiskuppel, Eissplitter, Schnee |
| Rootstrider Call | 4 s festgehalten | Wurzeln brechen an jedem getroffenen Gegner hervor |
| Shade Step | kurz unberührbar | Nachbilder entlang des Sprints, Rauch |
| Star Rift | zieht Gegner heran | Sternenwirbel mit einströmendem Licht |
| Hyper Fold | unberührbar, Schaden am Zielpunkt | sich faltende Würfel an Start und Ziel |
| Quantum Echo | wiederholt sich mit halber Kraft | Schockwelle, aufsteigende Scanringe, Glitch-Würfel |
| Devil Nova | stärkster Treffer mit Rückstoß | Feuerkugel, Schockring, Flammen |

Abklingzeiten sinken um 1 % je Stufe, höchstens um 25 %. Schriftrollen setzen alle Abklingzeiten zurück. Treffer erzeugen Funken.

![Alle neun Superkräfte](hyperfuture-2026-10-25/powers-sheet.jpg)

## Drachen und Tiere

Der Regionsdrache folgt einem 60-Sekunden-Zyklus: Er sitzt, startet, kreist in Schräglage über der Region und landet wieder. Bodentiere fliehen, wenn man sich ihnen auf 7 m nähert, und kehren danach zurück. Bei „Weniger Umgebungsbewegung“ bleiben Drache und Tiere ruhig.

| Drache im Flug | Treffer |
|---|---|
| ![](hyperfuture-2026-10-25/dragon-flight.jpg) | ![](hyperfuture-2026-10-25/hit-sparks.jpg) |

## Prüfungen

```bash
godot --headless --path godot --script res://tests/open_world_test.gd -- --open-world-report=$PWD/build/open-world/open-world-test.json
DISPLAY=:97 godot --path godot --display-driver x11 --rendering-method gl_compatibility --audio-driver Dummy --script res://tests/holo_capture.gd -- --holo-dir=$PWD/build/holo
DISPLAY=:97 godot --path godot --display-driver x11 --rendering-method gl_compatibility --audio-driver Dummy --script res://tests/power_capture.gd -- --powers-dir=$PWD/build/powers
```

**Open-World-Test: 372 Prüfungen, 0 Fehler** ([open-world-test.json](hyperfuture-2026-10-25/open-world-test.json)). Er prüft:
- Radius und Orte in allen zwölf Regionen.
- Echte CharacterBody3D-Wege mit einfacher Ausweichsteuerung vom Lager zu jeder Truhe, jedem Stein und jedem Lager: alle 100 Ziele wurden erreicht.
- Regionsgrenze.
- Truhen, Lagertruhe, Händler, Kopfgeld, Lageralarm und telegraphierte Treffer.
- Lager ohne Wiederkehr, Rüstung, Schriftrolle und Lava.
- Ziehen, Brand, Verlangsamung, Phasenframes und Zielpunkt-Treffer.
- Abklingzeit-Skalierung, Einstellungen und isolierte Speicherfortsetzung.

Die Holo-Aufnahme bestätigt, dass das Menü in ein kleines Querformat passt ([holo.json](hyperfuture-2026-10-25/holo.json)). Die Effekt-Aufnahme bestätigt den Drachen im Flug und fliehende Tiere ([powers.json](hyperfuture-2026-10-25/powers.json)).

**Regressionen.** Grün waren Regeln, Smoke-Test, Kampagne (91 Würfe), Kampf (53 Prüfungen), Worldscale sowie `visual`, `graphics`, `cinematic` und `overdrive`. Den Worldscale-Test habe ich angepasst: Er zählt nur noch die wilden Patrouillen, weil Lagerwachen dazukommen.

**Nicht erneut gelaufen.** Nach den letzten Änderungen (Effekte, Drachenflug, Tierflucht) liefen nur Smoke, Kampf und Kampagne erneut. `infernal_capture` und `quantum_capture` wurden in diesem Durchlauf abgebrochen und sind offen.

**Grenzen.**
- Die Wegprüfung nutzt einen einfachen Ausweich-Läufer, keine Navigation.
- Partikel laufen in Echtzeit-Frames; die Effektbilder zeigen feste Zeitpunkte.
- Die Drachen fliegen eine Bahn ohne Hindernisvermeidung.
