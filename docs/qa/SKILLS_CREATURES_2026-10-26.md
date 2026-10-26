# Fähigkeiten, Balance, Tiere, Feen und Wächter-Designs · 26.10.2026

Godot 4.6.3, GL Compatibility. Alle Bilder sind echte X11/OpenGL-Aufnahmen mit Mesa-Software-Rendering. Es gibt keine Tablet-Aufnahme und keine Bildratenzusage.

## Fähigkeiten: eigene Animation und eigene Effekte

Jede Wirkung hat jetzt eine eigene Wirk-Animation. Das sind 9 Fähigkeiten, 18 Klassenfähigkeiten und 4 Overdrives, zusammen 31 Posen in `combat_pose.gd` (`CASTS`).
- **Ablauf:** Jede Pose hat zwei Schlüsselstellungen, Ausholen und Auslösen, mit eigenem Timing. Dazu kommen das Absinken des Körpers (Knien, Ducken, Abheben) und bei Wirbeln ganze Drehungen.
- **Steuerung:** `combat.cast_style` wählt die Pose. Gesetzt wird sie von `game._cast`, `heroes.cast` und den Overdrives.

Die 18 Klassenfähigkeiten haben außerdem eigene Effekte in `skill_fx.gd`. Sie nutzen nicht mehr den Effekt einer Fähigkeit.
- **Aufbau:** additive Energieflächen und CPU-Partikel, damit es mit GL Compatibility und auf Mobilgeräten läuft.
- **Grafikprofil:** Partikelmengen folgen dem gewählten Profil.

[![Alle 27 Wirkungen im Moment des Auslösens](skills-2026-10-26/skills.jpg)](skills-2026-10-26/skills.jpg)

| Klasse | Klassenfähigkeit | Abkl. | Animation | Effekt |
|---|---|---|---|---|
| Wächter | Bollwerk | 12 s | Schild hoch, Stampfer | Sechs Hex-Energiewände steigen auf, dann ein Stampfring |
| Magier | Arkannova | 12 s | Lange Aufladung über dem Kopf | Runenkreis, Implosion, violette Nova mit Blitzbögen |
| Unterstützer | Relaisfeld | 11 s | Zwei Hände setzen das Feld | Drei Relais-Pylonen, verbunden durch Strahlen, grünes Feld |
| Handwerker | Geschützimpuls | 14 s | Zielruf mit erhobenem Arm | Drei Geschosse fallen vom Himmel, je Puls Explosion und Rauch |
| Duellant | Klingenwirbel | 9 s | Sprint mit einer Drehung | Drei gekreuzte Lichtsicheln entlang des Sprints |
| Heiler | Heilwelle | 14 s | Arme zum Himmel | Lichtsäule, aufsteigende grüne Funken, Blätter auf der Welle |
| Fährtenleser | Fangnetz | 9 s | Wurf nach vorn | Leuchtendes Netz fliegt im Kegel, entfaltet sich, fällt |
| Beschwörer | Astralgeist | 16 s | Beschwören mit beiden Armen | Durchscheinender Geist mit vier Pulsen |
| Sammler | Magnetfeld | 10 s | Arme ziehen nach innen | Gekrümmte Feldlinien, kreisende Münzen |
| Kundschafter | Sprintimpuls | 12 s | Tiefer Sprinterstart | Windstoß, Speedlines, Lichtspur bis zur Landung |
| Berserker | Wirbelsturm | 10 s | Drei volle Drehungen | Blutroter Klingentornado |
| Paladin | Heiliges Gericht | 13 s | Kniefall, Lanze rammen | Goldene Lichtlanze, Kreuzglyphe im Boden, Halo |
| Nekromant | Todesgriff | 12 s | Klauengriff nach oben | Knochenklauen unter den Zielen, Seelen strömen zum Nekromanten |
| Elementarist | Elementsturm | 13 s | Würfe mit Vierteldrehung | Feuer-, Frost- und Blitzkugeln nacheinander |
| Schattenklinge | Schattensprung | 9 s | Tiefer Ausfallschritt | Rauch am Start, violettes Schnittkreuz an der Landung |
| Waldläufer | Pfeilhagel | 9 s | Bogen zum Himmel spannen | Salve leuchtender Pfeile über den Kegel |
| Chronomant | Zeitriss | 12 s | Zeigergesten | Rückwärts laufendes Zifferblatt unter einer Zeitkuppel |
| Drachenritter | Drachenodem | 11 s | Breiter Stand, langer Atem | Feuerkegel mit Glut und versengtem Boden |

