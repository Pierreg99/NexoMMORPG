# Mythische Wesen, Fahrzeugflotte und Flugzeuge · 27.10.2026

Godot 4.6.3, GL Compatibility. Alle Bilder sind echte X11/OpenGL-Aufnahmen mit Mesa-Software-Rendering. Es gibt keine Tablet-Aufnahme und keine Bildratenzusage.
- Wesen: `godot/tests/mythic_capture.gd`
- Fahrzeuge und Flugzeuge: `godot/tests/garage_capture.gd`

[![Gargoyle, Vampirfürst, Chimäre, Hydra](mythic-2026-10-27/mythic.jpg)](mythic-2026-10-27/mythic.jpg)

## Mythische Wesen

Alle vier sind prozedural gebaut (`godot/scripts/mythic.gd`): Lofts entlang von Knochenketten, Köpfe aus Ellipsoiden, Hörner, Krallen, Membranen und Stoff, jeweils auf einem eigenen Skelett.

Ein eigener Shader (`shaders/mythic.gdshader`) gibt die Oberflächen:
- verwitterter Stein mit Rissen und Flechten,
- überlappende Schuppen mit hellem Bauch,
- Haut und Stoff mit einem Umhangfutter in eigener Farbe,
- Fell mit Strähnen.

Alle Clips sind prozedural: Idle, Walk, Run, Fly, Perch, Attack_A, Cast, Hit und Death. Die Köpfe folgen dem Reisenden.

| Wesen | Aussehen | Verhalten (`mythic_ai.gd`) | Gegenspiel |
|---|---|---|---|
| **Gargoyle** | Gebückter Steindämon mit Fledermausflügeln, geschwungenen Hörnern, Fängen, Krallen und Schwanz mit Spitze | Sitzt als Statue auf Anhöhen; die Steinhaut nimmt nur 25 % Schaden. Erwacht bei Annäherung oder Treffer (Augen glühen auf), steigt auf und kreist auf 5,5 m. Stürzt auf eine markierte Stelle und bleibt danach 1,6 s am Boden. | Den Sturz ausweichen und am Boden zuschlagen. Wurzeln holt ihn aus der Luft. |
| **Vampirfürst** | Hagerer Adliger: Gehrock, karminrote Weste, Stehkragen, Umhang mit rotem Futter, bleiche Haut, spitze Ohren, Fänge, lange Krallen, rote Augen | Krallenhieb. Zerfällt in einen Fledermausschwarm und erscheint hinter dem Reisenden. Der Blutbann ist ein roter Strahl für 1,8 s, der verletzt und ihn heilt. | Mehr als 11 m Abstand bricht den Bann. Ausweichen nach dem Erscheinen. |
| **Hydra** | Schuppiger Leib auf vier Beinen, schwerer Schwanz, Rückenplatten, fünf Hälse mit gehörnten Köpfen, Zähnen und grünen Augen | Weltboss, langsam und schwer. Die Köpfe schlagen nacheinander auf markierte Stellen, der mittlere speit Gift (11 m). Bei jedem Fünftel verlorenen Lebens fällt ein Kopf. Nach 9 s wächst er nach und heilt die Hydra um 6 %. | Feuer am Stumpf (Brand, z. B. Magma Forge) verhindert das Nachwachsen. |
| **Chimäre** | Löwe mit Mähne, ein Ziegenkopf mit gedrehten Hörnern auf dem Rücken, ein Schlangenschwanz mit eigenem Kopf | Umkreist den Reisenden und springt aus höchstens 6,5 m an (11 m/s). Der Löwe speit Feuer (8 m Kegel). Der Schlangenschwanz beißt, wer hinter ihr steht. | Nicht hinter ihr stehen; nach dem Sprung zuschlagen. |

**Horte je Großregion** (`enemies.json` → `lairs`):

| Wesen | Horte | Entfernung | Platz |
|---|---|---|---|
| Gargoyle | 3 Paare | 110–520 m | auf der höchsten Stelle in der Nähe |
| Vampirfürst | 2 | 200–700 m | – |
| Chimäre | 2 | 220–760 m | – |
| Hydra | 1 | 280–800 m | bevorzugt am Ufer |

- **Karte:** Hydra und Vampirfürsten erscheinen auf Karte, Kompass und Minikarte.
- **Belohnung:** Erfahrung je nach Rolle, Stufe und Elitestatus; die Hydra gibt am meisten.

## Fahrzeuge

[![Alle zehn Schwebefahrzeuge und sechs Flugzeuge](mythic-2026-10-27/fleet.jpg)](mythic-2026-10-27/fleet.jpg)

