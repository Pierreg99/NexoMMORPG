# Verbundene Welten, eigene Starts, Fahrzeugsteuerung und sichere Spawnpunkte · 27.10.2026

Godot 4.6.3, GL Compatibility. Alle Bilder sind echte X11/OpenGL-Aufnahmen mit Mesa-Software-Rendering (`godot/tests/links_capture.gd`, 1280 × 720). Es gibt keine Aufnahme von einem echten Gerät.

## Vorher

Jede Karte begann gleich: am selben Lagerplatz (−6, 0), mit denselben Kisten, Fässern und demselben Lagerfeuer, demselben Portalring, demselben Dreieck aus drei Ankern und demselben Kamerablick. Die Welten hingen nur über das Menü zusammen.

## Weltenwege

[![Die acht Torarten](worlds-linked-2026-10-27/gates.jpg)](worlds-linked-2026-10-27/gates.jpg)

Die Datei `unreal/Content/Data/connections.json` legt 22 Wege zwischen den 20 Welten fest; jede Welt hat 1–4 Nachbarn.

| Weg | Art | Verbindet |
|---|---|---|
| Waldstraße | Straße | Auralis ↔ Verdant |
| Nordpass | Bergpass | Auralis ↔ Frostspire |
| Küstenweg | Küstenweg | Auralis ↔ Tideglass |
| Moorpfad | Straße | Verdant ↔ Umbral |
| Feenkreis | Feenkreis | Verdant ↔ Fantasiewelt |
| Glutpass | Bergpass | Frostspire ↔ Emberforge |
| Sternenstiege | Himmelsweg | Frostspire ↔ Celestial |
| Dünenküste | Küstenweg | Tideglass ↔ Sunscar |
| Aschestraße | Straße | Sunscar ↔ Emberforge |
| Totenfluss | Abstieg | Umbral ↔ Unterwelt |
| Höllenschlund | Abstieg | Emberforge ↔ Hölle |
| Wolkenbrücke | Himmelsweg | Celestial ↔ Überwelt |
| Himmelstreppe | Himmelsweg | Überwelt ↔ Himmel |
| Hyperriss | Dimensionsriss | Celestial ↔ Hyper-Dimension |
| Quantenriss | Dimensionsriss | Hyper-Dimension ↔ Quantum Realms |
| Dunstriss | Dimensionsriss | Quantum Realms ↔ Devil Haze Sky |
| Blutportal | Abstieg | Devil Haze Sky ↔ Dämonenwelt |
| Weltende | Dimensionsriss | Devil Haze Sky ↔ Endworld (versiegelt, bis die drei Dimensionen gesichert sind) |
| Schlund der Verdammten | Abstieg | Hölle ↔ Dämonenwelt |
| Sternenaufzug | Sternenaufzug | Celestial ↔ Mond Selene |
| Sternensprung | Sternenaufzug | Mond Selene ↔ Xeno Prime |
| Seelenpfad | Feenkreis | Unterwelt ↔ Fantasiewelt |

**Tore** (`scripts/world_links.gd`):
- **Lage:** Jedes Tor steht in seiner Himmelsrichtung 130–280 m vom Lager. Der Boden ist eben, trocken und zu Fuß erreichbar, frei von Zielen, Patrouillenheimen und den Gebäuden der Reiche.
- **Acht Bauformen:**
  - Straße: Steinbogen mit Laternen und Wegweiser
  - Bergpass: Felsnadeln mit Gebetsfahnen und Steinmann
  - Küstenweg: Treibholzbogen mit Netzen und Leuchtfeuer
  - Abstieg: versunkener Steinring mit Stufen in leuchtende Tiefe, umringt von Stacheln
  - Himmelsweg: Sockel, Lichtstufen, kreisender goldener Ring
  - Dimensionsriss: drehender Kristallring mit schwebenden Splittern
  - Feenkreis: leuchtende Pilze um ein Lichtbecken
  - Sternenaufzug: Plattform mit Lichtsäule in den Himmel
- **Portal:** Jedes Tor zeigt ein durchscheinendes Schimmern in der Farbe der Zielwelt, ein Schild mit Ziel und Wegnamen und einen Marker auf Karte, Kompass und Minikarte.

