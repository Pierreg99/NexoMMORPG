# Großlandschaften: massiv skalierte Regionen · 26.10.2026

Godot 4.6.3, GL Compatibility. Alle Bilder sind echte X11/OpenGL-Aufnahmen mit Mesa-Software-Rendering. Es gibt keine Tablet-Aufnahme und keine Bildratenzusage.

## Maßstab

| | Vorher | Jetzt |
|---|---|---|
| Erkundbarer Radius | höchstens 72 m | **1000 m** in jeder Region |
| Erkundbare Fläche | etwa 0,016 km² | **etwa 3,1 km²** (rund 190-mal so viel) |
| Sichtweite | etwa 80 m Gelände, dahinter Nebel | Gelände bis zum **Horizont in 5 km** |
| Höhenunterschied | wenige Meter | bis **1160 m** (Frostspire) |
| Punkte von Interesse | 1–2 Lager, 3 Truhen, 2 Steine | **3–5 Lager, 10 Truhen, 6 Erinnerungssteine** |
| Wilde Gegner | 3–5 Patrouillen | dazu **8 Wildnis-Rudel** mit Stufe 1–3 |

Die Nexus-Lichtung mit Lager, Ankern und Portal bleibt exakt erhalten. Kampagne, Spielstände und Tests laufen unverändert weiter.

## Landschaften

`scripts/generate-terrain.py` (numpy) erzeugt für jede Region ein eigenes Höhenfeld:
- **Inneres Feld:** 1025 × 1025 Punkte zu je 2,5 m über 2,56 km.
- **Äußeres Feld:** 257 × 257 Punkte zu je 40 m über 10 km, für den Horizont.
- **Masken:** Abfluss und Sediment.

Die Erzeugung läuft so:
1. Verzerrtes fBm mit Grat-Gebirgen.
2. Regionstypische Formen: Seen, Flüsse, Gletschertäler, Vulkane mit Kratern, Archipele, Moortümpel, Dünen, Tafelberge, Plateaus mit Canyons, geometrische Terrassen und Kraterfelder.
3. Simulierte Regentropfen-Erosion in zwei Durchgängen: erst Täler auf 5 m, dann Rinnen auf 2,5 m.
4. Ein Hangrutsch-Durchgang (Talus).
5. Flüsse und Canyons werden erst danach eingeschnitten, damit Sediment sie nicht wieder füllt.
6. Ein natürlicher Rand umschließt jede Region: Bergkämme, offenes Meer oder ein Lavameer.

[![Reliefkarten aller zwölf Regionen](landscapes-2026-10-26/relief.jpg)](landscapes-2026-10-26/relief.jpg)

| Region | Landschaft | Höhe | Wasser |
|---|---|---|---|
| Auralis Basin | Grünes Becken, großer See, Fluss, Gebirge im Norden | −11 … 628 m | Seen und Fluss (−4 m) |
| Frostspire Peaks | Alpine Gipfel, Gletschertäler, Bergseen, Schneegrenze | −9 … 1160 m | Bergseen (−6 m) |
| Emberforge Range | Drei Vulkane mit Kratern, Basaltebenen, Lavaseen und -ströme | −3 … 619 m | Lava (0,65 m) |
| Tideglass Isles | Hauptinsel, Lagunen, Sandbänke, offenes Meer | −63 … 49 m | Meer (−0,7 m) |
| Verdant Canopy | Bewaldete Hügel, Schlucht, Waldsee | −10 … 512 m | Fluss und See (−3 m) |
| Umbral Mire | Moorland mit flachen Tümpeln, tiefe Rinnen, Hügelkuppen | −3 … 253 m | Moor (−0,7 m) |
| Sunscar Expanse | Dünenfelder, Tafelberge, trockene Wadis | −2 … 342 m | – |
| Celestial Reaches | Terrassierte Plateaus mit bis zu 95 m tiefen Canyons | −94 … 495 m | – |
| Hyper Dimension | Geometrische Stufenlandschaft, Türme | −41 … 495 m | – |
| Quantum Realms | Konzentrische Terrassenringe um den Kern | −28 … 399 m | – |
| Devil Haze Sky | Zerklüftete Inseln über einem Lavameer | −43 … 132 m | Lava (0,65 m) |
| Endworld | Kraterfeld mit Felsnadeln | −34 … 630 m | – |

## Darstellung in Godot

- **`terrain_field.gd`:** liest das Höhenfeld (28 ms Laden; 2,8 µs pro Höhenabfrage). `world_rules.gd` fragt dort jede Höhe ab. Ohne gestagte Daten gilt das alte analytische Gelände.
- **`terrain_stream.gd`:** streamt das Gelände als Quadtree aus Kacheln mit 16 × 16 Zellen.
  - Nahe Kacheln messen 40 m (2,5 m pro Zelle), entfernte bis 2,5 km.
  - Schürzen unter den Kanten verhindern Risse zwischen Detailstufen.
  - Fehlende Kacheln entstehen mit einem Zeitbudget pro Bild.