## Balance

`scripts/balance.py` bewertet jede Fähigkeit als **Wert pro Sekunde Abklingzeit**. In den Wert gehen ein:
- **Schaden** × Reichweite. Die Fläche wird an einem 5-m-Kreis gemessen; Kegel zählen anteilig.
- **Brand, Echo und Pulse.**
- **Kontrolle:** Festhalten, Verlangsamen, Stoß.
- **Schutz:** Schild, Phase, Heilung, Lebensraub.
- **Bewegung:** Sprint, Hast.

Heldenklassen bekommen einen Score aus Angriff × Verteidigung × Nutzen. Passiv und Klassenfähigkeit sind eingerechnet.

Fähigkeiten und Klassenfähigkeiten müssen innerhalb von ±12 % des Mittels liegen, Klassen innerhalb von ±8 %. `unreal/Tests/test_data.py` ruft das Skript auf und schlägt fehl, wenn ein Wert das Band verlässt. **Stand: alle im Band.**

| Fähigkeit | Schaden | Abkl. | Wert/s | Änderung |
|---|---|---|---|---|
| Magma Forge | 24 + Brand 2,5 | 6 s | 6,60 | 40 + Brand 4 → 24 + Brand 2,5 (war fast doppelt so stark) |
| Coral Surge | 22 | 6 s | 6,50 | 28 → 22 |
| Rime Barrier | 10, Schild 2,5 s | 7 s | 6,71 | Frost macht jetzt 10 Schaden; Abklingzeit 10 → 7 s, Schild 2 → 2,5 s |
| Rootstrider Call | 26, Festhalten 4 s | 8 s | 6,58 | 20 → 26 |
| Shade Step | Phase 0,55 s, Sprint | 3 s | 6,16 | Phase 0,35 → 0,55 s, Abklingzeit 4 → 3 s |
| Star Rift | 32, Sog | 8 s | 6,50 | unverändert |
| Hyper Fold | 36, Phase | 7 s | 6,44 | 30 → 36 |
| Quantum Echo | 18 + Echo | 7 s | 6,64 | 25 → 18 |
| Devil Nova | 48 | 9 s | 6,53 | 55 → 48 |

Klassenfähigkeiten: Mittel 5,47, Spanne −8 % (Drachenodem) bis +8 % (Schattensprung). Klassen: Mittel 1,162, Spanne −6 % (Heiler, Nekromant) bis +7 % (Wächter). Die vollständigen Tabellen gibt `python3 scripts/balance.py` aus.

Die Werte gelten gleich in Godot (`combat_rules.gd`, `heroes.json`), Unreal (`NexoCombatTuning.h`, `NexoWorldDirector`) und Unity (`NexoRules.cs`). Die Balance ist ein Modell; Messungen aus echten Spielrunden fehlen noch.

## Tiere

`beast.gd` baut alle Tiere prozedural und geriggt, nach dem Vorbild der Drachen. Die Tier-GLBs werden über `_model` ersetzt.

**Körper:**
- Wirbelsäulen-Loft mit Rippen und Bauch.
- Kopf mit eigenem Unterkiefer, Augen, Nase und Ohren.
- Bemuskelte Beine mit Pfoten, Krallen oder Hufen.

**Haut** (`beast.gdshader`): Fell, nasse Schuppenhaut oder schillernder Chitinpanzer. Dazu kommen Bauchfarbe, Zeichnung und Glühen.

**Arten:**
- **Fuchs:** Fell, Socken, weiße Schwanzspitze.
- **Hirsch (neu):** Geweih mit Augsprosse. Er zieht als Herde aus drei Tieren durch grüne und kalte Regionen.
- **Greiffalke:** gestaffelte Federkarten an dreigliedrigen Flügeln und am Schwanz.
- **Juwelfrosch:** nasse, glühend gefleckte Haut, Schwimmfüße.
- **Hornkäfer:** zwei Flügeldecken, Horn, sechs Beine.
- **Glutläufer:** Obsidianmähne, Lava-Risse.
- **Gezeitenläufer:** Flossen, Kamm, leuchtende Flecken.