**Reisen:**
- **Benutzen:** „E / Y · Straße nach Verdant Wilds“ bzw. die Aktion-Taste. Der Warp-Tunnel färbt sich in der Zielwelt.
- **Ankunft:** Man kommt **am Gegentor** an, mit Blick in die neue Welt, und liest „Ankunft über Waldstraße · …“. Das Lager ist nur noch der Start über das Menü.
- **Schnellreise und Tagebuch:** Tore sind Schnellreiseziele. Das Tagebuch listet „Wege aus …“ mit Richtung, z. B. „Waldstraße → Verdant Wilds · Straße · im Nordosten“.

## Eigener Start je Welt

[![Starts: Auralis, Frostspire, Emberforge, Umbral, Celestial, Verdant, Mond Selene, Xeno Prime](worlds-linked-2026-10-27/starts.jpg)](worlds-linked-2026-10-27/starts.jpg)

Neben dem Lager steht jetzt das Ankunftsgebäude der Welt (`scripts/camp_kits.gd`). Der Gastgeber wartet an der Tür:

| Welt | Ankunft | Gastgeber |
|---|---|---|
| Auralis | Wiesenlager mit Zelten und Fahne | Mira, Lagerverwalterin |
| Frostspire | Eishütte mit Schornstein und Eiskristallen | Bjarne, Hüttenwirt |
| Emberforge | Schmiede mit glühender Esse und Amboss | Torgal, Schmied |
| Tideglass | Bootshaus auf dem Steg | Nerea, Fährfrau |
| Verdant | Baumhaus mit Leiter | Fenn, Waldläufer |
| Umbral | Pfahlhütte mit schwebenden Irrlichtern | Moira, Moorhexe |
| Sunscar | Karawanensegel mit Kisten und Krügen | Rashid, Karawanenführer |
| Celestial | Observatorium mit Teleskop | Astra, Sternkundige |
| Hyper-Dimension, Quantum Realms | Labore mit kreisenden Würfeln | Vex, Quill |
| Devil Haze Sky, Hölle | Bunker mit Feuerschalen und Pfählen | Kael, Mammons Knecht |
| Endworld | Ruinenlager | der letzte Wächter |
| Unterwelt | Fährhaus am Totenfluss | Charons Lehrling |
| Überwelt | Windstation mit Windsack | Aeris |
| Himmel | Pilgerrast mit Säulen | Seraphine |
| Dämonenwelt | Schattenzelt mit Runen | Lilith |
| Fantasiewelt | Pilzherberge | Oberon |
| Mond Selene | Landekapsel mit Gangway | Kommandantin Vega |
| Xeno Prime | Forschungskuppel mit Ringen | Xa'thul |

- **Start:** Man tritt aus der Tür dieses Gebäudes. Der erste Blick kommt von der Lagerseite zurück auf Tür und Gebäude.
- **Begrüßung:** Der Gastgeber begrüßt, nennt die Wege aus der Welt und warnt, z. B. „Bjarne, Hüttenwirt: Willkommen in Frostspire Peaks. Von hier: Nordpass nach Auralis Basin, Glutpass nach Emberforge Range, Sternenstiege nach Celestial Fields. Bleib auf dem Pfad, die Gletscherspalten sind tief.“
- **Platz:** Das Gebäude steht 11–22 m vom Lager. Es hält Abstand zu Requisiten, Händlerin, Kopfgeldgeberin, Ankern, Portal, Parkplätzen, Flugwiesen, Patrouillenheimen und den Wegen.

## Fahrzeugsteuerung

| Problem | Behebung |
|---|---|
| **Stick oder Touch nahm beim Lenken das Gas weg:** Stick seitlich hieß kein Gas, und im Stand lenkte das Auto kaum. | Den Stick dorthin schieben, wohin es gehen soll. Die Neigung ist das Gas, der Winkel lenkt, Zurückziehen bremst und fährt rückwärts. Die Tastatur bleibt bei W/S und A/D. Die Schwebepolster drehen auch aus dem Stand, wenn Gas gegeben wird. |
| **Keine Pedale am Gamepad.** | RT ist Gas, LT Bremse, sobald man sie benutzt; RB oder L3 ist Boost. |
| **Flugzeuge konnten mit Touch oder Gamepad nicht sinken.** | Sinken mit Block (Touch), LT (Gamepad) oder weiterhin Z. Das gilt auch beim Drachenflug. |
| **Stick loslassen bremste das Flugzeug in der Luft bis zum Stillstand.** | In der Luft hält ein losgelassener Stick das Tempo (Tempomat); nur Zurückziehen bremst. |
| **Die Kamera ließ sich beim Fahren nicht umsehen.** | Die Verfolgerkamera wartet 1,4 s nach dem Umsehen und schwenkt dann zurück. Das gilt für Auto, Flugzeug und Drache. |
| **Touch-Tasten passten nicht zum Fahrzeug, und die Hinweise nannten Tastaturtasten.** | Im Fahrzeug zeigt das Touch-Feld nur, was es steuert, z. B. Kanone, Hüpfer, Drift, Boost, Aussteigen bzw. Steigen, Sinken, Feueratem, Rolle. Hinweise zeigen die Tasten des benutzten Geräts, dazu km/h, Höhe und Kanonenhitze. |