**Zehn Schwebefahrzeuge** (`vehicles.json`, Formen in `hover_car_mesh.gd`):

| Fahrzeug | Klasse | Spitze | Besonderheit |
|---|---|---|---|
| Aero Lancer | Sport | 42 m/s | – |
| Nova Cruiser | Luxus | 38 m/s | – |
| Vortex Interceptor | Rennwagen | 48 m/s | Zwillingsrumpf |
| Atlas Hauler | Nutzfahrzeug | 32 m/s | Ladung, Dachbügel |
| **Sky Skiff** (neu) | Schwebemotorrad | 50 m/s | Der Fahrer sitzt sichtbar im offenen Sattel. |
| **Titan Crawler** (neu) | Panzerträger | 28 m/s | Sehschlitz, Rammbügel, Dachbügel |
| **Nebula Liner** (neu) | Luxusgleiter | 40 m/s | durchgehendes Glasdach |
| **Dune Strider** (neu) | Buggy | 40 m/s | Bodenfreiheit, Überrollbügel |
| **Pulse Coupé** (neu) | Stadt | 36 m/s | hohe Kuppel |
| **Rift Phantom** (neu) | Tarnrenner | 52 m/s | flach und breit, Spoiler und Finnen |

**Sechs Flugzeuge** (Formen in `hyperplane_mesh.gd`):

| Flugzeug | Klasse | Spitze | Besonderheit |
|---|---|---|---|
| Stratos Delta | – | – | – |
| Aether Arrow | – | – | – |
| **Manta Wing** (neu) | Nurflügler | 66 m/s | Spannweite 12 m |
| **Atlas Lifter** (neu) | Senkrechtstarter-Transporter | 48 m/s | Schulterdecker, T-Leitwerk |
| **Hornet Gunship** (neu) | Kampfhubschrauber-Jet | 58 m/s | Stummelflügel, doppelte Kanonenkraft |
| **Comet Racer** (neu) | Rennflugzeug | 96 m/s | Entenflügel |

**Bedienung:**
- **Rufen:** `J` ruft ein Auto (Touch „Fahrzeug“), `K` ein Flugzeug (Touch „Flugzeug“). Das Flugzeug landet im Gleitanflug neben dem Reisenden.
- **Modell wechseln:** Erneutes Drücken, solange das Fahrzeug wartet, holt das nächste Modell. So ist jeder Typ von überall erreichbar.
- **Flugzeugkanonen:** Angriff feuert aus den Flügeln, abwechselnd links und rechts, mit Zielhilfe.

**In der Welt:**
- **Am Lager:** bis zu drei Autos.
- **Auf Wiesen:** zwei Flugzeuge je Region, je Region andere Modelle.
- **Lagerwege:** Die Parkplätze halten die Wege vom Lager frei.

## Prüfungen

- **Smoke-Test:** bestanden. Neu geprüft:
  - Jede Großregion hat alle vier Horte.
  - Jedes Wesen baut ein geriggtes Mesh.
  - Der Gargoyle sitzt als Stein, erwacht, steigt auf und stürzt.
  - Der Blutbann verletzt und heilt.
  - Der Vampirfürst erscheint neben dem Reisenden.
  - Ein Hydrakopf trifft.
  - Ein Kopf fällt bei jedem Fünftel des Lebens, wächst nach und heilt; mit Feuer am Stumpf wächst er nicht nach.
  - Die Chimäre springt an.
  - Zehn Fahrzeuge und sechs Flugzeuge werden gebaut.
  - Ein Flugzeug landet auf Ruf.
  - Erneutes Rufen bringt das nächste Modell.
- **`combat_test`:** 53 Prüfungen, bestanden.
- **`open_world_test`:** 760 Prüfungen, bestanden.
- **`worldscale_test`:** 12 Regionen, bestanden.

## Grenzen

- **Nur Godot:** Unreal und Unity lesen die neuen Einträge in `vehicles.json` und `enemies.json`, bauen die neuen Formen aber noch nicht.
- **Flug-Kollision:** Fliegende Gargoyles fliegen ohne Kollision, also auch durch Bäume.
- **Hydra-Köpfe:** Die Köpfe treffen über Markierungen, nicht über die tatsächliche Kopfgeometrie.
- **Feuer am Stumpf:** Es zählt jeder Brand auf der Hydra, nicht nur einer genau am Stumpf.
- **Piloten:** Die Piloten in Flugzeugen bleiben unsichtbar.