- **Kollision:** Zwei Höhenfeld-Fenster auf dem 2,5-m-Raster. Ein festes Fenster deckt die Lichtung ab, ein mitwanderndes folgt dem Reisenden.
- **Ferne Gegner:** Patrouillen weiter als 150 m vom Reisenden ruhen auf dem Boden.
- **`terrain.gdshader`:** Schneegrenze, Sandstrände, feuchte Uferlinie und erodierte Rinnen (aus der Abfluss-Maske). Dazu helle Sedimentfächer, Fels an steilen Hängen in zwei Maßstäben und Texturen ohne sichtbare Kachelung bis in die Ferne. Ferner Boden geht in die Regionsfarbe über.
- **`wild_flora.gd`:** streamt die Vegetation der Region um die Kamera, in gleicher Dichte wie auf der Lichtung.
  - Wälder und Wiesen folgen einer Waldmaske.
  - Keine Bäume an Steilhängen, im Wasser, in Lava oder über der Baumgrenze.
  - Bäume und Felsen bekommen Kollision.
  - Waldsilhouetten reichen 0,65–1,8 km weit (je nach Grafikprofil) und lösen sich dort auf, wo die echten Bäume beginnen.
- **Atmosphäre:**
  - Dünner Dunst bis zum Horizont, Nebel in den Tälern, Luftperspektive, Kamera-Sichtweite 2,6/5/8 km, Schattenreichweite 45/90/140 m.
  - **Wetter je Region** (`weather.gd`): Schnee, Nieselregen mit Glühwürmchen, Asche mit Glut, Flugsand, Pollen und Laub, Funkeln und Lichtpunkte.
- **Wasser:** Seen, Flüsse, Meer und Lava teilen sich je Region eine Spiegelhöhe bis zum Horizont. Tiefes Wasser hält den Reisenden in jeder Region auf.

[![Panoramen: Luftbild und Wanderblick je Region](landscapes-2026-10-26/vistas-1.jpg)](landscapes-2026-10-26/vistas-1.jpg)

[![Panoramen: Luftbild und Wanderblick je Region](landscapes-2026-10-26/vistas-2.jpg)](landscapes-2026-10-26/vistas-2.jpg)

## Inhalte in der weiten Welt

- **Verteilung:** Lager, Truhen und Erinnerungssteine verteilen sich über den Kilometer. Jeder Ort ist zu Fuß vom Lager erreichbar; das wird über eine Erreichbarkeitskarte des Geländes geprüft.
- **Neue Erinnerungstexte:** sechs Texte je Region statt zwei.
- **Wegsteine:** Jeder gelesene Erinnerungsstein wird ein Ziel der Schnellreise.
- **Wildnis-Rudel:** Acht Rudel ziehen durch das offene Land. Weiter draußen sind sie stärker: höhere Stufe, mehr Leben und Schaden, mehr Erfahrung und Gold.
- **Karten:** Die Weltkarte zeigt das Relief der ganzen Region mit 20-m-Höhenlinien, Seen, Flüssen und Lava. Die Minikarte zeigt einen größeren Ausschnitt.

## Alle Clients

- **Gemeinsame Daten:** `unreal/Content/Data/terrain.json` und `terrain/<region>.bin.gz`, zusammen 23 MB. Godot bekommt sie über `prepare-godot-assets.py`, der Android-Export nimmt sie mit.
- **Unreal:** `NexoTerrainField.h` liest dieselben Felder. `Tests/terrain.cpp` (in `verify.py`) prüft alle 12 Regionen gegen die Referenzpunkte in `terrain.json` auf 1 mm genau: bestanden.
- **Unity:** `NexoTerrainField.cs` und ein Test in `CoreTests` tun dasselbe. In dieser Umgebung gibt es kein .NET; der Test läuft im Workflow `unity-core`.
- **Offen:** Das gestreamte Gelände, die Vegetation und das Wetter gibt es bisher nur in Godot. Unreal und Unity rendern weiter die kleine Region.

## Prüfungen

- **Syntax:** alle geänderten Skripte bestehen `--check-only`.
- **Smoke-Test:** bestanden, 0 Fehler. Neu geprüft für alle 12 Regionen:
  - Das Gelände wird gestreamt und reicht bis zum Horizont.
  - Die Wildnis trägt Vegetation.
  - Es gibt Wildnis-Rudel.
  - Die Punkte von Interesse liegen weiter als 300 m verteilt.
  - Die Kollision trägt den Reisenden auch 580 m draußen.
- **`open_world_test`:** bestanden, 760 Prüfungen, 0 Fehler.
  - Nahe Ziele werden physisch abgelaufen, ferne über die Erreichbarkeitskarte (10-m-Raster) geprüft: 22–26 von 22–26 Zielen je Region erreichbar.
  - Speichern und Laden behält bis zu 5 Lager und 6 Erinnerungssteine (vorher 2 Bits).
  - Die Erwartungen nach Balance- und Klassen-Pass sind nachgezogen (Brand, Abklingzeit, sieben Menü-Tabs).
- **`unreal/Tools/verify.py`:** alle portablen Prüfungen bestanden, einschließlich `portable-terrain`.
- **Aufnahmen:** `godot/tests/landscape_capture.gd` (Luftbild und Wanderblick je Region).

## Grenzen

- Bildrate, Speicher und Ladezeit auf dem Tablet sind nicht gemessen.
  - Das Gelände hat in Auralis rund 109 000 (Performance), 122 000 (Balanced) und 152 000 Dreiecke (Cinematic).
  - Der Erstaufbau dauert 0,2–0,3 s auf dem Desktop.
  - Vegetation und Wetter folgen den Grafikprofilen.
- Flüsse liegen auf der Spiegelhöhe ihrer Region, fließen also nicht bergab. Es gibt keine Wasserfälle.
- Ferne Gegner ruhen, solange niemand in der Nähe ist.
- Die Höhenfelder sind fest erzeugt. Sie ändern sich erst, wenn der Generator neu läuft.