## Sichere Spawnpunkte

`scripts/safety.gd`:
- **Wo gilt es:** beim Betreten einer Welt, beim Wiederbeleben im Lager, bei Schnellreise, an Toren und beim Aussteigen aus Auto oder Flugzeug, beim Absteigen vom Drachen und beim Verlassen des Hyper-Risses.
- **Der Ort:** Er wird auf Ringen um das Ziel gesucht. Der Boden muss begehbar, trocken (kein tiefes Wasser, keine Lava) und vom Lager aus erreichbar sein. Frei heißt: Eine Kapsel überlappt keine Felsen, Bäume, Gebäude, Fahrzeuge oder Gegner, und lebende Gegner sind mindestens 10 m entfernt (Lagerwächter 8 m). Gelände und Kollision am Ziel werden vor dem ersten Physikbild aufgebaut.
- **Schutz bei Ankunft:** 4 s, nach dem Wiederbeleben 6 s. In dieser Zeit gibt es keinen Schaden und keine Lava, und Gegner greifen nicht an. Ein Schimmer zeigt den Schutz.
- **Wiederbeleben:** Kreaturen, die den Reisenden bis ins Lager gejagt haben, gehen vorher heim.
- **Patrouillen:** Besiegte Patrouillen kehren erst zurück, wenn der Reisende mehr als 30 m von ihrem Heim entfernt ist.

## Prüfungen

- **Smoke-Test:** bestanden. Neu geprüft:
  - Jede der 20 Welten hat für jeden ihrer Wege ein Tor und ihr eigenes Ankunftsgebäude.
  - Das Tor in Auralis führt nach Verdant; man kommt am Gegentor an, nicht im Lager. Das Tagebuch nennt die Wege.
  - Das Tor nach Endworld bleibt ohne die drei Dimensionen versiegelt.
  - Frostspire beginnt an Bjarnes Hütte, und Bjarne nennt den Nordpass.
  - Die Stick- und Triggerzuordnung stimmt. Ein seitlich geschobener Stick lenkt und fährt.
  - Das Touch-Feld zeigt im Auto die Autosteuerung und zu Fuß wieder alles.
  - Das Flugzeug hält im Flug das Tempo und sinkt auf Befehl.
  - Keine Ankunft liegt direkt neben einem Gegner; eine Ankunft über Wasser oder Lava rückt an Land.
  - Der Ankunftsschutz blockt Treffer.
  - Verfolger gehen beim Wiederbeleben heim, und besiegte Patrouillen erscheinen nicht unter den Füßen.
- **Weitere Tests:**
  - `combat_test`: 53 Prüfungen, bestanden.
  - `campaign_test`: bestanden.
  - `open_world_test`: 1304 Prüfungen, bestanden.
  - `worldscale_test`: 20 Welten, bestanden; Flora-Budgets und Laufwege zu Ankern und Portal sind mit Toren und Ankunftsgebäuden geprüft.
- **Unreal-Datentest:** `python3 unreal/Tests/test_data.py` ist bestanden.

## Grenzen

- **Tore:** Es sind Grundformen ohne Innenräume. Die Reise läuft über den Warp-Tunnel und lädt die Zielwelt neu; es gibt keinen nahtlosen Übergang.
- **Wegnetz:** Es ist eine Setzung (`connections.json`), keine Geografie aus den Höhenfeldern.
- **Ziel jeder Welt:** Es bleibt gleich (drei Wächter, drei Anker, Portal). Nur Ankunft, Gebäude, Gastgeber, Wege und Himmel unterscheiden sich.
- **Tests:** Sie starten weiter am gemeinsamen Lagerplatz; nur die Prüfung zu Frostspire startet an der Tür.
- **Nicht auf echtem Gerät getestet:** Fahrgefühl mit Stick und Gamepad.
- **Nur Godot:** Unreal und Unity lesen `connections.json` nicht.