**Clips:** Idle, Walk, Run, Hop, Fly, Attack_A, Hit und Death; alle sind prozedural. Der Kopf folgt dem Spieler. Ein erschrecktes Tier fällt in den Galopp, Frösche hüpfen schneller.

[![Prozedurale Tiere](creatures-2026-10-26/animals.jpg)](creatures-2026-10-26/animals.jpg)

## Feen

Jede Region hat einen Feenkreis an einer ruhigen, trockenen Stelle (`fairies.gd`, `fairy.gd`):
- **Der Kreis:** zwölf leuchtende Pilze und ein Lichtring im Gras.
- **Die Feen:** vier pro Kreis, je etwa 45 cm groß. Sie haben ein Gesicht mit großen Augen, spitze Ohren, Haarkrone, ein Blütenkleid und vier Libellenflügel. Die Flügel nutzen einen Schimmer-Shader mit Adern und Dünnfilm-Farben (`fairy_wing.gdshader`). Dazu kommen ein Glühen und eine Funkenspur.
- **Verhalten:** Die Feen fliegen Achten über dem Ring. Kommt der Reisende näher, sammeln sie sich um seinen Kopf.

**Feensegen (E / Y im Ring):** volles Leben und 20 s lang Tempo 1,2. Danach 90 s Abklingzeit.

[![Feenkreis und Fee](creatures-2026-10-26/fairies.jpg)](creatures-2026-10-26/fairies.jpg)

## Wächter-Designs

Die Nexus-Wächter haben sechs Designs (`nexus_warden.gd`, `STYLES`). Jede Region wählt ihres über `REGION_STYLES`; die Risswächter tragen Gotik.

| Design | Helm | Waffe | Besonderheiten |
|---|---|---|---|
| Ritter | Visierhelm | Langschwert | Umhang |
| Templer | Topfhelm mit Kreuzvisier | Langschwert, Drachenschild | Weißer Wappenrock mit Kreuzen, Umhang |
| Samurai | Kabuto mit Nackenschutz und Kamm | Katana | Kusazuri, O-Sode |
| Gotik | Schaller mit Grat und Dorn | Hellebarde | Dornen, dunkler Umhang |
| Kristall | Facettierter Edelsteinkopf mit Splitterkrone | Kristallhammer | Kreisende Splitter, Schulterkristalle |
| Infernal | Gehörnter Schädelhelm | Große Axt | Dornen, Glut, Umhang |

[![Sechs Wächter-Designs](creatures-2026-10-26/wardens.jpg)](creatures-2026-10-26/wardens.jpg)

## Prüfungen

- **Syntax:** alle geänderten Skripte bestehen `--check-only`.
- **`scripts/balance.py`:** PASS.
- **`unreal/Tools/verify.py`:** portable Prüfungen inklusive Balance.
- **Neue Smoke-Checks:**
  - Eigene Wirk-Animation je Fähigkeit und Klasse.
  - Feenkreis mit vier Feen; Feensegen heilt, beschleunigt und hat eine Abklingzeit.
  - Wildtiere sind prozedural.
  - Jede Tierart baut ihr Skelett.
  - Ein erschrecktes Tier rennt.
- **Aufnahmen:** `godot/tests/skills_capture.gd` (mit `--fixed-fps 30`) und `godot/tests/creatures_capture.gd`.

## Grenzen

- Wächter-Designs, Tiere, Feen und Klassen-VFX gibt es bisher nur in Godot; Unreal und Unity zeigen weiter Ritter und Tier-GLBs.
- Die Tiere haben kein Fuß-IK.
- Die Balance ist modelliert, nicht in Spielrunden gemessen.
- Der Bogen zeigt jede Wirkung im Moment des Auslösens. Effekte, die erst danach landen, sind dort nur angedeutet: die Geschosse des Handwerkers, das Netz des Fährtenlesers, der Pfeilhagel und die Landung der Schattenklinge.
